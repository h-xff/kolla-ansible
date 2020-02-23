#!/bin/bash

set -o xtrace
set -o errexit

export PYTHONUNBUFFERED=1


function init_runonce {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    echo "Initialising OpenStack resources via init-runonce"
    tools/init-runonce &> /tmp/logs/ansible/init-runonce

    echo "Setting local address on external bridge"
    if [[ $SCENARIO == "linuxbridge" ]]; then
        # NOTE(yoctozepto): linuxbridge agent manages its bridges by itself
        # hence, we need to find its current name
        devname=$(basename $(readlink /sys/class/net/${EXT_NET_SLAVE_DEVICE}/master))
        sudo ip addr add ${EXT_NET_LOCAL_ADDR} dev ${devname}
    else
        sudo ip addr add ${EXT_NET_LOCAL_ADDR} dev br-ex
        sudo ip link set br-ex up
    fi
}


init_runonce
