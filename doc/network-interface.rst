.. _network-interface:

======================================
Networking with one or more interfaces
======================================
Kolla recommends that you have at minimum two interface, however, you can use one interface
following this guide.  This process will include creating virtual interfaces to have this function
properly. A virtual interface divides a physical interface into virtual components, abstracting the
network layer. This allows the host OS to better coordinate the sharing a physical interface beyond
what the operating system and kernel may be able to do. Please note that there may be a minor
performance penalty in using virtual interfaces vs physical interfaces.  Similarly, there may be a
larger performance hit if you use ceph with only 1 interface.

In the following examples the 192.168.1.x will be used as an external network while the 192.168.0.x
will be used as an internal network.

Creating virtual interfaces in Ubuntu
======================================
To create a virtual interface in Ubuntu, the following template can be used in the
``/etc/network/interfaces`` file. This will substitute your main interface. This will create a
bridge, br0, and 2 virtual interfaces, veno1 & veno2.  The address line should be updated with your
IP, otherwise you will lose internet connectivity. In the final line, net, refers to the network
broadcast, and gw refers to the gateway ip address.  All of these IP's and netmask, should be
updated to your local environment.

::

    auto br0
    iface br0 inet static
       pre-up ip link add veno0 type veth peer name veno1
       pre-up ifconfig veno0 up
       pre-up ifconfig veno1 up
       bridge_ports eno1 veno0
       bridge_fd 0
       bridge_maxwait 0
       address 192.168.1.1
       netmask 255.255.255.0
       gateway 192.168.1.253
       up route add -net 192.168.1.0  netmask 255.255.255.0 gw 192.168.1.253  br0

Note: Please be sure to install bridge-utils to be able to enable the bridge properly.

Creating virtual interfaces in RedHat/CentOS
============================================
To create a virtual interface in RedHat it is more complicated. RedHat does not include a method of
bringing up/down virtual interfaces. As such, you will need to create the method. This includes
ifup-veth and ifdown-veth. Once created you will be capable of issuing normal ifup and ifdown
commands to these virtual devices.

First you must add the ability to bring up and down virtual interfaces.  You can follow this guide
shown here: https://github.com/LanetNetwork/initscripts-veth for the creation of ifup-veth and
ifdown-veth, be sure to place them in ``/etc/sysconfig/network-scripts/``.

Now we can create the bridge.  The bridge needs to be created first and will be referenced in the
veth0 and veth1 file. Use this template to create your
``/etc/sysconfig/network-scripts/ifcfg-br0``:

::

    DEVICE="br0"
    BOOTPROTO="static"
    ONBOOT="yes"
    TYPE="Bridge"
    NM_CONTROLLED="no"
    IPADDR="10.245.126.32"
    NETMASK="255.255.255.0"
    GATEWAY="10.245.126.253"

Please note that the IPADDR here should be your public IP address, previous used by the machine.
Without this IP, you will not be able to SSH into the machine. Similarly, be sure to update the
GATEWAY and NETMASK.


To create the virtual interfaces, use this template to create your
``/etc/sysconfig/network-scripts/ifcfg-veth0``:

::

    DEVICE="veth0"
    TYPE="veth"
    DEVICETYPE="Ethernet"
    BOOTPROTO="static"
    ONBOOT="yes"
    NM_CONTROLLED="no"
    VETH_PARENT="br0"
    VETH_MAC="fe:fe:fe:fe:fe:fa"

and your ``/etc/sysconfig/network-scripts/ifcfg-veth1``:

::

    DEVICE="veth1"
    TYPE="veth"
    DEVICETYPE="Ethernet"
    BOOTPROTO="static"
    ONBOOT="yes"
    NM_CONTROLLED="no"
    VETH_PARENT="br0"
    VETH_MAC="fe:fe:fe:fe:fe:fb"

================
Common use cases
================

1 Interface - Ubuntu:
=====================

``/etc/network/interfaces``

::

    auto lo
    iface lo inet loopback
      dns-search maas
      dns-nameservers 8.8.8.8

    #Br0 - External Interface
    #Veno0 - Internal Network
    #Veno1 - Neutron External Interface (Must be unconfigured)
    auto br0
    iface br0 inet static
       pre-up ip link add veno0 type veth peer name veno1
       pre-up ifconfig veno0 up
       pre-up ifconfig veno1 up
       bridge_ports eno1 veno0
       bridge_fd 0
       bridge_maxwait 0
       address 192.168.1.1
       netmask 255.255.255.0
       gateway 192.168.1.253
       dns-nameservers 8.8.8.8
       up route add -net 192.168.1.0  netmask 255.255.255.0 gw 192.168.1.253 br0


1 Interface - CentOS:
=====================
``/etc/sysconfig/network-scripts/ifcfg-br0``:

