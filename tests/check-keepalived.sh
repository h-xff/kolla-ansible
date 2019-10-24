#!/bin/bash

# Check for problems with keepalived.

set -o errexit
set -o pipefail
set -o xtrace

# NOTE(yoctozepto): Stop on docker failure before proceeding to check the logs
LOGS=`sudo docker logs --timestamps keepalived 2>&1`

# FIXME(yoctozepto): ignoring FAULT for now because we get it by design
# see https://bugs.launchpad.net/kolla-ansible/+bug/1864810
if echo "$LOGS" | grep -E 'signal|timed out'; then
    echo "Keepalived problems present ^"
    exit 1
fi
