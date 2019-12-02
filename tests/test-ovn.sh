#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function test_ovn_logged {

    # Source OpenStack credentials
    . /etc/kolla/admin-openrc.sh

    # Activate virtualenv to access Masakari client
    . ~/openstackclient-venv/bin/activate

    sudo docker exec ovn_northd ls -l /var/run/ovn
    sudo docker exec ovn_northd ls -l /var/run/
    sudo docker exec ovn_northd ls -l /run/
    sudo docker exec ovn_northd ovn-nbctl show
    sudo docker exec ovn_northd ovn-sbctl show

    # Exit virtualenv
    deactivate
}

function test_ovn {
    echo "Testing OVN"
    test_ovn_logged > /tmp/logs/ansible/test-ovn 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing OVN failed. See ansible/test-ovn for details"
    else
        echo "Successfully tested OVN. See ansible/test-ovn for details"
    fi
    return $result
}

test_ovn
