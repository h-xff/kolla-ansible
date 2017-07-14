======================================
Networking with one or more interfaces
======================================
Kolla requires that you have at minimum one interface.  However, you will need to create virtual
interfaces to have this function properly.

Creating virtual interfaces in Ubuntu
======================================
To create a virtual interface in Ubuntu, the following template can be used.

::

    auto br0
    iface br0 inet static
       pre-up ip link add veno0 type veth peer name veno1
       pre-up ifconfig veno0 up
       pre-up ifconfig veno1 up
       bridge_ports eno1 veno0
       bridge_fd 0
       bridge_maxwait 0
       address 1.0.0.2
       netmask 255.255.255.0
       gateway 1.0.0.253
       up route add -net 1.0.0.0  netmask 255.255.255.0 gw 1.0.0.253  br0

Creating virtual interfaces in RedHat/CentOS
============================================
To create a virtual interface in RedHat it is more complicated. First you must add the ability to
bring up and down virtual interfaces. Insert this file here:
``/etc/sysconfig/network-scripts/ifup-veth``

::

    #!/bin/bash
    #
    # Derived from initscripts-macvlan
    # Copyright (C) 2014 Lars Kellogg-Stedman
    #
    # Adopted for veth by Oleksandr Natalenko <o.natalenko@lanet.ua>
    # Copyright (C) 2015 Lanet Network
    #
    # Based on Network Interface Configuration System
    # Copyright (c) 1996-2009 Red Hat, Inc. all rights reserved.
    #
    # This program is free software: you can redistribute it and/or modify
    # it under the terms of the GNU General Public License as published by
    # the Free Software Foundation, either version 3 of the License, or
    # (at your option) any later version.
    #
    # This program is distributed in the hope that it will be useful,
    # but WITHOUT ANY WARRANTY; without even the implied warranty of
    # MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    # GNU General Public License for more details.
    #
    # You should have received a copy of the GNU General Public License
    # along with this program.  If not, see <http://www.gnu.org/licenses/>.

    . /etc/init.d/functions

    cd /etc/sysconfig/network-scripts
    . ./network-functions

    [ -f ../network ] && . ../network

    CONFIG=${1}

    need_config ${CONFIG}

    source_config

    OTHERSCRIPT="/etc/sysconfig/network-scripts/ifup-${REAL_DEVICETYPE}"

    if [ ! -x ${OTHERSCRIPT} ]; then
        OTHERSCRIPT="/etc/sysconfig/network-scripts/ifup-eth"
    fi

    ip link add \
        name ${DEVICE} \
        type veth \
        peer name ${DEVICE}-bp

    ip link set \
        dev ${DEVICE} \
        address ${VETH_MAC}

    if [ -n "${VETH_PARENT}" ] && [ -x /usr/sbin/brctl ]; then
        if [ ! -d /sys/class/net/${VETH_PARENT}/bridge ]; then
            brctl addbr -- \
                ${VETH_PARENT} 2>/dev/null
            ip link set \
                dev ${VETH_PARENT} up
        fi
        ip addr flush dev ${DEVICE}-bp 2>/dev/null
        ip link set \
            dev ${DEVICE}-bp up
        ethtool_set
        [ -n "${LINKDELAY}" ] && /bin/sleep ${LINKDELAY}
        brctl addif -- \
            ${VETH_PARENT} ${DEVICE}-bp
        for arg in $BRIDGING_OPTS ; do
            key=${arg%%=*};
            value=${arg##*=};
            echo $value > /sys/class/net/${DEVICE}-bp/brport/$key
        done
        [ -r /var/run/radvd/radvd.pid ] && kill -HUP $(cat /var/run/radvd/radvd.pid)
    fi

    ${OTHERSCRIPT} ${CONFIG}

Next to bring down the interfaces, place this file here:
``/etc/sysconfig/network-scripts/ifdown-veth``:

::

    #!/bin/bash
    #
    # Derived from initscripts-macvlan
    # Copyright (C) 2014 Lars Kellogg-Stedman
    #
    # Adopted for veth by Oleksandr Natalenko <o.natalenko@lanet.ua>
    # Copyright (C) 2015 Lanet Network
    #
    # Based on Network Interface Configuration System
    # Copyright (c) 1996-2009 Red Hat, Inc. all rights reserved.
    #
    # This program is free software: you can redistribute it and/or modify
    # it under the terms of the GNU General Public License as published by
    # the Free Software Foundation, either version 3 of the License, or
    # (at your option) any later version.
    #
    # This program is distributed in the hope that it will be useful,
    # but WITHOUT ANY WARRANTY; without even the implied warranty of
    # MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    # GNU General Public License for more details.
    #
    # You should have received a copy of the GNU General Public License
    # along with this program.  If not, see <http://www.gnu.org/licenses/>.

    . /etc/init.d/functions

    cd /etc/sysconfig/network-scripts
    . ./network-functions

    [ -f ../network ] && . ../network

    CONFIG=${1}

    need_config ${CONFIG}

    source_config

    OTHERSCRIPT="/etc/sysconfig/network-scripts/ifdown-${REAL_DEVICETYPE}"

    if [ ! -x ${OTHERSCRIPT} ]; then
        OTHERSCRIPT="/etc/sysconfig/network-scripts/ifdown-eth"
    fi

    ${OTHERSCRIPT} ${CONFIG}

    if [ -n "${VETH_PARENT}" ] && [ -x /usr/sbin/brctl ]; then
        ip link set \
            dev ${DEVICE}-bp down
        brctl delif -- \
            ${VETH_PARENT} ${DEVICE}-bp
        [ -r /var/run/radvd/radvd.pid ] && kill -HUP $(cat /var/run/radvd/radvd.pid)
        if [ -d /sys/class/net/${VETH_PARENT}/brif ] && [ $(ls -1 /sys/class/net/${VETH_PARENT}/brif | wc -l) -eq 0 ]; then
            ip link set \
                dev ${VETH_PARENT} down
            brctl delbr -- ${VETH_PARENT}
        fi
    fi

    ip link del ${DEVICE}

Now we can create the bridge.  Use this template to create your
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
       address 192.168.0.10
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
       address 192.168.1.10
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
``/etc/kolla/globals.yml``

::
    kolla_internal_vip_address: "192.168.0.252"
    kolla_internal_fqdn: "{{ kolla_internal_vip_address }}"
    kolla_external_vip_address: "192.168.1.4"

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