## c8g.2xlarge
- Gateway host: c8g.2xlarge, arm64, 8 vCPU, US$0.4152/hr; kernel 6.18.65-130.183.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.8xlarge (arm64, 32 vCPU), shared
- `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e` -> `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e (version label: )`

- Agent Router circuit-breaker config: extproc (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentrouter 

## c8g.4xlarge
- Gateway host: c8g.4xlarge, arm64, 16 vCPU, US$0.8304/hr; kernel 6.18.65-130.183.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.8xlarge (arm64, 32 vCPU), shared
- `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e` -> `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e (version label: )`

- Agent Router circuit-breaker config: extproc (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536 towards the model; extproc = the same, plus 65536 on its ai-gateway-extproc-uds cluster through Envoy runtime keys)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentrouter 

