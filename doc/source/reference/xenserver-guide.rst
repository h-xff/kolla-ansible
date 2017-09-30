.. _XenServer-guide:

==================
XenServer in Kolla
==================

Overview
========
Kolla can deploy the OpenStack services on XenServer hosts. The supported
OpenStack Services include services which are independent on hypervisors
(e.g. Keyston, Glance, Horizon services) and the following hypervisor
dependent services:

* nova-compute
* neutron-openvswitch-agent-xenapi
* ceilometer-compute

In XenServer, there is a privileged domain which is known as dom0; and
it can run a number of un-privileged domains which is known as domU.
The OpenStack services run in domU. Some compute relative services
(e.g nova-compute, neutron-openvswitch-agent-xenapi, ceilometer-compute)
run in a domU but need to communicate with dom0 to perform some hypervisor
operations. 'xenapi' is the virt driver implemented in OpenStack to use
XenAPI communication with dom0. In order to make XenAPI working as expected,
there are some additional bootstrap tasks to do before the remaining
deployment starts. Also we need some XenAPI specific prechecks to ensure
environment is good to proceed the deployment. These tasks are defined in
the relative roles (nova, neutron) and will be applied on compute nodes when
nova_compute_virt_type is "xenapi".

Preparation for compute node on XenServer hosts
===============================================

Firstly create a compute VM on each XenServer host. The VM must meet the
common requirements declared by kolla-ansible for KVM/QEMU deployment.

Additionally you should install PV driver in the VM `XenServer-documents`_;
and create the HIMN network for each compute VM `XenCenter-HIMN-plugin`_.

Others are just the same as the preparations for KVM/QEMU deployment.

Deployment
----------

Enable the virt type XenAPI and configure connection options in
``/etc/kolla/globals.yml``:

.. code-block:: console

    nova_compute_virt_type: "xenapi"
    xenserver_himn_ip: "169.254.0.1"
    xenserver_username: "root"
    xenserver_connect_protocol: "https"

.. note::

    When using https as the connection protocol, please refer XenServer user document
    to setup the signed SSL certificate to allow the secure communications between
    dom0 and domU.

You also need set the password for xenserver_username in
``/etc/kolla/passwords.yml``:

.. code-block:: console

    xenserver_password: "root_password"

Then you could start kolla-ansible deployment just like KVM/QEMU deployment.

References
==========

For more information on XenAPI OpenStack, see:

.. _XenAPI-OpenStack: https://docs.openstack.org/nova/pike/admin/configuration/hypervisor-xen-api.html

.. _XenCenter-HIMN-plugin: https://github.com/citrix-openstack/xencenter-himn-plugin

.. _XenServer-documents: https://docs.citrix.com/en-us/xenserver/current-release.html
