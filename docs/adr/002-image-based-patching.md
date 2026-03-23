# Architecture Decision Record: 002 - Image-Based Patching

**Status:** Accepted

**Decision:** We choose a completely immutable image-based lifecycle for Squid. We do not use Ansible, Puppet, or ad-hoc custom scripts to edit configuration on running VMSS instances.

**Reasoning:**
Config state drift is a common ailment of proxies modified in-place. Because our configurations (Allowed domains) mutate often, treating the proxy logic like application code baked into an immutable image artifact ensures rollback is deterministic: we simply point Terraform at the old image ID, and Azure performs the rollout via Rolling Upgrade automatically. 
