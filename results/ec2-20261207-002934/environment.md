## c7g.xlarge
- Gateway host: c7g.xlarge, arm64, 4 vCPU, US$0.1887/hr; kernel 6.18.65-130.183.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `cr.agentgateway.dev/agentgateway:v1.8.1` -> `cr.agentgateway.dev/agentgateway@sha256:d6298255637ec9712b02287d7eb097dc419dd2093b0946567714b51838b9b695 (version label: v1.8.1)`
- `maximhq/bifrost:v2.8.0` -> `maximhq/bifrost@sha256:0aabbad1f76822d03071470fc1fdd05957392f5568080b74410f5a852123afc5 (version label: )`
- `ghcr.io/berriai/litellm:v1.112.2` -> `ghcr.io/berriai/litellm@sha256:3c608333c550304e7fbfa2bcfc0cb9d6a901bba99d9b797d0ea1e3dcb268ed6f (version label: )`
- `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e` -> `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e (version label: )`

- LiteLLM reported version (x-litellm-version header): 1.112.2
- Agent Router circuit-breaker config: extproc (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentgateway bifrost agentrouter litellm 

## c7i.xlarge
- Gateway host: c7i.xlarge, x86_64, 4 vCPU, US$0.2331/hr; kernel 6.18.65-130.183.amzn2023.x86_64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e` -> `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e (version label: )`
- `cr.agentgateway.dev/agentgateway:v1.8.1` -> `cr.agentgateway.dev/agentgateway@sha256:d6298255637ec9712b02287d7eb097dc419dd2093b0946567714b51838b9b695 (version label: v1.8.1)`
- `maximhq/bifrost:v2.8.0` -> `maximhq/bifrost@sha256:0aabbad1f76822d03071470fc1fdd05957392f5568080b74410f5a852123afc5 (version label: )`
- `ghcr.io/berriai/litellm:v1.112.2` -> `ghcr.io/berriai/litellm@sha256:3c608333c550304e7fbfa2bcfc0cb9d6a901bba99d9b797d0ea1e3dcb268ed6f (version label: )`

- LiteLLM reported version (x-litellm-version header): 1.112.2
- Agent Router circuit-breaker config: extproc (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentrouter litellm agentgateway bifrost 

## c8g.xlarge
- Gateway host: c8g.xlarge, arm64, 4 vCPU, US$0.2076/hr; kernel 6.18.65-130.183.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `maximhq/bifrost:v2.8.0` -> `maximhq/bifrost@sha256:0aabbad1f76822d03071470fc1fdd05957392f5568080b74410f5a852123afc5 (version label: )`
- `ghcr.io/berriai/litellm:v1.112.2` -> `ghcr.io/berriai/litellm@sha256:3c608333c550304e7fbfa2bcfc0cb9d6a901bba99d9b797d0ea1e3dcb268ed6f (version label: )`
- `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e` -> `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e (version label: )`
- `cr.agentgateway.dev/agentgateway:v1.8.1` -> `cr.agentgateway.dev/agentgateway@sha256:d6298255637ec9712b02287d7eb097dc419dd2093b0946567714b51838b9b695 (version label: v1.8.1)`

- LiteLLM reported version (x-litellm-version header): 1.112.2
- Agent Router circuit-breaker config: extproc (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: bifrost agentrouter litellm agentgateway 

