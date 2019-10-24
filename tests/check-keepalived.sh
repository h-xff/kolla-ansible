#!/bin/bash

# Check for problems with keepalived.

set -o errexit
set -o pipefail
set -o xtrace

docker logs keepalived 2>&1

docker logs keepalived 2>&1 | grep -Ei 'fault|exited|timed out'

if docker logs keepalived 2>&1 | grep -Ei 'fault|exited|timed out' &>/dev/null; then
    echo "Keepalived problems present"
    exit 1
fi
