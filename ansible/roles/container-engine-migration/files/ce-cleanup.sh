#!/usr/bin/env bash

set -o xtrace
set -o errexit
set -o pipefail

# default to docker if not specified
engine="${1:-docker}"
shift 1

if ! [[ "$engine" =~ ^(docker|podman)$ ]]; then
    echo "Invalid container engine: ${engine}"
    exit 1
fi

echo "Using container engine: $engine"

containers_to_kill=$(sudo $engine ps --filter "label=kolla_version" --format "{{.Names}}" -a)
images_to_remove=$(sudo $engine images --filter "label=kolla_version" -q -a)

if [[ "${containers_to_kill}" =~ "openvswitch_vswitchd" ]]; then
echo "Removing ovs bridge..."
(sudo $engine start openvswitch_vswitchd) > /dev/null
(sudo $engine exec -u root neutron_openvswitch_agent neutron-ovs-cleanup \
    --config-file /etc/neutron/neutron.conf --config-file /etc/neutron/plugins/ml2/openvswitch_agent.ini \
    --ovs_all_ports) > /dev/null
(sudo $engine exec -it openvswitch_vswitchd bash -c 'for br in `ovs-vsctl list-br`;do ovs-vsctl --if-exists del-br $br;done') > /dev/null
fi

echo "Stopping containers..."
for container in ${containers_to_kill}; do
sudo systemctl disable kolla-${container}-container.service
sudo systemctl stop kolla-${container}-container.service
sudo systemctl is-failed kolla-${container}-container.service && \
sudo systemctl reset-failed kolla-${container}-container.service
done

echo "Removing containers..."
(sudo $engine rm -v -f ${containers_to_kill} 2>&1) > /dev/null

echo "Disconnecting containers from $engine host network"
for container in ${containers_to_kill}; do
(sudo $engine network disconnect -f host $container 2>&1) > /dev/null
done

echo "Removing unit files..."
sudo rm -f /etc/systemd/system/kolla-*-container.service
sudo systemctl daemon-reload

echo "Removing images..."
sudo $engine rmi -f ${images_to_remove}

echo "Performing final cleanup of any remaining unused data..."
sudo $engine system prune -a -f --volumes

echo "All cleaned up!"
