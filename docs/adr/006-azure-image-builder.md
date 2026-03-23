# Architecture Decision Record: 006 - Azure VM Image Builder

**Status:** Accepted

**Decision:** We transitioned from HashiCorp Packer to native Azure VM Image Builder (AIB) for creating our immutable proxy images.

**Reasoning:**
While Packer is an industry standard, utilizing Azure-native tooling eliminates the need to manage HashiCorp binaries on runner nodes and provides deeper integration with Azure identity (Managed Identities). AIB also provides built-in pre-publish validation steps natively supported by the ARM API, ensuring our Squid proxy is active and healthy before it is ever published to the Compute Gallery. Using AIB allows us to securely fetch our configuration payload via Azure Blob interactions without passing long-lived credentials into VMs during build time.
