## c8g.xlarge
- Gateway host: c8g.xlarge, arm64, 4 vCPU, US$0.2076/hr; kernel 6.18.62-127.181.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `cr.agentgateway.dev/agentgateway@sha256:60216aafb03d37f94e952ff3d51d2f630a65b10ecaebdc0a864882f92610c45b` -> `cr.agentgateway.dev/agentgateway@sha256:60216aafb03d37f94e952ff3d51d2f630a65b10ecaebdc0a864882f92610c45b (version label: v1.7.0)`
- `ghcr.io/berriai/litellm:v1.112.0` -> `ghcr.io/berriai/litellm@sha256:7e26f198655a9c3f5e920a3de3f99cb6a12d8e9ace2fa6259a95909f1f208dcd (version label: )`

- LiteLLM reported version (x-litellm-version header): 1.112.0
- Agent Router circuit-breaker config: - (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentgateway litellm 

