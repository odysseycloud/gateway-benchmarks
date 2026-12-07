## c7g.xlarge
- Gateway host: c7g.xlarge, arm64, 4 vCPU, US$0.1887/hr; kernel 6.18.62-127.181.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e` -> `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e (version label: )`

- Agent Router circuit-breaker config: tuned (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentrouter 

## c7i.xlarge
- Gateway host: c7i.xlarge, x86_64, 4 vCPU, US$0.2331/hr; kernel 6.18.62-127.181.amzn2023.x86_64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e` -> `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e (version label: )`

- Agent Router circuit-breaker config: tuned (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentrouter 

## c8g.xlarge
- Gateway host: c8g.xlarge, arm64, 4 vCPU, US$0.2076/hr; kernel 6.18.62-127.181.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e` -> `envoyproxy/ai-gateway-cli@sha256:efaa8b0bc8a3fd43131dbcadab98cb260bd17487a020f3ea0c5b6d9babb2522e (version label: )`

- Agent Router circuit-breaker config: tuned (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentrouter 

