#!/bin/bash

# Check for CRITICAL, ERROR or WARNING messages in log files.

set -o errexit
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

ls /tmp/logs
ls /tmp/logs/docker_logs

echo "other"

openssl s_client -showcerts -connect https://primary

ls /etc/kolla

. /etc/kolla/admin-openrc.sh

LELOGNAME=/tmp/logs/docker_logs/letsencrypt_certbot.txt
if grep -q "Exiting abnormally" "$LELOGNAME"; then
    exit 1
fi


DASHBOARD_URL=${OS_AUTH_URL%:*}

echo "DASHBOARD: $DASHBOARD_URL"

openssl s_client -showcerts -connect "$DASHBOARD_URL"

echo "now test"

if openssl s_client -showcerts -connect "$DASHBOARD_URL"  | grep -q "Pebble"; then
    echo 'Pebble issued certificate'
else
    echo 'Pebble did not issue certificate'
    exit 1
fi
