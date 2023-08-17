#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function reconfigure {
    RAW_INVENTORY=/etc/kolla/inventory

    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    # TODO(jeffrey4l): make some configure file change and
    # trigger a real reconfigure
    # NOTE(mnasiadka): Remove OVN DB containers and volumes on primary to test recreation
    if [[ $SCENARIO == "ovn" ]]; then
        sudo ${CONTAINER_ENGINE} rm -f ovn_nb_db ovn_sb_db && sudo ${CONTAINER_ENGINE} volume rm ovn_nb_db ovn_sb_db
    fi
<<<<<<< PATCH SET (6c4c8a WIP: fail when systemd unit fails to stop)
    kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &> /tmp/logs/ansible/reconfigure-prechecks
    kolla-ansible -i ${RAW_INVENTORY} -vvv reconfigure &> /tmp/logs/ansible/reconfigure
    deactivate
}

function stop {
    RAW_INVENTORY=/etc/kolla/inventory

    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    kolla-ansible -i ${RAW_INVENTORY} -vvv stop --yes-i-really-really-mean-it --skip-tags haproxy,rabbitmq,mariadb &> /tmp/logs/ansible/stop

    deactivate
=======
    kolla-ansible prechecks -i ${RAW_INVENTORY} -vvv &> /tmp/logs/ansible/reconfigure-prechecks
    kolla-ansible reconfigure -i ${RAW_INVENTORY} -vvv &> /tmp/logs/ansible/reconfigure
>>>>>>> BASE      (fa736f Merge "ironic: Change Prometheus metrics dir")
}


reconfigure
stop
