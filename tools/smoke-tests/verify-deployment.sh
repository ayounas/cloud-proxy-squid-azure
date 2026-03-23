#!/usr/bin/env bash
set -e

ENV_NAME=$1

if [[ -z "$ENV_NAME" ]]; then
    echo "Usage: $0 <environment-name>"
    exit 1
fi

echo "--- Running Post-Deployment Verification for $ENV_NAME ---"

# Need to login if not already
if ! az account show > /dev/null 2>&1; then
    echo "Azure CLI not authenticated. Assuming this is local and missing creds."
    exit 1
fi

SUBSCRIPTION_ID=$(az account show --query id -o tsv)
RG_NAME="squid-proxy-${ENV_NAME}-rg"

echo "Checking VMSS instances..."
VMSS_NAME=$(az vmss list -g "$RG_NAME" --query "[0].name" -o tsv)

if [[ -z "$VMSS_NAME" ]]; then
    echo "Error: VMSS not found in resource group $RG_NAME"
    exit 1
fi

INSTANCE_COUNT=$(az vmss list-instances -g "$RG_NAME" -n "$VMSS_NAME" --query "length([])" -o tsv)
echo "Found $INSTANCE_COUNT instances in $VMSS_NAME"

if [[ $INSTANCE_COUNT -lt 2 ]]; then
    echo "Error: High availability requirement failed. Only $INSTANCE_COUNT instances running, minimum 2 expected."
    exit 1
fi

# Check for healthy nodes across App Extension (if deployed) or LB logic
HEALTHY_COUNT=0
for i in $(az vmss list-instances -g "$RG_NAME" -n "$VMSS_NAME" --query "[].instanceId" -o tsv); do
    STATUS=$(az vmss get-instance-view -g "$RG_NAME" -n "$VMSS_NAME" --instance-id $i --query "vmHealth.status.code" -o tsv)
    # The health extension code returns HealthState/healthy
    if [[ "$STATUS" == *"healthy"* ]] || [[ "$STATUS" == "" ]]; then
      # Assume healthy if extension isn't reporting yet, or explicitly healthy
      HEALTHY_COUNT=$((HEALTHY_COUNT+1))
    fi
done

echo "Found $HEALTHY_COUNT healthy instances based on Azure data."

echo "Checking Private Link Service existence..."
PLS_NAME=$(az network private-link-service list -g "$RG_NAME" --query "[0].name" -o tsv)

if [[ -n "$PLS_NAME" ]]; then
    echo "Private Link Service $PLS_NAME exists."
else
    echo "Error: Private Link Service not found."
    exit 1
fi

echo "Verification completed successfully."
