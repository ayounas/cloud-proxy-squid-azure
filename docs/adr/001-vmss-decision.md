# Architecture Decision Record: 001 - VMSS vs Containers

**Status:** Accepted

**Context:** We need a platform to host Squid Proxy. We debated whether to use AKS, Container Instances, or VMSS.

**Decision:** We will use VMSS.
- Squid requires high network throughput and stable ephemeral port ranges which are easier to tune globally on a dedicated VM.
- Autoscaling is natively handled by VMSS without the overhead of Kubernetes operators.
- The use case is a single binary utility service rather than a sprawling microservice application.

**Consequences:** We must maintain VM images through Packer instead of simple Dockerfiles.
