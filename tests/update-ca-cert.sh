#!/bin/bash

set -o xtrace
set -o errexit

function update_ca_cert_logged {
    sudo docker logs pebble
    # update environment variables
    sudo echo "export OS_CACERT=/tmp/pebble_cacert.pem" >> /etc/kolla/admin-openrc.sh
    cat /etc/kolla/admin-openrc.sh
    # update globals.yml
    sed -i "/openstack_cacert:*/c\openstack_cacert: \"/tmp/pebble_cacert.pem\"" /etc/kolla/globals.yml
}

function update_ca_cert {
    echo "Update CA Cert"
    update_ca_cert_logged &> /tmp/logs/ansible/update-ca-cert
}

update_ca_cert
