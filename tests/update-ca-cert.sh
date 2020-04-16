#!/bin/bash

set -o xtrace
set -o errexit

function update_ca_cert_logged {
    sudo cp /etc/kolla/certificates/ca/root.crt /etc/kolla/certificates/ca/root.crt.bak
    sudo chmod 666 /etc/kolla/certificates/ca/root.crt.bak
    sudo cp /tmp/combined_cert.pem /etc/kolla/certificates/ca/root.crt
    sudo chmod 666 /etc/kolla/certificates/ca/root.crt
}

function update_ca_cert {
    echo "Update CA Cert"
    update_ca_cert_logged &> /tmp/logs/ansible/update-ca-cert
}

update_ca_cert
