#!/bin/sh

mkdir /etc/kolla/config
tee /etc/kolla/config/ceph.conf <<-'EOF'
[global]
osd pool default size = 1
osd pool default min size = 1
EOF

tee /etc/kolla/config/ceph.conf <<-'EOF'
enable_ceph: "yes"
enable_ceph_rgw: "yes"
enable_cinder: "yes"
enable_ceph_rgw_keystone: "yes"
glance_backend_ceph: "yes"
EOF

#if you want to deploy one ceph disk,suppose it is /dev/vdc,pleanse use this
parted /dev/vdc -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP 1 -1

#if you want to deploy multi ceph disk,and all of them is /dev/vdc,pleanse use this
#ansible -i multinode all -m shell -a 'parted /dev/vdc -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP 1 -1'

kolla-ansible deploy -i /usr/share/kolla-ansible/ansible/inventory/multinode -t ceph
