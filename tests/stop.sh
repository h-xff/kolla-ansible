#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function stop {
    RAW_INVENTORY=/etc/kolla/inventory

    # TODO(egonzalez): Skip some containers to stop and verify
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv stop --yes-i-really-really-mean-it > /tmp/logs/ansible/stop
}


stop
