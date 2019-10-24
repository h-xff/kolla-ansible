#!/bin/bash

# Check for problems with keepalived.

set -o errexit
set -o pipefail
set -o xtrace

# NOTE(yoctozepto): Stop on docker failure before proceeding to check the logs
LOGS=`sudo docker logs --timestamps keepalived 2>&1`

if echo "$LOGS" | grep -E 'signal|timed out|FAULT|exited'; then
    echo "Keepalived problems present ^"
    exit 1
fi
