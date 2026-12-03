## c7g.xlarge
- Gateway host: c7g.xlarge, arm64, 4 vCPU, US$0.1887/hr; kernel 6.18.62-127.181.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `cr.agentgateway.dev/agentgateway@sha256:60216aafb03d37f94e952ff3d51d2f630a65b10ecaebdc0a864882f92610c45b` -> `cr.agentgateway.dev/agentgateway@sha256:60216aafb03d37f94e952ff3d51d2f630a65b10ecaebdc0a864882f92610c45b (version label: v1.7.0)`
- `maximhq/bifrost@sha256:5d36913face05d0c55119846fd4bba12f1f7f973b8db40a9df8ff606aad01bfc` -> `maximhq/bifrost@sha256:5d36913face05d0c55119846fd4bba12f1f7f973b8db40a9df8ff606aad01bfc (version label: )`
- `ghcr.io/berriai/litellm:main-stable` -> `ghcr.io/berriai/litellm@sha256:83ead050a8e93842f3468a6cad3c43a0abb267915cdc84a0db8354cfd42dfd7c (version label: )`
- `envoyproxy/ai-gateway-cli@sha256:0b039834951309bc546face8387a1bb11adcc50e27d16e146f5f564c791a37b7` -> `envoyproxy/ai-gateway-cli@sha256:0b039834951309bc546face8387a1bb11adcc50e27d16e146f5f564c791a37b7 (version label: )`

- LiteLLM reported version (x-litellm-version header): 1.111.1
- Agent Router circuit-breaker config: tuned (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentgateway bifrost agentrouter litellm 

## c7i.xlarge
- Gateway host: c7i.xlarge, x86_64, 4 vCPU, US$0.2331/hr; kernel 6.18.62-127.181.amzn2023.x86_64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `cr.agentgateway.dev/agentgateway@sha256:60216aafb03d37f94e952ff3d51d2f630a65b10ecaebdc0a864882f92610c45b` -> `cr.agentgateway.dev/agentgateway@sha256:60216aafb03d37f94e952ff3d51d2f630a65b10ecaebdc0a864882f92610c45b (version label: v1.7.0)`
- `maximhq/bifrost@sha256:5d36913face05d0c55119846fd4bba12f1f7f973b8db40a9df8ff606aad01bfc` -> `maximhq/bifrost@sha256:5d36913face05d0c55119846fd4bba12f1f7f973b8db40a9df8ff606aad01bfc (version label: )`
- `ghcr.io/berriai/litellm:main-stable` -> `ghcr.io/berriai/litellm@sha256:83ead050a8e93842f3468a6cad3c43a0abb267915cdc84a0db8354cfd42dfd7c (version label: )`
- `envoyproxy/ai-gateway-cli@sha256:0b039834951309bc546face8387a1bb11adcc50e27d16e146f5f564c791a37b7` -> `envoyproxy/ai-gateway-cli@sha256:0b039834951309bc546face8387a1bb11adcc50e27d16e146f5f564c791a37b7 (version label: )`

- LiteLLM reported version (x-litellm-version header): 1.111.1
- Agent Router circuit-breaker config: tuned (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: agentrouter litellm agentgateway bifrost 

## c8g.xlarge
- Gateway host: c8g.xlarge, arm64, 4 vCPU, US$0.2076/hr; kernel 6.18.62-127.181.amzn2023.aarch64; Docker 25.0.18
- Load generator: c7g.4xlarge (arm64, 16 vCPU), dedicated to this host
- `cr.agentgateway.dev/agentgateway@sha256:60216aafb03d37f94e952ff3d51d2f630a65b10ecaebdc0a864882f92610c45b` -> `cr.agentgateway.dev/agentgateway@sha256:60216aafb03d37f94e952ff3d51d2f630a65b10ecaebdc0a864882f92610c45b (version label: v1.7.0)`
- `maximhq/bifrost@sha256:5d36913face05d0c55119846fd4bba12f1f7f973b8db40a9df8ff606aad01bfc` -> `maximhq/bifrost@sha256:5d36913face05d0c55119846fd4bba12f1f7f973b8db40a9df8ff606aad01bfc (version label: )`
- `ghcr.io/berriai/litellm:main-stable` -> `ghcr.io/berriai/litellm@sha256:83ead050a8e93842f3468a6cad3c43a0abb267915cdc84a0db8354cfd42dfd7c (version label: )`
- `envoyproxy/ai-gateway-cli@sha256:0b039834951309bc546face8387a1bb11adcc50e27d16e146f5f564c791a37b7` -> `envoyproxy/ai-gateway-cli@sha256:0b039834951309bc546face8387a1bb11adcc50e27d16e146f5f564c791a37b7 (version label: )`

- LiteLLM reported version (x-litellm-version header): 1.111.1
- Agent Router circuit-breaker config: tuned (tuned = maxConnections/maxPendingRequests/maxParallelRequests 65536)
- fortio: `fortio/fortio@sha256:516a4d9369652532ce85c1a7bb7893478fb8deb8f984df01d0a7cd7bcc3afeec`
- Gateway order on this host: bifrost agentrouter litellm agentgateway 

