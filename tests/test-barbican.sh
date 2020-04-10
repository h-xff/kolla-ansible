#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail
set -o nounset

export PYTHONUNBUFFERED=1


function test_barbican_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    echo "TESTING: Barbican"

    openstack --debug secret list

    local secret_name=kollasecretname
    local secret_payload=kollasecretpayload

    local secret_href
    secret_href=`openstack --debug secret store --name $secret_name --payload $secret_payload -c 'Secret href' -f value`

    openstack --debug secret get "$secret_href"

    local saved_secret_payload
    saved_secret_payload=`openstack --debug secret get "$secret_href" --payload -f value`

    if [ "$saved_secret_payload" != "$secret_payload" ]; then
        echo 'Payload mismatch' >&2
        return 1
    fi

    openstack --debug secret list

    openstack --debug secret delete "$secret_href"

    openstack --debug secret list

    echo "SUCCESS: Barbican"
}

function test_barbican {
    echo "Testing Barbican"
    log_file=/tmp/logs/ansible/test-barbican
    if [[ -f $log_file ]]; then
        log_file=${log_file}-upgrade
    fi
    test_barbican_logged > $log_file 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Barbican failed. See ansible/test-barbican for details"
    else
        echo "Successfully tested Barbican. See ansible/test-barbican for details"
    fi
    return $result
}


test_barbican
