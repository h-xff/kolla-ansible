#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function upgrade {
    RAW_INVENTORY=/etc/kolla/inventory

    $KOLLA_ANSIBLE_VENV_PATH/bin/kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &> /tmp/logs/ansible/upgrade-prechecks
    $KOLLA_ANSIBLE_VENV_PATH/bin/kolla-ansible -i ${RAW_INVENTORY} -vvv pull &> /tmp/logs/ansible/pull-upgrade
    $KOLLA_ANSIBLE_VENV_PATH/bin/kolla-ansible -i ${RAW_INVENTORY} -vvv upgrade &> /tmp/logs/ansible/upgrade

    # NOTE(yoctozepto): These actions remove the leftovers of the admin port.
    # TODO(yoctozepto): Remove after Zed.
    $KOLLA_ANSIBLE_VENV_PATH/bin/kolla-ansible -i ${RAW_INVENTORY} -vvv deploy --tags keystone &> /tmp/logs/ansible/upgrade-deploy
    $KOLLA_ANSIBLE_VENV_PATH/bin/kolla-ansible -i ${RAW_INVENTORY} -vvv post-deploy &> /tmp/logs/ansible/upgrade-post-deploy
}


upgrade
