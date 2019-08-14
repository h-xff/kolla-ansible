#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

mkdir -p /opt/data/kolla

if [ $1 = 'cinder-lvm' ]; then
    # cinder-volumes volume group
    free_device=$(losetup -f)
    fallocate -l 5G /var/lib/cinder_data.img
    losetup $free_device /var/lib/cinder_data.img
    pvcreate $free_device
    vgcreate cinder-volumes $free_device

elif [ $1 = 'filestore' ]; then
    #setup devices for Kolla Ceph filestore OSD
    dd if=/dev/zero of=/opt/data/kolla/ceph-osd1.img bs=5M count=1000
    LOOP=$(losetup -f)
    losetup $LOOP /opt/data/kolla/ceph-osd1.img
    parted $LOOP -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP_OSD1 1 -1

    dd if=/dev/zero of=/opt/data/kolla/ceph-journal1.img bs=5M count=512
    LOOP=$(losetup -f)
    losetup $LOOP /opt/data/kolla/ceph-journal1.img
    parted $LOOP -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP_OSD1_J 1 -1

elif [ $1 = 'ceph-lvm' ]; then
    yum -y install nvme-cli nvmetcli
    modprobe nvme_loop
    dd if=/dev/zero of=/opt/data/kolla/ceph-osd1.img bs=10M count=1000
    LOOP=$(losetup -f)
    losetup $LOOP /opt/data/kolla/ceph-osd1.img
    cat <<EOF > /tmp/nvme-loop.json
    {
      "hosts": [
        {
          "nqn": "hostnqn"
        }
      ], 
      "ports": [
        {
          "addr": {
            "adrfam": "", 
            "traddr": "", 
            "treq": "not specified", 
            "trsvcid": "", 
            "trtype": "loop"
          }, 
          "portid": 1, 
          "referrals": [], 
          "subsystems": [
            "testnqn"
          ]
        }
      ], 
      "subsystems": [
        {
          "allowed_hosts": [
            "hostnqn"
          ], 
          "attr": {
            "allow_any_host": "0"
          }, 
          "namespaces": [
            {
              "device": {
                "nguid": "ef90689c-6c46-d44c-89c1-4067801309a8", 
                "path": "${LOOP}"
              }, 
              "enable": 1, 
              "nsid": 1
            }
          ], 
          "nqn": "testnqn"
        }
      ]
    }
EOF
    cat /tmp/nvme-loop.json
    nvmetcli restore /tmp/nvme-loop.json
    nvme connect -t loop -n testnqn -q hostnqn
    nvme list

else
    # Setup devices for Kolla Ceph bluestore OSD
    dd if=/dev/zero of=/opt/data/kolla/ceph-osd0.img bs=5M count=100
    LOOP=$(losetup -f)
    losetup $LOOP /opt/data/kolla/ceph-osd0.img
    parted $LOOP -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP_BS_OSD0 1 -1

    dd if=/dev/zero of=/opt/data/kolla/ceph-osd0-b.img bs=5M count=1000
    LOOP=$(losetup -f)
    losetup $LOOP /opt/data/kolla/ceph-osd0-b.img
    parted $LOOP -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP_BS_OSD0_B 1 -1

    dd if=/dev/zero of=/opt/data/kolla/ceph-osd0-w.img bs=5M count=200
    LOOP=$(losetup -f)
    losetup $LOOP /opt/data/kolla/ceph-osd0-w.img
    parted $LOOP -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP_BS_OSD0_W 1 -1

    dd if=/dev/zero of=/opt/data/kolla/ceph-osd0-d.img bs=5M count=200
    LOOP=$(losetup -f)
    losetup $LOOP /opt/data/kolla/ceph-osd0-d.img
    parted $LOOP -s -- mklabel gpt mkpart KOLLA_CEPH_OSD_BOOTSTRAP_BS_OSD0_D 1 -1
fi

partprobe

