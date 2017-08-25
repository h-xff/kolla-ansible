.. _networking-guide:

==========================
Enabling Provider Networks
==========================
Provider networks allow to connect compute instances directly to physical
networks avoiding tunnels. This is necessary for example for some performance
critical applications. Only administrators of OpenStack can create such
networks. For provider networks compute hosts must have external bridge
created and configured by Ansible tasks like it is already done for tenant
DVR mode networking. Normal tenant non-DVR networking does not need external
bridge on compute hosts and therefore operators don't need additional
dedicated network interface.

To enable provider networks modify the configuration
file ``/etc/kolla/globals.yml``:

::

    enable_neutron_provider_networks: "yes"

===========================
Enabling Neutron Extensions
===========================

Overview
========
Kolla deploys Neutron by default as OpenStack networking component. This guide
describes configuring and running Neutron extensions like LBaaS,
Networking-SFC, QoS, etc.

Networking-SFC
==============

Preparation and deployment
--------------------------

Modify the configuration file ``/etc/kolla/globals.yml`` and change
the following:

::

    enable_neutron_sfc: "yes"

Networking-SFC is an additional Neutron plugin. For SFC to work, this plugin
has to be installed in ``neutron-server`` container as well. Modify the
configuration file ``/etc/kolla/kolla-build.conf`` and add the following
contents:

::

    [neutron-server-plugin-networking-sfc]
    type = git
    location = https://github.com/openstack/networking-sfc.git
    reference = mitaka

Verification
------------

Verify the build and deploy operation of Networking-SFC container. Successful
deployment will bring up an SFC container in the list of running containers.
Run the following command to login into the ``neutron-server`` container:

::

    docker exec -it neutron_server bash

Neutron should provide the following CLI extensions.

::

    #neutron help|grep port

    port-chain-create                 [port_chain] Create a Port Chain.
    port-chain-delete                 [port_chain] Delete a given Port Chain.
    port-chain-list                   [port_chain] List Port Chains that belong
                                      to a given tenant.
    port-chain-show                   [port_chain] Show information of a
                                      given Port Chain.
    port-chain-update                 [port_chain] Update Port Chain's
                                      information.
    port-pair-create                  [port_pair] Create a Port Pair.
    port-pair-delete                  [port_pair] Delete a given Port Pair.
    port-pair-group-create            [port_pair_group] Create a Port Pair
                                      Group.
    port-pair-group-delete            [port_pair_group] Delete a given
                                      Port Pair Group.
    port-pair-group-list              [port_pair_group] List Port Pair Groups
                                      that belongs to a given tenant.
    port-pair-group-show              [port_pair_group] Show information of a
                                      given Port Pair Group.
    port-pair-group-update            [port_pair_group] Update Port Pair
                                      Group's information.
    port-pair-list                    [port_pair] List Port Pairs that belongs
                                      to a given tenant.
    port-pair-show                    [port_pair] Show information of a given
                                      Port Pair.
    port-pair-update                  [port_pair] Update Port Pair's
                                      information.

For setting up a testbed environment and creating a port chain, please refer
to the following link:

    https://wiki.openstack.org/wiki/Neutron/ServiceInsertionAndChaining

For the source code, please refer to the following link:

    https://github.com/openstack/networking-sfc


Neutron VPNaaS (VPN-as-a-Service)
=================================

Preparation and deployment
--------------------------

Modify the configuration file ``/etc/kolla/globals.yml`` and change
the following:

::

    enable_neutron_vpnaas: "yes"

Verification
------------

VPNaaS is a complex subject, hence this document provides directions for a
simple smoke test to verify the service is up and running.

On the network node(s), the ``neutron_vpnaas_agent`` should be up (image naming
and versioning may differ depending on deploy configuration):

::

    docker ps --filter name=neutron_vpnaas_agent
    CONTAINER ID        IMAGE
    COMMAND             CREATED             STATUS              PORTS
    NAMES
    97d25657d55e
    operator:5000/kolla/oraclelinux-source-neutron-vpnaas-agent:4.0.0
    "kolla_start"       44 minutes ago      Up 44 minutes
    neutron_vpnaas_agent

Kolla-Ansible includes a small script that can be used in tandem with
``tools/init-runonce`` to verify the VPN using two routers and two Nova VMs:

::

    tools/init-runonce
    tools/init-vpn

Verify both VPN services are active:

::

    neutron vpn-service-list
    +--------------------------------------+----------+--------------------------------------+--------+
    | id                                   | name     | router_id                            | status |
    +--------------------------------------+----------+--------------------------------------+--------+
    | ad941ec4-5f3d-4a30-aae2-1ab3f4347eb1 | vpn_west | 051f7ce3-4301-43cc-bfbd-7ffd59af539e | ACTIVE |
    | edce15db-696f-46d8-9bad-03d087f1f682 | vpn_east | 058842e0-1d01-4230-af8d-0ba6d0da8b1f | ACTIVE |
    +--------------------------------------+----------+--------------------------------------+--------+

