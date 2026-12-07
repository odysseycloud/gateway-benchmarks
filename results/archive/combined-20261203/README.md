# Combined results used for the blog

- All gateways except Agent Router, and every direct baseline: ec2-20261202-001922 (2 Dec 2026).
- Agent Router: ec2-20261203-174900 (3 Dec 2026), re-run on the v1.3.0 release (digest efaa8b0b...) because ec2-20261202-001922 had pinned a nightly dev build.
- Agent Router added latency is measured against the direct baseline in ec2-20261202-001922 for the same host and rate.
