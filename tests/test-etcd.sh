#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output
export PYTHONUNBUFFERED=1

function test_etcd {
    ETCD_ENDPOINT_STATUS=$(sudo docker exec etcd etcdctl --write-out=table --cluster endpoint status)
    ETCD_ENDPOINT_HEALTH=$(sudo docker exec etcd etcdctl --write-out=table --cluster endpoint health)
    ETCD_KV_HASH=$(sudo docker exec etcd etcdctl --write-out=table --cluster endpoint hashkv)

    echo "=== Etcd endpoint status ==="
    echo $ETCD_ENDPOINT_STATUS
    echo "=== Etcd endpoint health ==="
    echo $ETCD_ENDPOINT_HEALTH
    echo "=== Etcd KV hash ==="
    echo $ETCD_KV_HASH
}

function test_etcd_logged {
    test_etcd
}

function test_etcd_setup {
    echo "Testing etcd"
    test_etcd_logged &> /tmp/logs/ansible/test-etcd
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing etcd failed. See ansible/test-ovn for details"
    else
        echo "Successfully tested etcd. See ansible/test-ovn for details"
    fi
    return $result
}

container_engine=${1:-docker}
test_etcd_setup
