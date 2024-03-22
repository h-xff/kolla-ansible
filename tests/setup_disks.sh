#!/bin/bash

# $1: scenario / ceph store type

set -o xtrace
set -o errexit
set -o pipefail

function prepare_disks_logged {
    local scenario="${1}"

    mkdir -p /opt/data/kolla

    if [[ "${scenario}" == "zun" ]]; then
        # create cinder-volumes volume group for cinder lvm backend
        free_device=$(losetup -f)
        fallocate -l 5G /var/lib/cinder_data.img
        losetup ${free_device} /var/lib/cinder_data.img
        pvcreate ${free_device}
        vgcreate cinder-volumes ${free_device}
    elif [[ "${scenario}" == "swift" ]]; then
        # swift partition
        free_device=$(losetup -f)

        set +o errexit
        for i in $(seq 1 5); do
            if [[ ! -e /var/lib/swift_data.img ]]; then
                fallocate -l 5G /var/lib/swift_data.img
            fi
            losetup -P ${free_device} /var/lib/swift_data.img
            parted ${free_device} -s -- mklabel gpt mkpart KOLLA_SWIFT_DATA 1 -1
            result=$?
            if [[ ${result} -ne 0 ]]; then
                lsblk ${free_device}
                losetup -d ${free_device}
                sleep 60
            else
                lsblk ${free_device}
                parted ${free_device} print || echo "parted not available"
                free_partition=$(blkid | grep "${free_device}" | grep KOLLA_SWIFT_DATA | awk -F ':' '{print $1}')
                break
            fi
        done
        if [[ ${result} -ne 0 ]]; then
            echo "parted ${free_device} -s -- mklabel gpt mkpart KOLLA_SWIFT_DATA 1 -1   << FAILED"
            exit 1
        fi
        set -o errexit

        mkfs.xfs -f -L d0 ${free_partition}
    elif [[ "${scenario}" == "ceph-lvm" ]]; then
        free_device=$(losetup -f)
        fallocate -l 5G /var/lib/ceph-osd1.img
        losetup ${free_device} /var/lib/ceph-osd1.img
        pvcreate ${free_device}
        vgcreate cephvg ${free_device}
        lvcreate -l 100%FREE -n cephlv cephvg
    else
        echo "Unknown type" >&2
        exit 1
    fi

    sync
    sleep 10
    partprobe
}

function prepare_disks {
    local scenario="${1}"

    echo "Preparing disks"

    log_file=/tmp/logs/ansible/prepare-disks
    if [[ -f "${log_file}" ]]; then
        log_file="${log_file}-upgrade"
    fi

    prepare_disks_logged ${scenario} > ${log_file} 2>&1
    result=$?
    if [[ ${result} -ne 0 ]]; then
        echo "Preparing disks for Openstack failed. See ansible/prepare-disks for details"
    else
        echo "Successfully prepared disks for OpenStack. See ansible/prepare-disks for details"
    fi
    return ${result}
}

prepare_disks "$@"
