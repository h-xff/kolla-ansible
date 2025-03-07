#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function install_jq {
    if [[ "debian" == $BASE_DISTRO || "ubuntu" == $BASE_DISTRO ]]; then
        sudo apt-get update -y && sudo apt-get install -y jq
    else
        sudo dnf install -y jq
    fi
}

function reconfigure {
    RAW_INVENTORY=/etc/kolla/inventory

    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    install_jq

    # TODO(jeffrey4l): make some configure file change and
    # trigger a real reconfigure
    # NOTE(mnasiadka): Remove OVN DB containers and volumes on primary to test recreation
    if [[ $SCENARIO == "ovn" ]]; then
        sudo ${CONTAINER_ENGINE} rm -f ovn_nb_db ovn_sb_db && sudo ${CONTAINER_ENGINE} volume rm ovn_nb_db ovn_sb_db
    fi
    kolla-ansible prechecks -i ${RAW_INVENTORY} -vvv &> /tmp/logs/ansible/reconfigure-prechecks
    kolla-ansible config generate -i ${RAW_INVENTORY} -vvv &> /tmp/logs/ansible/config-generate
    export CONFIG_ID=$(kolla-ansible config list --format json | jq '.[0].id' --raw-output)
    kolla-ansible reconfigure --config-id ${CONFIG_ID} -i ${RAW_INVENTORY} -vvv &> /tmp/logs/ansible/reconfigure
}


reconfigure
