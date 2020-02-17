#!/bin/bash

set -o xtrace
set -o errexit

export PYTHONUNBUFFERED=1


function init_runonce {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    echo "Initialising OpenStack resources via init-runonce"
    export EXT_NET_CIDR='${API_NETWORK_PREFIX}.0/${API_NETWORK_PREFIX_LEN}'
    export EXT_NET_RANGE='start=${API_NETWORK_PREFIX}.150,end=${API_NETWORK_PREFIX}.199' 
    export EXT_NET_GATEWAY='${API_NETWORK_PREFIX}.1'
    tools/init-runonce &> /tmp/logs/ansible/init-runonce
}


init_runonce