Two VMs can now be booted, one on vpn_east, the other on vpn_west, and
encrypted ping packets observed being sent from one to the other.

For more information on this and VPNaaS in Neutron refer to the VPNaaS area on
the OpenStack wiki:

    https://wiki.openstack.org/wiki/Neutron/VPNaaS/HowToInstall
    https://wiki.openstack.org/wiki/Neutron/VPNaaS

Networking-ODL
==============

Preparation and deployment
--------------------------

Modify the configuration file ``/etc/kolla/globals.yml`` and enable
the following:

::

    enable_opendaylight: "yes"

Networking-ODL is an additional Neutron plugin that allows the OpenDaylight
SDN Controller to utilize its networking virtualization features.
For OpenDaylight to work, the Networking-ODL plugin has to be installed in
the ``neutron-server`` container. In this case, one could use the
neutron-server-opendaylight container and the opendaylight container by
pulling from Kolla dockerhub or by building them locally.

OpenDaylight globals.yml configurable options with their defaults include:
::

    opendaylight_release: "0.6.1-Carbon"
    opendaylight_mechanism_driver: "opendaylight_v2"
    opendaylight_l3_service_plugin: "odl-router_v2"
    opendaylight_acl_impl: "learn"
    enable_opendaylight_qos: "no"
    enable_opendaylight_l3: "yes"
    enable_opendaylight_legacy_netvirt_conntrack: "no"
    opendaylight_port_binding_type: "pseudo-agentdb-binding"
    opendaylight_features: "odl-mdsal-apidocs,odl-netvirt-openstack"
    opendaylight_allowed_network_types: '"flat", "vlan", "vxlan"'

Clustered OpenDaylight Deploy
-----------------------------
High availability clustered OpenDaylight requires modifying the inventory file
and placing three or more hosts in the OpenDaylight or Networking groups.
Note: The OpenDaylight role will allow deploy of one or three plus hosts for
OpenDaylight/Networking role.

Verification
------------

Verify the build and deploy operation of Networking-ODL containers. Successful
deployment will bring up an Opendaylight container in the list of running
containers on network/opendaylight node.

For the source code, please refer to the following link:

    https://github.com/openstack/networking-odl

Neutron SRIOV
=============

Preparation and deployment
--------------------------

SRIOV requires specific NIC and BIOS configuration and is not supported on all
platforms.  Consult NIC and platform specific documentation for instructions
on enablement.

Modify the configuration file ``/etc/kolla/globals.yml``:

::

    enable_neutron_sriov: "yes"

Modify the ml2_conf.ini.j2 template.  Add 'sriovnicswitch' to the mechanism
drivers and add the provider networks for use by SRIOV.  Both flat and VLAN
are configured with the same physical network name in this example:

::

    [ml2]
    mechanism_drivers = openvswitch,l2population,sriovnicswitch

    [ml2_type_vlan]
    network_vlan_ranges = sriovtenant1:1000:1009

    [ml2_type_flat]
    flat_networks = sriovtenant1


Modify the nova.conf.j2 template.  The Nova Scheduler service on the control
node requires the PciPassthroughFilter to be added to the list of filters and
the Nova Compute service(s) on the compute node(s) need PCI device whitelisting:

::

    [DEFAULT]
    scheduler_default_filters = <existing filters>, PciPassthroughFilter
    scheduler_available_filters = nova.scheduler.filters.all_filters

::

    [pci]
    passthrough_whitelist = [{"devname": "ens785f0", "physical_network": "sriovtenant1"}]


Modify the sriov_agent.ini.j2 template, add physical network to interface mapping.
Specific VFs can also be excluded here.  Leave blank to enable all VFs for the interface:

::

    [sriov_nic]
    physical_device_mappings = sriovtenant1:ens785f0
    exclude_devices =

Security groups are not supported when using SRIOV, so the firewall driver must
be disabled.  This can be done by adding the following to either sriov_agent.ini.j2
or neutron.conf.j2:

::

    [securitygroup]
    firewall_driver = neutron.agent.firewall.NoopFirewallDriver

Run deployment.  If any part of the templates need to be changed, edit files on
relavent containers and restart the services.

To quickly verify SRIOV operation:

Create a new provider network - use provider type and name as specified during setup:

::

    openstack network create --project=admin --provider-network-type=vlan --provider-physical-network=sriovtenant1 --provider-segment=1000 sriovnet1

Create a subnet with a DHCP range for the provider network:

::

    openstack subnet create --network=sriovnet1 --subnet-range=11.0.0.0/24 --allocation-pool start=11.0.0.5,end=11.0.0.100 sriovnet1_sub1

