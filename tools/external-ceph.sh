#!/usr/bin/env bash
# This scripts for external-ceph-guide and executed on external ceph mon node.
set -o xtrace

CEPH_CONFIG_DIR='/etc/ceph/'

# Set the ceph user of Glance,Nova, Cinder and Cinder_Backup..
# These variabels should be set suitable for your partical environment.
GLANCE_USER=glance
NOVA_USER=nova
CINDER_USER=cinder
CINDER_BACKUP_USER=cinder-backup

# If not existing Ceph storage pools, create the storage pools.
# Set the pg and pgp num of ceph pool, default 128 128.
POOL_PG=128
POOL_PGP=128

# Clean old configuration files.
rm -rf ./config
echo "Delete the old dir."

# Configure glance
function glance_config {
    mkdir  -p ./config/glance
    cat  > ./config/glance/glance-api.conf << EOF
[DEFAULT]
show_image_direct_url = True
[glance_store]
stores = rbd
default_store = rbd
rbd_store_pool = images
rbd_store_user = $GLANCE_USER
rbd_store_ceph_conf = /etc/ceph/ceph.conf
EOF

    cp $CEPH_CONFIG_DIR/ceph.conf ./config/glance/ceph.conf
    ceph auth get client.$GLANCE_USER|head -2  > ./config/glance/ceph.client.glance.keyring

    echo "The glance config files has been created."
    echo "##############################################################"
}

#Configure cinder
function cinder_config {
    mkdir -p ./config/cinder/{cinder-volume,cinder-backup}
    cat > ./config/cinder/cinder-volume.conf << EOF
[DEFAULT]
enabled_backends=rbd-1
[rbd-1]
rbd_ceph_conf=/etc/ceph/ceph.conf
rbd_user= $CINDER_USER
backend_host=rbd:volumes
rbd_pool=volumes
volume_backend_name=rbd-1
volume_driver=cinder.volume.drivers.rbd.RBDDriver
rbd_secret_uuid = {{ cinder_rbd_secret_uuid }}
EOF

    cat > ./config/cinder/cinder-backup.conf << EOF
[DEFAULT]
backup_ceph_conf=/etc/ceph/ceph.conf
backup_ceph_user= $CINDER_BACKUP_USER
backup_ceph_chunk_size = 134217728
backup_ceph_pool=backups
backup_driver = cinder.backup.drivers.ceph
backup_ceph_stripe_unit = 0
backup_ceph_stripe_count = 0
restore_discard_excess_bytes = true
EOF

    cp $CEPH_CONFIG_DIR/ceph.conf ./config/cinder/ceph.conf
    ceph auth get client.$CINDER_USER|head -2  > ./config/cinder/cinder-volume/ceph.client.cinder.keyring
    ceph auth get client.$CINDER_BACKUP_USER|head -2  > ./config/cinder/cinder-backup/ceph.client.cinder.keyring

    echo "The cinder config files has been created."
    echo "##############################################################"
}

#Configure nova
function nova_config {
    mkdir ./config/nova
    cat > ./config/nova/nova-compute.conf << EOF
[DEFAULT]
block_device_allocate_retries = 300
[libvirt]
images_rbd_pool=vms
images_type=rbd
images_rbd_ceph_conf=/etc/ceph/ceph.conf
rbd_user= $NOVA_USER
inject_password = true
inject_partition = -1
EOF

    cp $CEPH_CONFIG_DIR/ceph.conf  ./config/nova/ceph.conf
    ceph auth get client.$NOVA_USER|head -2  > ./config/nova/ceph.client.nova.keyring
    ceph auth get client.$CINDER_USER|head -2  > ./config/nova/ceph.client.cinder.keyring

    echo "The nova config files has been created."
    echo "##############################################################"
}

#Configure the ceph cluster and create the ceph pool.
function ceph_pool_create {
    if [[ $(ceph osd pool ls|grep images) ]]; then
        echo "The POOL images already EXISTS."
    else
        ceph osd pool create images $POOL_PG $POOL_PGP
    fi

    if [[ $(ceph osd pool ls|grep volumes) ]]; then
        echo "The POOL volumes already  EXISTS."
    else
        ceph osd pool create volumes $POOL_PG $POOL_PGP
    fi

    if [[ $(ceph osd pool ls|grep backups) ]]; then
        echo "The POOL backups already  EXISTS."
    else
        ceph osd pool create backups $POOL_PG $POOL_PGP
    fi

    if [[ $(ceph osd pool ls|grep vms) ]]; then
        echo "The POOL vms already  EXISTS."
    else
        ceph osd pool create vms $POOL_PG $POOL_PGP
    fi

    echo "#############################################################"
    echo "The pool of external ceph cluster has been created !"
}

#Create the ceph user for glance, nova, cinder and cinder-backup.
function ceph_user_create {
    ceph auth get-or-create client.nova \
    mon 'allow r' \
    osd 'allow class-read object_prefix rbd_children, \
         allow rwx pool=volumes, \
         allow rwx pool=vms, \
         allow rwx pool=images'
    ceph auth get-or-create client.cinder \
    mon 'allow r' \
    osd 'allow class-read object_prefix rbd_children, \
         allow rwx pool=volumes, \
         allow rwx pool=vms, \
         allow rx pool=images'
    ceph auth get-or-create client.cinder-backup \
    mon 'allow r' \
    osd 'allow class-read object_prefix rbd_children, \
         allow rwx pool=cinder-backups'
    ceph auth get-or-create client.glance \
    mon 'allow r' \
    osd 'allow class-read object_prefix rbd_children, \
         allow rwx pool=images'

    echo "#############################################################"
    echo "The user of external ceph cluster has been created !"
}

glance_config
cinder_config
nova_config
ceph_pool_create
ceph_user_create

echo "###############################################################"
echo "Copy the ./config directory to kolla-deploy-node:/etc/kolla/, then run kolla-ansible deploy."
