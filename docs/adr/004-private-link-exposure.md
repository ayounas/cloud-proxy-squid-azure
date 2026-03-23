# Architecture Decision Record: 004 - Private Link Exposure

**Status:** Accepted

**Decision:** We expose the internal Squid Proxy via Azure Private Link Service rather than Hub/Spoke VNet peering or Azure Firewall.

**Reasoning:**
Internal teams need an explicit proxy without requiring sprawling transitive networking or complex routing overlaps. By deploying the proxy behind a Standard Load Balancer with a Private Link Service attached, disparate consumer VNets can simply drop a Private Endpoint into their subnet without conflicting addresses or global peering overhead. This provides explicit, managed, point-to-point network segmentation.
