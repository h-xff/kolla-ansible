#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output for Ansible
export PYTHONUNBUFFERED=1

function test_ssl_logged {
    . /etc/kolla/admin-openrc.sh
    curl -L https://github.com/drwetter/testssl.sh/archive/refs/tags/v3.0.7.tar.gz \
    -o /tmp/testssl.tar.gz && tar zxvf /tmp/testssl.tar.gz -C /tmp
    haproxy_ip=$(echo $OS_AUTH_URL | egrep -o '([0-9]{1,3}[.]){3}[0-9]{1,3}')
    bash /tmp/testssl.sh-3.0.7/testssl.sh $haproxy_ip
}

function test_ssl {
    echo "Testing HAProxy SSL"
    log_file=/tmp/logs/ansible/test-ssl
    test_ssl_logged > $log_file 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing HAProxy SSL failed. See ansible/test-ssl for details"
    else
        echo "Successfully tested HAProxy SSL. See ansible/test-ssl for details"
    fi

    return $result
}

test_ssl
