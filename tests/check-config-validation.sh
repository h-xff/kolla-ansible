#!/bin/bash

# Copy config validation results to job logs.

set -o errexit
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

sudo cp -a /var/log/kolla/config-validate /tmp/logs/kolla/
