# Runbooks

## 1. Failed Config Validation in CI
**Symptom**: PR validation step `Validate Squid Config` fails with "FATAL: Bungled ...".
**Action**: 
- View the Actions log. It will specify which line failed.
- Check the syntax of your newly added rule in `squid/acl/...`. You likely typed an invalid domain or missed `http_access ...`.
- Fix the syntax and push a new commit to the PR.

## 2. No Logs Arriving in Log Analytics
**Symptom**: Querying `SquidAccess_CL` returns 0 results despite confirmed proxy traffic.
**Action**:
- Validate that the Azure Monitor Agent extension is successfully installed (check VMSS Extension status in Azure Portal).
- Validate the Role Assignment: does the VMSS Managed Identity hold `Monitoring Metrics Publisher` on the DCR?
- Validate the DCR path: Is it looking for `/var/log/squid/access.json`?
- Validate that the `access.json` log on a dummy node is structurally valid JSON.

## 3. High CPU Alert Triggered
**Symptom**: Alert received for `High-CPU-Squid-VMSS`.
**Action**:
- The autoscale rules should naturally provision more instances. Check the Activity Log to see if scaling actions succeeded.
- If scaling failed, check quota limits (e.g., vCPUs in the region limit). Expand quota or upsize instances temporarily if quota is persistently blocking lateral scale.
- Investigate Log Analytics for a surge of requests to point to the cause.

## 4. Emergency Rollback
**Symptom**: The newly deployed config breaks corporate internet access; a fast panic revert is needed.
**Action**:
- In GitHub, revert the offending PR that broke the logic, merge to main, and let the pipeline rebuild and deploy.
- If the pipeline itself is broken, trigger the manual deployment workflow manually (`Deploy Infrastructure`) targeting the previous working image version using `squid_image_id`.
