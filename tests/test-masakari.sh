#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function test_masakari_logged {

    # Source OpenStack credentials
    . /etc/kolla/admin-openrc.sh

    # Activate virtualenv to access Masakari client
    . ~/openstackclient-venv/bin/activate

    # NOTE:(gtrellu) Masakari client/API has a bug which generate a mismatch
    # between what the client send and what the API should received.
    CLIENT_OPTS="--os-ha-api-version 1.0"

    # Get all hypervisors names
    # NOTE(yoctozepto): it's done this way, similarly to how baremetal drivers
    # are handled in Ironic, because osc is bad at piping when the pipe closes -
    # it fails with "Broken pipe" error;
    # most other ways would either hide issues or break for no valid reason
    local hypervisors
    hypervisors=$(openstack hypervisor list -f value -c 'Hypervisor Hostname')

    # Choose first
    # TODO(yoctozepto): most likely should use them all or a subset, not one
    local HYPERVISOR
    HYPERVISOR=$(echo "$hypervisors" | head -n1)

    # Create Masakari segment
    if ! openstack $CLIENT_OPTS segment create test_segment auto COMPUTE; then
        echo "Unable to create Masakari segment"
        return 1
    fi

    # Add Nova compute to Masakari segment
    if ! openstack $CLIENT_OPTS segment host create $HYPERVISOR COMPUTE SSH test_segment; then
        echo "Unable to add Nova hypervisor to Masakari segment"
        return 1
    fi

    # Delete Masakari segment
    if ! openstack $CLIENT_OPTS segment delete test_segment; then
        echo "Unable to delete Masakari segment"
        return 1
    fi

    local cluster_failure
    cluster_failure=0

    # NOTE(yoctozepto): repeated -V in commands below is used to get 'debug'
    # output; the right amount differs between command sets; the next level is
    # 'trace' which is overly verbose; PCMK_debug=no is used to revert the env
    # var setting from the container which would cause these commands to log up
    # to 'trace' (likely a pacemaker bug)

    if ! sudo docker exec hacluster_pacemaker cibadmin -VVVVVV --query --local; then
        cluster_failure=1
    fi

    if ! sudo docker exec -e PCMK_debug=no hacluster_pacemaker crm_mon -VVVVV --one-shot; then
        cluster_failure=1
    fi

    if ! sudo docker exec -e PCMK_debug=no hacluster_pacemaker crm_verify -VVVVV --live-check; then
        cluster_failure=1
    fi

    # TODO(yoctozepto): check for quorum and expected full and remote nodes up

    if [[ $cluster_failure -eq 1 ]]; then
        echo "HAcluster failed"
        return 1
    else
        echo "HAcluster healthy"
    fi

    # Exit virtualenv
    deactivate
}

function test_masakari {
    echo "Testing Masakari"
    test_masakari_logged > /tmp/logs/ansible/test-masakari 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Masakari failed. See ansible/test-masakari for details"
    else
        echo "Successfully tested Masakari. See ansible/test-masakari for details"
    fi
    return $result
}

test_masakari
