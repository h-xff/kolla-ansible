#!/bin/bash

set -o xtrace
set -o errexit
export PYTHONUNBUFFERED=1

VAULT_ADDR="http://127.0.0.1:8200"
VAULT_TOKEN="root"
VAULT_NAMESPACE="barbican"

if command -v lsb_release &>/dev/null; then
    BASE_DISTRO=$(lsb_release -is | tr '[:upper:]' '[:lower:]')
else
    BASE_DISTRO="unknown"
fi

function install_vault {
    echo "Installing Vault..."
    if [[ "$BASE_DISTRO" == "ubuntu" || "$BASE_DISTRO" == "debian" ]]; then
        curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
        echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
            | sudo tee /etc/apt/sources.list.d/hashicorp.list
        sudo apt-get update -y
        sudo apt-get install -y vault jq
    else
        sudo dnf install -y yum-utils
        sudo dnf config-manager --add-repo https://rpm.releases.hashicorp.com/RHEL/hashicorp.repo
        sudo dnf install -y vault jq
    fi
}

function start_vault {
    echo "Starting Vault in dev mode..."
    pkill -x vault || true
    setsid vault server --dev \
        --dev-root-token-id="${VAULT_TOKEN}" \
        --dev-listen-address="0.0.0.0:8200" \
        >/tmp/vault.log 2>&1 &
    sleep 5
}

function configure_vault_for_barbican {
    echo "Configuring Vault for Barbican..."
    export VAULT_ADDR=$VAULT_ADDR
    export VAULT_TOKEN=$VAULT_TOKEN

    vault secrets enable -path=${VAULT_NAMESPACE} kv || true

    vault policy write barbican-policy - <<EOF
path "${VAULT_NAMESPACE}/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}
EOF

    vault token create -policy=barbican-policy -field=token > /tmp/barbican-vault-token
}

function configure_barbican_backend {
    echo "Configuring Barbican backend in /etc/kolla/globals.yml..."

    local globals_file="/etc/kolla/globals.yml"
    sudo cp "${globals_file}" "${globals_file}.bak.$(date +%s)" || true

    function uncomment_key {
        local key="$1"
        sudo sed -i "s|^#\(${key}:\)|\1|" "${globals_file}"
    }

    function set_yaml_var {
        local key="$1"
        local value="$2"
        uncomment_key "$key"
        if grep -q "^${key}:" "${globals_file}"; then
            sudo sed -i "s|^${key}:.*|${key}: ${value}|" "${globals_file}"
        else
            echo "${key}: ${value}" | sudo tee -a "${globals_file}" > /dev/null
        fi
    }

    set_yaml_var "enable_barbican" '"yes"'
    set_yaml_var "barbican_secret_store_plugin" '"vault_plugin"'
    set_yaml_var "barbican_vault_token" "\"$(cat /tmp/barbican-vault-token)\""
    set_yaml_var "barbican_vault_url" "\"${VAULT_ADDR}\""
    set_yaml_var "barbican_vault_mount_point" "\"${VAULT_NAMESPACE}\""
    set_yaml_var "barbican_vault_ssl" '"false"'

    echo "Reconfiguring Barbican service with kolla-ansible..."
    RAW_INVENTORY=/etc/kolla/inventory
    if [[ -n "$VIRTUAL_ENV" ]]; then
    deactivate
    fi
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate
    KOLLA_LOG="/tmp/logs/ansible/reconfigure-barbican.log"

    #BUG - https://bugs.launchpad.net/kolla-ansible/+bug/2120846
    kolla-ansible reconfigure -i ${RAW_INVENTORY} --tags loadbalancer -vvv
    kolla-ansible stop -i ${RAW_INVENTORY} --tags loadbalancer --yes-i-really-really-mean-it
    kolla-ansible deploy-containers -i ${RAW_INVENTORY} --tags loadbalancer

    kolla-ansible reconfigure -i ${RAW_INVENTORY} --tags barbican -vvv &> "$KOLLA_LOG" || {
        echo "[e] kolla-ansible reconfigure failed. See $KOLLA_LOG"
        cat "$KOLLA_LOG"
        exit 1
    }
    deactivate
}

function test_barbican_secret {
    echo "Testing Barbican secret creation..."
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    local attempt=0
    local SECRET_REF=""
    while [[ $attempt -lt 5 ]]; do
        if SECRET_REF=$(openstack secret store --name test-secret --payload "supersecret" -f value -c "Secret href"); then
            echo "Secret created successfully: $SECRET_REF"
            break
        fi
        echo "Waiting for Barbican to accept secrets..."
        attempt=$((attempt+1))
        sleep 5
    done

    if [[ -z "$SECRET_REF" ]]; then
        echo "[e] Failed to create secret in Barbican"
        exit 1
    fi

    local PAYLOAD
    PAYLOAD=$(openstack secret get ${SECRET_REF} --payload -f value)
    if [[ "$PAYLOAD" != "supersecret" ]]; then
        echo "[e] Payload mismatch! Expected 'supersecret' but got '${PAYLOAD}'"
        exit 1
    fi

    echo "Barbican secret verified successfully."
}

function test_encrypted_volume {
    echo "Testing encrypted volume creation..."
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    if ! openstack volume type show encrypted-test &>/dev/null; then
        openstack volume type create encrypted-test
        openstack volume type set --encryption-provider luks \
            --encryption-cipher aes-xts-plain64 \
            --encryption-key-size 256 \
            --encryption-control-location front-end encrypted-test
    fi

    VOL_ID=$(openstack volume create --size 1 --type encrypted-test enc-vol -f value -c id)
    if [[ -z "$VOL_ID" ]]; then
        echo "[e] Failed to create encrypted volume"
        exit 1
    fi

    local ENCRYPTED
    ENCRYPTED=$(openstack volume show $VOL_ID -f value -c encrypted)
    if [[ "$ENCRYPTED" != "True" && "$ENCRYPTED" != "true" ]]; then
        echo "[e] Volume $VOL_ID is not encrypted"
        exit 1
    fi

    sleep 5
    openstack volume show $VOL_ID
    echo "Encrypted volume created and verified: $VOL_ID"
}

function test_vault_barbican_logged {
    mkdir -p /tmp/logs/ansible
    LOG_FILE="/tmp/logs/ansible/test-vault-barbican.log"
    {
        install_vault
        start_vault
        configure_vault_for_barbican
        configure_barbican_backend
        test_barbican_secret
        #test_encrypted_volume
    } &> "$LOG_FILE"
}

function test_vault_barbican {
    echo "Testing Vault-Barbican integration"
    test_vault_barbican_logged > /tmp/logs/ansible/test-vault-barbican 2>&1
    local result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Vault-Barbican integration failed. See /tmp/logs/ansible/test-vault-barbican.log for details"
    else
        echo "Successfully tested Vault-Barbican integration. See /tmp/logs/ansible/test-vault-barbican.log for details"
    fi
    return $result
}

test_vault_barbican

if [[ $? -ne 0 ]]; then
    echo "[e] Vault-Barbican test failed. Full logs:"
    cat /tmp/logs/ansible/test-vault-barbican.log
    exit 1
fi