::

    DEVICE="br0"
    BOOTPROTO="static"
    ONBOOT="yes"
    TYPE="Bridge"
    NM_CONTROLLED="no"
    IPADDR="192.168.1.1"
    NETMASK="255.255.255.0"
    GATEWAY="192.168.1.253"

``/etc/sysconfig/network-scripts/ifcfg-veth0``:

::

    DEVICE="veth0"
    TYPE="veth"
    DEVICETYPE="Ethernet"
    BOOTPROTO="static"
    ONBOOT="yes"
    NM_CONTROLLED="no"
    VETH_PARENT="br0"
    VETH_MAC="fe:fe:fe:fe:fe:fa"

``/etc/sysconfig/network-scripts/ifcfg-veth1``:

::

    DEVICE="veth1"
    TYPE="veth"
    DEVICETYPE="Ethernet"
    BOOTPROTO="static"
    ONBOOT="yes"
    NM_CONTROLLED="no"
    VETH_PARENT="br0"
    VETH_MAC="fe:fe:fe:fe:fe:fb"


1 Interfaces - Global:
======================
Kolla's global file must be modified appropriately to use the respective new interfaces.  Here is an
example of the network options and how to configure them. The ``kolla_internal_vip_address`` and
``kolla_external_vip_address`` can any IP address that is not currently used.

``/etc/kolla/globals.yml``

::
    kolla_internal_vip_address: "192.168.0.252"
    kolla_internal_fqdn: "{{ kolla_internal_vip_address }}"
    kolla_external_vip_address: "192.168.1.2"

    network_interface: "veno0"
    kolla_external_vip_interface: "br0"
    #api_interface: "{{ network_interface }}"
    #storage_interface: "{{ network_interface }}"
    storage_interface: "{{ network_interface }}"
    #cluster_interface: "{{ network_interface }}"
    #tunnel_interface: "{{ network_interface }}"
    #dns_interface: "{{ network_interface }}"
    neutron_external_interface: "veno1"

    #neutron_plugin_agent: "openvswitch"


2 Interfaces - Ubuntu:
======================

``/etc/network/interfaces``

::

    auto lo
    iface lo inet loopback
      dns-search maas
      dns-nameservers 8.8.8.8

    #Internal Interface
    auto eno1
    iface eno1 inet static
       dns-nameservers 8.8.8.8
       address 192.168.0.1
       netmask 255.255.255.0

    #External Interface
    auto br0
    iface br0 inet static
       pre-up ip link add veno0 type veth peer name veno1
       pre-up ifconfig veno0 up
       pre-up ifconfig veno1 up
       bridge_ports eno2 veno0
       bridge_fd 0
       bridge_maxwait 0
       address 192.168.1.1
       netmask 255.255.255.0
       gateway 192.168.1.253
       up route add -net 192.168.1.0  netmask 255.255.255.0 gw 192.168.1.253 br0

2 Interfaces - CentOS:
======================
``/etc/sysconfig/network-scripts/ifcfg-br0``:

::

    DEVICE="br0"
    BOOTPROTO="static"
    ONBOOT="yes"
    TYPE="Bridge"
    NM_CONTROLLED="no"
    IPADDR="192.168.1.1"
    NETMASK="255.255.255.0"
    GATEWAY="192.168.1.253"

``/etc/sysconfig/network-scripts/ifcfg-veth0``:

::

    DEVICE="veth0"
    TYPE="veth"
    DEVICETYPE="Ethernet"
    BOOTPROTO="static"
    ONBOOT="yes"
    NM_CONTROLLED="no"
    VETH_PARENT="br0"
    VETH_MAC="fe:fe:fe:fe:fe:fa"

``/etc/sysconfig/network-scripts/ifcfg-veth1``:

::

    DEVICE="veth1"
    TYPE="veth"
    DEVICETYPE="Ethernet"
    BOOTPROTO="static"
    ONBOOT="yes"
    NM_CONTROLLED="no"
    VETH_PARENT="br0"
    VETH_MAC="fe:fe:fe:fe:fe:fb"

2 Interfaces - Global:
======================

Kolla's global file must be modified appropriately to use the respective new interfaces.  Here is an
example of the network options and how to configure them. The ``kolla_internal_vip_address`` and
``kolla_external_vip_address`` can any IP address that is not currently used.

``/etc/kolla/globals.yml``

::
    kolla_internal_vip_address: "192.168.0.252"
    kolla_internal_fqdn: "{{ kolla_internal_vip_address }}"
    kolla_external_vip_address: "192.168.1.2"

    network_interface: "eno1"
    kolla_external_vip_interface: "br0"
    #api_interface: "{{ network_interface }}"
    #storage_interface: "{{ network_interface }}"
    storage_interface: "{{ network_interface }}"
    #cluster_interface: "{{ network_interface }}"
    #tunnel_interface: "{{ network_interface }}"
    #dns_interface: "{{ network_interface }}"
    neutron_external_interface: "veno1"

    #neutron_plugin_agent: "openvswitch"
