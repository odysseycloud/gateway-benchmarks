## c7g.xlarge
- Gateway host: c7g.xlarge, arm64, 4 vCPU, US$0.1887/hr; kernel 6.18.65-130.183.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `ghcr.io/berriai/litellm:v1.112.2` -> `ghcr.io/berriai/litellm@sha256:3c608333c550304e7fbfa2bcfc0cb9d6a901bba99d9b797d0ea1e3dcb268ed6f (version label: )`
- `cr.agentgateway.dev/agentgateway:v1.8.1` -> `cr.agentgateway.dev/agentgateway@sha256:d6298255637ec9712b02287d7eb097dc419dd2093b0946567714b51838b9b695 (version label: v1.8.1)`
- `maximhq/bifrost:v2.8.0` -> `maximhq/bifrost@sha256:0aabbad1f76822d03071470fc1fdd05957392f5568080b74410f5a852123afc5 (version label: )`

- LiteLLM reported version (x-litellm-version header): not reported
- Agent Router circuit-breaker config: - (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentgateway bifrost litellm 

## c7i.xlarge
- Gateway host: c7i.xlarge, x86_64, 4 vCPU, US$0.2331/hr; kernel 6.18.65-130.183.amzn2023.x86_64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `ghcr.io/berriai/litellm:v1.112.2` -> `ghcr.io/berriai/litellm@sha256:3c608333c550304e7fbfa2bcfc0cb9d6a901bba99d9b797d0ea1e3dcb268ed6f (version label: )`
- `cr.agentgateway.dev/agentgateway:v1.8.1` -> `cr.agentgateway.dev/agentgateway@sha256:d6298255637ec9712b02287d7eb097dc419dd2093b0946567714b51838b9b695 (version label: v1.8.1)`
- `maximhq/bifrost:v2.8.0` -> `maximhq/bifrost@sha256:0aabbad1f76822d03071470fc1fdd05957392f5568080b74410f5a852123afc5 (version label: )`

- LiteLLM reported version (x-litellm-version header): not reported
- Agent Router circuit-breaker config: - (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: litellm agentgateway bifrost 

## c8g.xlarge
- Gateway host: c8g.xlarge, arm64, 4 vCPU, US$0.2076/hr; kernel 6.18.65-130.183.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `ghcr.io/berriai/litellm:v1.112.2` -> `ghcr.io/berriai/litellm@sha256:3c608333c550304e7fbfa2bcfc0cb9d6a901bba99d9b797d0ea1e3dcb268ed6f (version label: )`
- `cr.agentgateway.dev/agentgateway:v1.8.1` -> `cr.agentgateway.dev/agentgateway@sha256:d6298255637ec9712b02287d7eb097dc419dd2093b0946567714b51838b9b695 (version label: v1.8.1)`
- `maximhq/bifrost:v2.8.0` -> `maximhq/bifrost@sha256:0aabbad1f76822d03071470fc1fdd05957392f5568080b74410f5a852123afc5 (version label: )`

- LiteLLM reported version (x-litellm-version header): not reported
- Agent Router circuit-breaker config: - (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: bifrost litellm agentgateway 

