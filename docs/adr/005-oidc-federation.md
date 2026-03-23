# Architecture Decision Record: 005 - OIDC Federation

**Status:** Accepted

**Decision:** We eliminate all stored long-lived Azure Credentials in GitHub, relying exclusively on OpenID Connect (OIDC) federation for the Azure provider.

**Reasoning:**
Storing Service Principal client secrets is bad security posture. With OIDC, GitHub Actions requests ephemeral JSON Web Tokens using its action runner claims, exchanging them with Azure AD for an hour-long access token. This enforces Zero Trust and requires no secret rotation over time. Terraform naturally supports this via `use_oidc = true`.
