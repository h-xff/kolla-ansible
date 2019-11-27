#!/bin/bash

set -o xtrace
set -o errexit

export PYTHONUNBUFFERED=1


KOLLA_SWIFT_BASE_IMAGE="kolla/$BASE_DISTRO-$INSTALL_TYPE-swift-base:$TAG"


function init_swift_logged {
    next_port=6000

    for ring in object container account; do
        # get the *.builder files
        sudo docker run \
            --rm \
            -v /etc/kolla/config/swift/:/etc/kolla/config/swift/ \
            $KOLLA_SWIFT_BASE_IMAGE \
            swift-ring-builder \
            /etc/kolla/config/swift/$ring.builder create 10 3 1

        # add nodes to them
        for node in ${STORAGE_NODES[@]}; do
            sudo docker run \
                --rm \
                -v /etc/kolla/config/swift/:/etc/kolla/config/swift/ \
                $KOLLA_SWIFT_BASE_IMAGE \
                swift-ring-builder \
                /etc/kolla/config/swift/$ring.builder add r1z1-${node}:$next_port/ci_only_swift_fs 1
        done

        # get the *.gz files
        sudo docker run \
            --rm \
            -v /etc/kolla/config/swift/:/etc/kolla/config/swift/ \
            $KOLLA_SWIFT_BASE_IMAGE \
            swift-ring-builder \
            /etc/kolla/config/swift/$ring.builder rebalance

        # display contents for debugging
        sudo docker run \
            --rm \
            -v /etc/kolla/config/swift/:/etc/kolla/config/swift/ \
            $KOLLA_SWIFT_BASE_IMAGE \
            swift-ring-builder \
            /etc/kolla/config/swift/$ring.builder

        # next ring = next port
        (( next_port++ ))
    done
}

function init_swift {
    echo "Initialising Swift"
    init_swift_logged &> /tmp/logs/ansible/init-swift
}


init_swift
