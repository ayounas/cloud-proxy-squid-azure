# Architecture Decision Record: 003 - Logging and Monitoring

**Status:** Accepted

**Decision:** We configure Squid to output native JSON encoded lines rather than standard combined apache logging, and ingest it into Azure Log Analytics using the native Azure Monitor Agent Data Collection Rule (DCR) Custom Logs facility.

**Reasoning:**
JSON logging avoids requiring complex Grok parsing in Log Analytics. By creating a custom log format named `azure_json` on Squid, we drop structurally complete fields into Log Analytics instantly available as dynamic columns, allowing KQL queries like `| where JsonData.method == "CONNECT"`.
