// Mock LLM backend speaking both the OpenAI Chat Completions and Anthropic
// Messages formats. Behaviour is set with environment variables so the same
// binary covers every scenario:
//
//	LATENCY_MS       fixed total response time (default 50)
//	LATENCY_MIN_MS   } if both set, each request gets a random total time in
//	LATENCY_MAX_MS   } [min, max] (overrides LATENCY_MS)
//	RESP_BYTES       size of the generated answer text (default: short fixed text)
//	STREAM_CHUNKS    number of streamed content chunks (default 5)
//	TTFT_FRACTION    share of the total time spent before the first streamed
//	                 chunk, e.g. 0.2; 0 = all delay up front (default 0)
//	ERROR_RATE       fraction of requests that fail with 429 or 500 (default 0)
package main

import (
	"encoding/json"
	"fmt"
	"io"
	"log"
	"math/rand"
	"net/http"
	"os"
	"strconv"
	"strings"
	"sync/atomic"
	"time"
)

var (
	latMin, latMax time.Duration
	respText       string
	chunks         int
	ttftFrac       float64
	errRate        float64
	reqCount       atomic.Int64
	errCount       atomic.Int64
)

type chatReq struct {
	Model  string `json:"model"`
	Stream bool   `json:"stream"`
}

func main() {
	fixed := time.Duration(envInt("LATENCY_MS", 50)) * time.Millisecond
	latMin, latMax = fixed, fixed
	if os.Getenv("LATENCY_MIN_MS") != "" && os.Getenv("LATENCY_MAX_MS") != "" {
		latMin = time.Duration(envInt("LATENCY_MIN_MS", 0)) * time.Millisecond
		latMax = time.Duration(envInt("LATENCY_MAX_MS", 0)) * time.Millisecond
	}
	respText = "Hello from the mock LLM."
	if n := envInt("RESP_BYTES", 0); n > 0 {
		respText = filler(n)
	}
	chunks = envInt("STREAM_CHUNKS", 5)
	if chunks < 1 {
		chunks = 1
	}
	ttftFrac, _ = strconv.ParseFloat(getenv("TTFT_FRACTION", "0"), 64)
	errRate, _ = strconv.ParseFloat(getenv("ERROR_RATE", "0"), 64)
	port := getenv("PORT", "8000")

	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", func(w http.ResponseWriter, _ *http.Request) { w.Write([]byte("ok")) })
	mux.HandleFunc("/stats", func(w http.ResponseWriter, _ *http.Request) {
		fmt.Fprintf(w, "{\"requests\":%d,\"injected_errors\":%d}\n", reqCount.Load(), errCount.Load())
	})
	mux.HandleFunc("/", handle)
	log.Printf("mock-llm :%s latency=%s..%s resp=%dB chunks=%d ttft_frac=%.2f err_rate=%.3f",
		port, latMin, latMax, len(respText), chunks, ttftFrac, errRate)
	srv := &http.Server{Addr: ":" + port, Handler: mux}
	log.Fatal(srv.ListenAndServe())
}

