#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

export PYTHONUNBUFFERED=1
RAW_INVENTORY=/etc/kolla/inventory


function init_runonce {
    echo "Initialising OpenStack resources via init-runonce"
    kolla-ansible -i ${RAW_INVENTORY} -vvv \
      -e kolla_init_external_subnet_cidr="${EXT_NET_CIDR}" \
      -e kolla_init_external_subnet_allocation_start="${EXT_NET_RANGE_START}" \
      -e kolla_init_external_subnet_allocation_end="${EXT_NET_RANGE_END}" \
      -e kolla_init_external_subnet_gateway="${EXT_NET_GATEWAY}" \
      init &> /tmp/logs/ansible/init-runonce
}


init_runonce
