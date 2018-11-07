#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function test_tacker {
    sh contrib/demos/tacker/deploy-tacker-demo
    sleep 30
    openstack vim list
    openstack vnf list
    openstack vnf descriptor list
    openstack endpoint list
    openstack --debug vnf show kolla-sample-vnf | awk '{buf=buf"\n"$0} $2=="status" && $4!="ACTIVE" {failed="yes"}; END {if (failed=="yes") {print buf; exit 1}}'
}

function test_barbican {
    openstack secret list
}

function test_mistral {
    openstack workflow list
    openstack workflow execution list
    openstack action execution list
}

function test_nova {
    openstack server list
}

function test_heat {
    openstack stack list
}

function install_requirements {
        sudo -H pip install --ignore-installed -U "python-tackerclient" \
                                                  "python-heatclient" \
                                                  "networking-sfc" \
                                                  "python-mistralclient" \
                                                  "python-barbicanclient"
}


install_requirements
test_tacker
test_barbican
test_mistral
test_nova
test_heat
