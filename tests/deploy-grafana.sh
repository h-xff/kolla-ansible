#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function deploy {

    RAW_INVENTORY=/etc/kolla/inventory
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    # Actually do the deployment
    kolla-ansible -i ${RAW_INVENTORY} -vvv --tags grafana deploy &>> /tmp/logs/ansible/deploy
}


deploy
