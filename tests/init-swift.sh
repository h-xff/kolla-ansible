#!/bin/bash

set -o xtrace
set -o errexit

export PYTHONUNBUFFERED=1


KOLLA_SWIFT_BASE_IMAGE="kolla/$BASE_DISTRO-$INSTALL_TYPE-swift-base:$TAG"


function init_swift_logged {
    mkdir -p /etc/kolla/config/swift

    next_port=6000

    for ring in object container account; do
        docker run \
            --rm \
            -v /etc/kolla/config/swift/:/etc/kolla/config/swift/ \
            $KOLLA_SWIFT_BASE_IMAGE \
            swift-ring-builder \
                /etc/kolla/config/swift/$ring.builder create 10 3 1

        for node in ${STORAGE_NODES[@]}; do
            docker run \
                --rm \
                -v /etc/kolla/config/swift/:/etc/kolla/config/swift/ \
                $KOLLA_SWIFT_BASE_IMAGE \
                swift-ring-builder \
                /etc/kolla/config/swift/$ring.builder add r1z1-${node}:$next_port/ci_only_swift_fs 1
        done

        (( next_port++ ))
    done
}

function init_swift {
    echo "Initialising Swift"
    init_swift_logged &> /tmp/logs/ansible/init-swift
}


init_swift
