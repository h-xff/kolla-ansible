#!/bin/bash

set -o xtrace
set -o errexit

export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

export KOLLA_BASE=$1
export KOLLA_TYPE=$2
export KEEPALIVED_VIRTUAL_ROUTER_ID=$(shuf -i 1-255 -n 1)

function copy_logs {
    docker exec tempest bash -c 'testr last --subunit > /tmp/results.subunit'
    docker exec tempest bash -c 'subunit2html /tmp/results.subunit /tmp/results.html'
    # docker cp does not work with soft link in dest path. So copy the file to stdout then
    # forward to a file
    docker cp tempest:/tmp/results.subunit - >  /tmp/logs/results.subunit
    docker cp tempest:/tmp/results.html - > /tmp/logs/results.html

    cp -rnL /var/lib/docker/volumes/kolla_logs/_data/* /tmp/logs/kolla/
    cp -rnL /etc/kolla/* /tmp/logs/kolla_configs/
    cp -rvnL /var/log/* /tmp/logs/system_logs/


    if [[ -x "$(command -v journalctl)" ]]; then
        journalctl --no-pager -u docker.service > /tmp/logs/system_logs/docker.log
    else
        cp /var/log/upstart/docker.log /tmp/logs/system_logs/docker.log
    fi

    # NOTE(SamYaple): Fix permissions for log extraction in gate
    chmod -R 777 /tmp/logs/kolla /tmp/logs/kolla_configs /tmp/logs/system_logs
    ara generate html /tmp/logs/playbook_reports/
}

function sanity_check {
    # Wait for service ready
    sleep 15
    . /etc/kolla/admin-openrc.sh
    # TODO(Jeffrey4l): Restart the memcached container to cleanup all cache.
    # Remove this after this bug is fixed
    # https://bugs.launchpad.net/oslo.cache/+bug/1590779
    docker restart memcached
    tools/init-runonce
}

function check_failure {
    # Command failures after this point can be expected
    set +o errexit

    docker images
    docker ps -a
    # All docker container's status are created, restarting, running, removing,
    # paused, exited and dead. Containers without running status are treated as
    # failure. removing is added in docker 1.13, just ignore it now.
    failed_containers=$(docker ps -a --format "{{.Names}}" \
        --filter status=created \
        --filter status=restarting \
        --filter status=paused \
        --filter status=exited \
        --filter status=dead)

    for failed in ${failed_containers}; do
        docker logs --tail all ${failed}
    done

    copy_logs

    if [[ -n "$failed_containers" ]]; then
        exit 1;
    fi
}

function write_configs {
    mkdir -p /etc/kolla/config

    PRIVATE_ADDRESS=$(cat /etc/nodepool/node_private)
    PRIVATE_INTERFACE=$(ip -4 --oneline address | awk -v pattern=${PRIVATE_ADDRESS} '$0 ~ pattern {print $2}')
    cat << EOF > /etc/kolla/globals.yml
---
kolla_base_distro: "${KOLLA_BASE}"
kolla_install_type: "${KOLLA_TYPE}"
kolla_internal_vip_address: "169.254.169.10"
keepalived_virtual_router_id: "${KEEPALIVED_VIRTUAL_ROUTER_ID}"
docker_restart_policy: "never"
# NOTE(Jeffrey4l): use different a docker namespace name in case it pull image from hub.docker.io when deplying
docker_namespace: "lokolla"
docker_registry: "${PRIVATE_ADDRESS}:4000"
network_interface: "${PRIVATE_INTERFACE}"
neutron_external_interface: "fake_interface"
enable_horizon: "yes"
enable_heat: "no"
openstack_logging_debug: "True"
openstack_service_workers: "1"

enable_tempest: "yes"
EOF

    mkdir /etc/kolla/config/nova
    cat << EOF > /etc/kolla/config/nova/nova-compute.conf
[libvirt]
virt_type=qemu
# NOTE(Jeffrey4l): fix the gate in iax-ord nodes for libvirt 2.0.
cpu_mode=none
EOF
}

trap check_failure EXIT

write_configs

# Create dummy interface for neutron
ip l a fake_interface type dummy

# Actually do the deployment
tools/kolla-ansible -vvv prechecks
# TODO(jeffrey4l): add pull action when we have a local registry
# service in CI
tools/kolla-ansible -vvv deploy
tools/kolla-ansible -vvv post-deploy

# set one ip from  public1 network to br-ex to enable use connect the vm
ifconfig br-ex 10.0.2.1/24 up

# Test OpenStack Environment
sanity_check

# add configuration for tempest
IMAGE_ID=$(openstack image show cirros -c id -f value)
FLAVOR_ID=1
PUBLIC_NETWORK_ID=$(openstack network show public1 -c id -f value)

cat >> /etc/kolla/globals.yml <<EOF
tempest_image_id: ${IMAGE_ID}
tempest_flavor_ref_id: ${FLAVOR_ID}
tempest_public_network_id: ${PUBLIC_NETWORK_ID}
tempest_floating_network_name: public1
EOF

# TODO(jeffrey4l): make some configure file change and
# trigger a real reconfigure
tools/kolla-ansible -vvv reconfigure

# run tempest
TEMPST_BLACKLIST_FILE=$(mktemp)
cat << EOF > "$TEMPST_BLACKLIST_FILE"
tempest.api.compute.servers.test_list_server_filters.ListServerFiltersTestJSON
tempest.api.compute.admin.test_auto_allocate_network.AutoAllocateNetworkTest
tempest.api.compute.servers.test_create_server.ServersTestManualDisk
tempest.api.network.test_extensions.ExtensionsTestJSON
tempest.api.network.test_metering_extensions
tempest.scenario.test_network_basic_ops.TestNetworkBasicOps
tempest.scenario.test_security_groups_basic_ops.TestSecurityGroupsBasicOps
EOF
docker cp "$TEMPST_BLACKLIST_FILE" tempest:/tempest/blacklist
docker exec tempest bash -c 'tempest run --subunit --parallel --smoke --blacklist-file /tempest/blacklist | subunit-trace --no-failure-debug -f'
