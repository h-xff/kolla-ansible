.. _XenServer-guide:

==================
XenServer in Kolla
==================

Overview
========
Kolla can deploy the OpenStack services on XenServer hosts by choosing
`xenapi` as the compute virt driver. The supported OpenStack Services
include services which are independent on hypervisors (e.g. Keyston,
Glance, Horizon services) and the following hypervisor dependent
services:

* nova-compute
* neutron-openvswitch-agent-xenapi

In XenServer, there is a privileged domain which is known as dom0; and
it can run a number of un-privileged domains which are known as domUs.
The most OpenStack services can run either in XenServer's domUs or in
baremetal hosts; but some compute relative OpenStack services
(e.g nova-compute, neutron-openvswitch-agent-xenapi) must run in the
domU which boots on the XenServer host. These services will interact
with XenServers via XenAPI for hypervisor relative operations.

Preparation for compute node on XenServer hosts
===============================================
Firstly create a compute VM on each XenServer host. The VM must meet the
common requirements declared by kolla-ansible for KVM/QEMU deployment.

Additionally you should install PV driver in the VM `XenServer-documents`_;
and create the HIMN(Host Internal Management Network) network for each
compute VM `XenCenter-HIMN-plugin`_.

Others are just the same as the preparations for KVM/QEMU deployment.

Deployment
----------

Enable the virt type XenAPI and configure connection options in
``/etc/kolla/globals.yml``:

.. code-block:: console

    nova_compute_virt_type: "xenapi"
    local_himn_interface: "eth2"
    xenserver_himn_ip: "169.254.0.1"
    xenserver_username: "root"
    xenserver_connect_protocol: "https"

.. note::

    When using https as the connection protocol, please refer XenServer user document
    to setup the signed SSL certificate to allow the secure communications between
    dom0 and domU.
    The local_himn_interface is the compute node's local interface which is connected to
    the HIMN network. XenAPI will use this interface to commucate with XenServer.

You also need set the password for xenserver_username in
``/etc/kolla/passwords.yml``:

.. code-block:: console

    xenserver_password: "root_password"

Then you could start kolla-ansible deployment just like KVM/QEMU deployment.

References
==========

For more information on XenAPI OpenStack, see:

.. _XenAPI-OpenStack: https://docs.openstack.org/nova/latest/admin/configuration/hypervisor-xen-api.html

.. _XenCenter-HIMN-plugin: https://github.com/citrix-openstack/xencenter-himn-plugin

.. _XenServer-documents: https://docs.citrix.com/en-us/xenserver/current-release.html
