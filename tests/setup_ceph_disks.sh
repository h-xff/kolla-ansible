#!/bin/bash -xe

mkdir -p /opt/data/kolla

dd if=/dev/zero of=/opt/data/kolla/ceph-bs-osd0.img bs=5M count=2048
LOOP=$(losetup -f)
losetup $LOOP /opt/data/kolla/ceph-bs-osd0.img
parted $LOOP -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP_BS_OSD1 1 -1

partprobe $LOOP

ls -alh /dev

losetup -a
