#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function bootstrap_servers {
    RAW_INVENTORY=/etc/kolla/inventory
    # NOTE(mgoddard): The kolla user will not exist at this point, so use the
    # current user to bootstrap.
    tools/kolla-ansible -i ${RAW_INVENTORY} -e ansible_user=$USER -vvv bootstrap-servers &> /tmp/logs/ansible/bootstrap-servers
}

bootstrap_servers
