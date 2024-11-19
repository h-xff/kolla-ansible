#!/bin/bash

set -o xtrace
set -o errexit
export PYTHONUNBUFFERED=1

# Vendor-agnostic variables for the secret store
SECRET_STORE_ADDR="http://127.0.0.1:8200"
SECRET_STORE_TOKEN="root"
SECRET_STORE_NAMESPACE="barbican"

if command -v lsb_release &>/dev/null; then
    BASE_DISTRO=$(lsb_release -is | tr '[:upper:]' '[:lower:]')
else
    BASE_DISTRO="unknown"
fi

function install_openbao {
    echo "Installing the latest OpenBao from GitHub..."
    if [[ "$BASE_DISTRO" == "ubuntu" || "$BASE_DISTRO" == "debian" ]]; then
        sudo apt-get update -y
        sudo apt-get install -y jq curl
    else
        echo "[e] This script only supports Debian/Ubuntu-based distributions for package installation."
        exit 1
    fi

    # Fetch the latest release version from the GitHub API
    LATEST_RELEASE_URL="https://api.github.com/repos/openbao/openbao/releases/latest"
    BAO_VERSION_TAG=$(curl -s $LATEST_RELEASE_URL | jq -r ".tag_name")

    if [[ -z "$BAO_VERSION_TAG" ]]; then
        echo "[e] Failed to fetch the latest version from GitHub."
        exit 1
    fi

    # Remove the 'v' prefix from the version tag for the file name
    BAO_VERSION=${BAO_VERSION_TAG#v}

    echo "Found latest version: $BAO_VERSION"

    # Use the correct .deb package name without the 'v'
    local BAO_PACKAGE="bao_${BAO_VERSION}_linux_amd64.deb"

    # Download the package directly from GitHub's release assets
    GITHUB_DOWNLOAD_URL="https://github.com/openbao/openbao/releases/download/${BAO_VERSION_TAG}/${BAO_PACKAGE}"
    curl -L -o "$BAO_PACKAGE" "$GITHUB_DOWNLOAD_URL"

    # Install the .deb package and resolve dependencies
    sudo dpkg -i "$BAO_PACKAGE"
    sudo apt-get install -f -y

    # Clean up the downloaded package
    rm "$BAO_PACKAGE"
}

function start_openbao {
    echo "Starting OpenBao in dev mode..."
    pkill -x openbao || true
    setsid bao server --dev \
        --dev-root-token-id="${SECRET_STORE_TOKEN}" \
        --dev-listen-address="0.0.0.0:8200" \
        >/tmp/openbao.log 2>&1 &
    sleep 5
}

function configure_openbao_for_barbican {
    echo "Configuring OpenBao for Barbican..."
    # The Barbican plugin still expects these variable names
    export VAULT_ADDR=$SECRET_STORE_ADDR
    export VAULT_TOKEN=$SECRET_STORE_TOKEN

    bao secrets enable -path=${SECRET_STORE_NAMESPACE} kv || true

    bao policy write barbican-policy - <<EOF
path "${SECRET_STORE_NAMESPACE}/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}
EOF

    bao token create -policy=barbican-policy -field=token > /tmp/barbican-openbao-token
}

function configure_barbican_backend {
    echo "Configuring Barbican backend in /etc/kolla/globals.yml..."

    local globals_file="/etc/kolla/globals.yml"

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

    set_yaml_var "enable_fluentd" '"yes"'
    set_yaml_var "enable_barbican" '"yes"'
    set_yaml_var "barbican_secret_store_plugin" '"vault_plugin"'
    set_yaml_var "barbican_vault_token" "\"$(cat /tmp/barbican-openbao-token)\""
    set_yaml_var "barbican_vault_url" "\"${SECRET_STORE_ADDR}\""
    set_yaml_var "barbican_vault_mount_point" "\"${SECRET_STORE_NAMESPACE}\""
    set_yaml_var "barbican_vault_ssl" '"false"'

    echo "Reconfiguring Barbican service with kolla-ansible..."
    RAW_INVENTORY=/etc/kolla/inventory
    if [[ -n "$VIRTUAL_ENV" ]]; then
        deactivate
    fi
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate
    KOLLA_LOG="/tmp/logs/ansible/reconfigure-barbican.log"

    #BUG - https://bugs.launchpad.net/kolla-ansible/+bug/2120846
    #BUG: Fluentd failed to collect logs from barbican-keystone-listener.log and barbican-worker.log
    # because the log files did not exist when the Fluentd container started. The enable_watch_timer
    # was set to false, preventing Fluentd from periodically checking for new files.
    kolla-ansible reconfigure -i ${RAW_INVENTORY} --tags barbican,fluentd,loadbalancer -vvv
    kolla-ansible stop -i ${RAW_INVENTORY} --tags barbican,fluentd,loadbalancer --yes-i-really-really-mean-it
    kolla-ansible deploy-containers -i ${RAW_INVENTORY} --tags fluentd,loadbalancer

    kolla-ansible reconfigure -i ${RAW_INVENTORY} --tags barbican -vvv &> "$KOLLA_LOG" || {
        echo "[e] kolla-ansible reconfigure failed. See $KOLLA_LOG"
        cat "$KOLLA_LOG"
        exit 1
    }
    sleep 60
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

function test_openbao_barbican_logged {
    mkdir -p /tmp/logs/ansible
    LOG_FILE="/tmp/logs/ansible/test-openbao-barbican.log"
    {
        install_openbao
        start_openbao
        configure_openbao_for_barbican
        configure_barbican_backend
        test_barbican_secret
        #test_encrypted_volume
    } &> "$LOG_FILE"
}

function test_openbao_barbican {
    echo "Testing OpenBao-Barbican integration"
    test_openbao_barbican_logged > /tmp/logs/ansible/test-openbao-barbican 2>&1
    local result=$?
    if [[ $result != 0 ]]; then
        echo "Testing OpenBao-Barbican integration failed. See /tmp/logs/ansible/test-openbao-barbican.log for details"
    else
        echo "Successfully tested OpenBao-Barbican integration. See /tmp/logs/ansible/test-openbao-barbican.log for details"
    fi
    return $result
}

test_openbao_barbican

if [[ $? -ne 0 ]]; then
    echo "[e] OpenBao-Barbican test failed. Full logs:"
    cat /tmp/logs/ansible/test-openbao-barbican.log
    exit 1
fi
