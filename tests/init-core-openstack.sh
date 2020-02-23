#!/bin/bash

set -o xtrace
set -o errexit

export PYTHONUNBUFFERED=1


function init_runonce {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    echo "Initialising OpenStack resources via init-runonce"
    tools/init-runonce &> /tmp/logs/ansible/init-runonce

    echo "Setting local address on br-ex"
    sudo ip addr add ${BR_EX_ADDR} dev br-ex
    sudo ip link set br-ex up
}


init_runonce