func handle(w http.ResponseWriter, r *http.Request) {
	n := reqCount.Add(1)
	if n <= 5 {
		log.Printf("req %d: %s %s", n, r.Method, r.URL.Path)
	}
	path := r.URL.Path
	anthropic := strings.HasSuffix(path, "/messages")
	switch {
	case strings.HasSuffix(path, "/models"):
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(`{"object":"list","data":[{"id":"gpt-4o-mini","object":"model","owned_by":"mock"}]}`))
		return
	case strings.HasSuffix(path, "chat/completions"), anthropic:
	default:
		http.Error(w, `{"error":{"message":"not found: `+path+`"}}`, 404)
		return
	}
	var req chatReq
	_ = json.NewDecoder(r.Body).Decode(&req)
	io.Copy(io.Discard, r.Body)
	if req.Model == "" {
		req.Model = "gpt-4o-mini"
	}
	total := latMin
	if latMax > latMin {
		total = latMin + time.Duration(rand.Int63n(int64(latMax-latMin)))
	}

	if errRate > 0 && rand.Float64() < errRate {
		errCount.Add(1)
		time.Sleep(total / 5)
		status, etype := 429, "rate_limit_error"
		if rand.Intn(2) == 0 {
			status, etype = 500, "api_error"
		}
		w.Header().Set("Content-Type", "application/json")
		if status == 429 {
			w.Header().Set("Retry-After", "1")
		}
		w.WriteHeader(status)
		if anthropic {
			fmt.Fprintf(w, `{"type":"error","error":{"type":%q,"message":"injected by mock"}}`, etype)
		} else {
			fmt.Fprintf(w, `{"error":{"message":"injected by mock","type":%q,"code":%d}}`, etype, status)
		}
		return
	}

	id := fmt.Sprintf("mock-%d", n)
	if !req.Stream {
		time.Sleep(total)
		w.Header().Set("Content-Type", "application/json")
		txt, _ := json.Marshal(respText)
		if anthropic {
			fmt.Fprintf(w, `{"id":"msg_%s","type":"message","role":"assistant","model":%q,"content":[{"type":"text","text":%s}],"stop_reason":"end_turn","stop_sequence":null,"usage":{"input_tokens":12,"output_tokens":%d}}`,
				id, req.Model, txt, chunks)
		} else {
			fmt.Fprintf(w, `{"id":"chatcmpl-%s","object":"chat.completion","created":%d,"model":%q,"choices":[{"index":0,"message":{"role":"assistant","content":%s},"finish_reason":"stop"}],"usage":{"prompt_tokens":12,"completion_tokens":%d,"total_tokens":%d}}`,
				id, time.Now().Unix(), req.Model, txt, chunks, 12+chunks)
		}
		return
	}

	// Streaming: wait TTFT, then spread the chunks over the rest of the time.
	ttft := total
	if ttftFrac > 0 {
		ttft = time.Duration(float64(total) * ttftFrac)
	}
	gap := time.Duration(0)
	if chunks > 1 {
		gap = (total - ttft) / time.Duration(chunks)
	}
	pieces := split(respText, chunks)
	w.Header().Set("Content-Type", "text/event-stream")
	w.Header().Set("Cache-Control", "no-cache")
	fl, _ := w.(http.Flusher)
	flush := func() {
		if fl != nil {
			fl.Flush()
		}
	}
	time.Sleep(ttft)
	now := time.Now().Unix()
	if anthropic {
		fmt.Fprintf(w, "event: message_start\ndata: {\"type\":\"message_start\",\"message\":{\"id\":\"msg_%s\",\"type\":\"message\",\"role\":\"assistant\",\"model\":%q,\"content\":[],\"stop_reason\":null,\"stop_sequence\":null,\"usage\":{\"input_tokens\":12,\"output_tokens\":1}}}\n\n", id, req.Model)
		fmt.Fprint(w, "event: content_block_start\ndata: {\"type\":\"content_block_start\",\"index\":0,\"content_block\":{\"type\":\"text\",\"text\":\"\"}}\n\n")
		for i, p := range pieces {
			if i > 0 {
				time.Sleep(gap)
			}
			t, _ := json.Marshal(p)
			fmt.Fprintf(w, "event: content_block_delta\ndata: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":%s}}\n\n", t)
			flush()
		}
		fmt.Fprint(w, "event: content_block_stop\ndata: {\"type\":\"content_block_stop\",\"index\":0}\n\n")
		fmt.Fprintf(w, "event: message_delta\ndata: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"end_turn\",\"stop_sequence\":null},\"usage\":{\"output_tokens\":%d}}\n\n", chunks)
		fmt.Fprint(w, "event: message_stop\ndata: {\"type\":\"message_stop\"}\n\n")
		flush()
		return
	}
	for i, p := range pieces {
		if i > 0 {
			time.Sleep(gap)
		}
		t, _ := json.Marshal(p)
		fmt.Fprintf(w, "data: {\"id\":\"chatcmpl-%s\",\"object\":\"chat.completion.chunk\",\"created\":%d,\"model\":%q,\"choices\":[{\"index\":0,\"delta\":{\"content\":%s},\"finish_reason\":null}]}\n\n", id, now, req.Model, t)
		flush()
	}
	fmt.Fprintf(w, "data: {\"id\":\"chatcmpl-%s\",\"object\":\"chat.completion.chunk\",\"created\":%d,\"model\":%q,\"choices\":[{\"index\":0,\"delta\":{},\"finish_reason\":\"stop\"}],\"usage\":{\"prompt_tokens\":12,\"completion_tokens\":%d,\"total_tokens\":%d}}\n\n", id, now, req.Model, chunks, 12+chunks)
	fmt.Fprint(w, "data: [DONE]\n\n")
	flush()
}

func filler(n int) string {
	const words = "lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor "
	var b strings.Builder
	for b.Len() < n {
		b.WriteString(words)
	}
	return b.String()[:n]
}

func split(s string, n int) []string {
	if n <= 1 || len(s) < n {
		return []string{s}
	}
	size := len(s) / n
	out := make([]string, 0, n)
	for i := 0; i < n; i++ {
		end := (i + 1) * size
		if i == n-1 {
			end = len(s)
		}
		out = append(out, s[i*size:end])
	}
	return out
}

func envInt(k string, d int) int {
	if v, err := strconv.Atoi(os.Getenv(k)); err == nil {
		return v
	}
	return d
}

func getenv(k, d string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return d
}
