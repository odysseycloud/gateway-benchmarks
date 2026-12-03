// Load generator for OpenAI Chat Completions and Anthropic Messages endpoints.
//
//	closed loop: -c N workers send back-to-back (max throughput)
//	open loop:   -rate R sends at a fixed R req/s regardless of response time
//
// Prints one TSV line (latencies in ms):
//
//	name load requests errors rps mean p50 p90 p99 max success_pct \
//	ttfb_p50 ttfb_p99 err_429 err_5xx err_other peak_inflight
//
// With -print-body it prints the request body it would send and exits.
package main

import (
	"bytes"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"net/http"
	"os"
	"sort"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

func main() {
	name := flag.String("name", "target", "label")
	url := flag.String("url", "", "endpoint URL")
	model := flag.String("model", "gpt-4o-mini", "model")
	conc := flag.Int("c", 50, "concurrent workers (closed loop)")
	dur := flag.Duration("d", 30*time.Second, "measured duration")
	warm := flag.Duration("warmup", 5*time.Second, "warm-up (not recorded)")
	stream := flag.Bool("stream", false, "streaming requests")
	key := flag.String("key", "bench-key", "API key / bearer token")
	rate := flag.Int("rate", 0, "fixed requests/sec (open loop); overrides -c")
	maxInflight := flag.Int("max-inflight", 30000, "open-loop cap on in-flight requests")
	api := flag.String("api", "openai", "request format: openai | anthropic")
	payload := flag.Int("payload", 0, "prompt size in characters (0 = short fixed prompt)")
	printBody := flag.Bool("print-body", false, "print the request body and exit")
	histOut := flag.String("hist-out", "", "write a latency histogram (JSON) of successful requests to this file")
	flag.Parse()

	prompt := "Say hello in five words."
	if *payload > 0 {
		prompt = filler(*payload)
	}
	msgs := []map[string]string{{"role": "user", "content": prompt}}
	var reqBody map[string]any
	if *api == "anthropic" {
		reqBody = map[string]any{"model": *model, "max_tokens": 128, "stream": *stream, "messages": msgs}
	} else {
		reqBody = map[string]any{"model": *model, "stream": *stream, "messages": msgs}
	}
	body, _ := json.Marshal(reqBody)
	if *printBody {
		os.Stdout.Write(body)
		return
	}
	if *url == "" {
		fmt.Fprintln(os.Stderr, "-url required")
		os.Exit(2)
	}

	// Keep-alive pool must cover peak in-flight requests, otherwise every extra
	// request opens a new TCP connection and the client runs out of ports.
	pool := *conc * 2
	if *rate > 0 {
		pool = *maxInflight
	}
	tr := &http.Transport{MaxIdleConns: pool, MaxIdleConnsPerHost: pool, IdleConnTimeout: 90 * time.Second,
		DisableCompression: true}
	cl := &http.Client{Transport: tr, Timeout: 60 * time.Second}

	var (
		mu                     sync.Mutex
		lat, ttfb              []float64
		errs, e429, e5xx, eOth atomic.Int64
		firstErr               atomic.Value
		record                 atomic.Bool
		inflight, peak         atomic.Int64
	)
	noteErr := func(s string) {
		if firstErr.Load() == nil {
			firstErr.Store(s)
		}
	}
	doOne := func() (total, first float64, ok bool, status int) {
		t0 := time.Now()
		req, _ := http.NewRequest("POST", *url, bytes.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		// Send what each API's own SDK sends: Anthropic clients use x-api-key, OpenAI clients a bearer token.
		if *api == "anthropic" {
			req.Header.Set("x-api-key", *key)
			req.Header.Set("anthropic-version", "2023-06-01")
		} else {
			req.Header.Set("Authorization", "Bearer "+*key)
		}
		resp, err := cl.Do(req)
		if err != nil {
			noteErr(err.Error())
			return 0, 0, false, 0
		}
		buf := make([]byte, 4096)
		n, rerr := resp.Body.Read(buf)
		first = float64(time.Since(t0).Microseconds()) / 1000
		head := append([]byte(nil), buf[:n]...)
		if rerr == nil {
			_, rerr = io.Copy(io.Discard, resp.Body)
			if rerr == io.EOF {
				rerr = nil
			}
		} else if rerr == io.EOF {
			rerr = nil
		}
		resp.Body.Close()
		total = float64(time.Since(t0).Microseconds()) / 1000
		status = resp.StatusCode
		ok = status == 200 && rerr == nil
		if !ok {
			if rerr != nil {
				noteErr("body read: " + rerr.Error())
			} else {
				noteErr(fmt.Sprintf("HTTP %d: %.300s", status, head))
			}
		}
		return total, first, ok, status
	}
	count := func(ok bool, status int, total, first float64) {
		if ok {
			mu.Lock()
			lat = append(lat, total)
			ttfb = append(ttfb, first)
			mu.Unlock()
			return
		}
		errs.Add(1)
		switch {
		case status == 429:
			e429.Add(1)
		case status >= 500:
			e5xx.Add(1)
		default:
			eOth.Add(1)
		}
	}

	var wg sync.WaitGroup
	var start time.Time
	loadLabel := *conc
	if *rate > 0 {
		loadLabel = *rate
		interval := time.Second / time.Duration(*rate)
		begin := time.Now()
		recStart := begin.Add(*warm)
		end := begin.Add(*warm + *dur)
		for i := 0; ; i++ {
			at := begin.Add(time.Duration(i) * interval)
			if !at.Before(end) {
				break
			}
			if d := time.Until(at); d > 0 {
				time.Sleep(d)
			}
			rec := !at.Before(recStart)
			if rec && !record.Load() {
				record.Store(true)
				start = time.Now()
			}
			if inflight.Load() >= int64(*maxInflight) {
				if rec {
					errs.Add(1)
					eOth.Add(1)
					noteErr("client-side drop: max in-flight reached")
				}
				continue
			}
			cur := inflight.Add(1)
			for {
				p := peak.Load()
				if cur <= p || peak.CompareAndSwap(p, cur) {
					break
				}
			}
			wg.Add(1)
			go func(rec bool) {
				defer wg.Done()
				defer inflight.Add(-1)
				total, first, ok, status := doOne()
				if rec {
					count(ok, status, total, first)
				}
			}(rec)
		}
		wg.Wait()
	} else {
		peak.Store(int64(*conc))
		stop := make(chan struct{})
		for i := 0; i < *conc; i++ {
			wg.Add(1)
			go func() {
				defer wg.Done()
				for {
					select {
					case <-stop:
						return
					default:
					}
					total, first, ok, status := doOne()
					if record.Load() {
						count(ok, status, total, first)
					}
				}
			}()
		}
		time.Sleep(*warm)
		record.Store(true)
		start = time.Now()
		time.Sleep(*dur)
		close(stop)
		wg.Wait()
	}
	el := time.Since(start).Seconds()
	if *rate > 0 {
		el = dur.Seconds()
	}

	sort.Float64s(lat)
	sort.Float64s(ttfb)
	pct := func(a []float64, q float64) float64 {
		if len(a) == 0 {
			return 0
		}
		return a[int(q*float64(len(a)-1))]
	}
	sum, max := 0.0, 0.0
	for _, v := range lat {
		sum += v
	}
	if len(lat) > 0 {
		max = lat[len(lat)-1]
	}
	mean, succ := 0.0, 0.0
	if len(lat) > 0 {
		mean = sum / float64(len(lat))
	}
	if n := int64(len(lat)) + errs.Load(); n > 0 {
		succ = 100 * float64(len(lat)) / float64(n)
	}
	fmt.Printf("%s\t%d\t%d\t%d\t%.0f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.2f\t%.3f\t%.3f\t%d\t%d\t%d\t%d\n",
		*name, loadLabel, len(lat), errs.Load(), float64(len(lat))/el, mean, pct(lat, .5), pct(lat, .9), pct(lat, .99), max, succ,
		pct(ttfb, .5), pct(ttfb, .99), e429.Load(), e5xx.Load(), eOth.Load(), peak.Load())
	if *histOut != "" {
		writeHist(*histOut, *name, loadLabel, lat, ttfb)
	}
	if e := firstErr.Load(); e != nil {
		fmt.Fprintf(os.Stderr, "[%s] first error: %s\n", *name, e)
	}
}

func filler(n int) string {
	const words = "lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor "
	var b strings.Builder
	for b.Len() < n {
		b.WriteString(words)
	}
	return b.String()[:n]
}

// Bucket edges in ms: fine around 60 ms (the mock's delay) and sub-ms, coarse in the tail.
var edges = []float64{0, 0.25, 0.5, 0.75, 1, 1.5, 2, 3, 5, 7.5, 10, 20, 30, 50, 60, 60.5, 61, 61.5, 62, 63, 65, 70, 80,
	100, 150, 200, 300, 500, 750, 1000, 1500, 2000, 3000, 4000, 5000, 7500, 10000, 20000, 30000, 60000}

type bucket struct {
	Lo    float64 `json:"lo_ms"`
	Hi    float64 `json:"hi_ms"`
	Count int     `json:"count"`
}

func histogram(sorted []float64) []bucket {
	out := make([]bucket, 0, len(edges))
	j := 0
	for i := 0; i < len(edges); i++ {
		lo := edges[i]
		hi := 1e12
		if i+1 < len(edges) {
			hi = edges[i+1]
		}
		c := 0
		for j < len(sorted) && sorted[j] < hi {
			if sorted[j] >= lo {
				c++
			}
			j++
		}
		if c > 0 {
			out = append(out, bucket{lo, hi, c})
		}
	}
	return out
}

// exact percentiles from the sorted samples (the histogram buckets are coarse in the tail)
func percentiles(sorted []float64) map[string]float64 {
	out := map[string]float64{}
	if len(sorted) == 0 {
		return out
	}
	for _, q := range []struct {
		k string
		v float64
	}{{"p50", .5}, {"p90", .9}, {"p99", .99}, {"p99.9", .999}, {"p99.99", .9999}} {
		out[q.k] = sorted[int(q.v*float64(len(sorted)-1))]
	}
	out["max"] = sorted[len(sorted)-1]
	return out
}

func writeHist(path, name string, load int, lat, ttfb []float64) {
	doc := map[string]any{"name": name, "load": load, "requests": len(lat),
		"latency_ms": histogram(lat), "ttfb_ms": histogram(ttfb),
		"latency_percentiles_ms": percentiles(lat), "ttfb_percentiles_ms": percentiles(ttfb)}
	b, _ := json.MarshalIndent(doc, "", " ")
	if err := os.WriteFile(path, b, 0o644); err != nil {
		fmt.Fprintln(os.Stderr, "hist-out:", err)
	}
}
