#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function reconfigure {
    RAW_INVENTORY=/etc/kolla/inventory

    # TODO(jeffrey4l): make some configure file change and
    # trigger a real reconfigure
    echo "Running kolla-ansible prechecks, reconfigure, check."
    kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks 2>&1 | tee /tmp/logs/ansible/reconfigure-prechecks
    kolla-ansible -i ${RAW_INVENTORY} -vvv reconfigure 2>&1 | tee /tmp/logs/ansible/reconfigure
    kolla-ansible -i ${RAW_INVENTORY} -vvv check 2>&1 | tee /tmp/logs/ansible/check-reconfigure
}


reconfigure