Create a port on the provider network with vnic_type set to direct:

::

    openstack port create --network sriovnet1 --vnic-type=direct sriovnet1-port1

Start a new instance with the SRIOV port assigned:

::

    openstack server create --flavor flavor1 --image fc-26 --nic port-id=`openstack port list | grep sriovnet1-port1 | awk '{print $2}'` vm1

Verification
------------

Check that VFs were created on the compute node(s).  VFs will appear in the
output of both `lspci` and `ip link show`.  For example:

::

    lspci | grep net
    05:10.0 Ethernet controller: Intel Corporation 82599 Ethernet Controller Virtual Function (rev 01)

::

    ip -d link show ens785f0
    4: ens785f0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq master ovs-system state UP mode DEFAULT qlen 1000
    link/ether 90:e2:ba:ba:fb:20 brd ff:ff:ff:ff:ff:ff promiscuity 1
    openvswitch_slave addrgenmode eui64
    vf 0 MAC 52:54:00:36:57:e0, spoof checking on, link-state auto, trust off
    vf 1 MAC 52:54:00:00:62:db, spoof checking on, link-state auto, trust off
    vf 2 MAC fa:16:3e:92:cf:12, spoof checking on, link-state auto, trust off
    vf 3 MAC fa:16:3e:00:a3:01, vlan 1000, spoof checking on, link-state auto, trust off

Verify the SRIOV Agent container is running on the compute node(s):

::

    docker ps | grep sriov
    90ad18361218        10.10.10.10:4000/registry/centos-source-neutron-sriov-agent:17.04.0

Verify the SRIOV Agent service is present and UP:

::

    openstack network agent list
    +--------------------------------------+--------------------+-------------+-------------------+-------+-------+---------------------------+
    | ID                                   | Agent Type         | Host        | Availability Zone | Alive | State | Binary                    |
    +--------------------------------------+--------------------+-------------+-------------------+-------+-------+---------------------------+
    | 7c06bda9-7b87-487e-a645-cc6c289d9082 | NIC Switch agent   | av09-18-wcp | None              | :-)   | UP    | neutron-sriov-nic-agent   |
    +--------------------------------------+--------------------+-------------+-------------------+-------+-------+---------------------------+

Verify an instance can boot with the SRIOV port.  If successful, check dmesg
on the compute node to verify VF assignment:

::

    dmesg
    [ 2896.849970] ixgbe 0000:05:00.0: setting MAC fa:16:3e:00:a3:01 on VF 3
    [ 2896.850028] ixgbe 0000:05:00.0: Setting VLAN 1000, QOS 0x0 on VF 3
    [ 2897.403367] vfio-pci 0000:05:10.4: enabling device (0000 -> 0002)

For more information see OpenStack SRIOV documentation:
    https://docs.openstack.org/neutron/pike/admin/config-sriov.html

Nova SRIOV
==========

Preparation and deployment
--------------------------

Nova provides a separate mechanism to attach PCI devices to instances that
is independent from Neutron.  Using the PCI alias configuration option in
nova.conf, any PCI device (PF or VF) that supports passthrough can be attached
to an instance.  One major drawback to be aware of when using this method is
that the PCI alias option uses a device's product id and vendor id only,
so in environments that have NICs with multiple ports configured for SRIOV,
it is impossible to specify a specific NIC port to pull VFs from.

Modify the nova.conf.j2 template.  The Nova Scheduler service on the control
node requires the PciPassthroughFilter to be added to the list of filters and
the Nova Compute service(s) on the compute node(s) need PCI device whitelisting.
the Nova API service on the control node and the Nova Compute service on the
compute node also require the `alias` option under the [pci] section.  The
alias can be configured as 'type-VF' to pass VFs or 'type-PF' to pass the PF.
Type-VF is shown in this example:

::

    [DEFAULT]
    scheduler_default_filters = <existing filters>, PciPassthroughFilter
    scheduler_available_filters = nova.scheduler.filters.all_filters

::

    [pci]
    passthrough_whitelist = [{"vendor_id": "8086", "product_id": "10fb"}]
    alias = [{"vendor_id":"8086", "product_id":"10ed", "device_type":"type-VF", "name":"vf1"}]

Run deployment.  If any part of the template needs to be changed, edit files on
relavent containers and restart the services.

Create (or use an existing) flavor, and then configure it to request one PCI device
from the PCI alias:

::

    openstack flavor set sriov-flavor --property "pci_passthrough:alias"="vf1:1"

Start a new instance using the flavor:

::

    openstack server create --flavor sriov-flavor --image fc-26 vm2

Verification
------------

Verify VF devices were created and the instance starts successfully as in
the Neutron SRIOV case.

For more information see OpenStack SRIOV documentation:
    https://docs.openstack.org/nova/pike/admin/pci-passthrough.html
