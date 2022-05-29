#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

export PYTHONUNBUFFERED=1

shopt -s expand_aliases

alias curl='sudo docker exec kolla_toolbox curl'
alias openstack='sudo docker exec --env-file /tmp/kolla-env kolla_toolbox openstack'


function init_runonce {
    . /etc/kolla/admin-openrc.sh
    env | grep -E '^OS_' > /tmp/kolla-env

    echo "Initialising OpenStack resources via init-runonce"
    KOLLA_DEBUG=1 source tools/init-runonce |& gawk '{ print strftime("%F %T"), $0; }' &> /tmp/logs/ansible/init-runonce
}


init_runonce
