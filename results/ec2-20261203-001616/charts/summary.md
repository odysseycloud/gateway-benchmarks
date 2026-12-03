# Summary for ec2-20261203-001616 (charts use c8g.xlarge)


## Status of every gateway test on c8g.xlarge

| Scenario | Load | agentgateway | Bifrost | LiteLLM (Python path) |
|---|---|---|---|---|
| anthropic | 500 | ok | ok | ok |
| anthropic | 2000 | ok | ok | ok |
| anthropic | 5000 | ok | ok | crashed (out of memory) |
