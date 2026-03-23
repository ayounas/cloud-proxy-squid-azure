#!/usr/bin/env bash
set -e

CONFIG_FILE=$1

if [[ -z "$CONFIG_FILE" ]]; then
    echo "Usage: $0 <path-to-squid.conf>"
    exit 1
fi

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "Error: Configuration file $CONFIG_FILE not found."
    exit 1
fi

echo "Validating Squid configuration: $CONFIG_FILE"

# Run squid syntax check using podman/docker
docker run --rm -v "$(realpath $CONFIG_FILE)":/etc/squid/squid.conf:ro ubuntu/squid:latest squid -k parse -f /etc/squid/squid.conf

if [[ $? -eq 0 ]]; then
    echo "Configuration is valid."
    exit 0
else
    echo "Configuration validation failed!"
    exit 1
fi
