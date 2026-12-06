## c8g.xlarge
- Gateway host: c8g.xlarge, arm64, 4 vCPU, US$0.2076/hr; kernel 6.18.65-130.183.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `ghcr.io/berriai/litellm:v1.112.2` -> `ghcr.io/berriai/litellm@sha256:3c608333c550304e7fbfa2bcfc0cb9d6a901bba99d9b797d0ea1e3dcb268ed6f (version label: )`

- LiteLLM reported version (x-litellm-version header): 1.112.2
- Agent Router circuit-breaker config: - (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: litellm 

