.. _XenServer-guide:

==================
XenServer in Kolla
==================

Overview
========

Kolla can deploy the OpenStack services on XenServer hosts by choosing
``xenapi`` as the compute virt driver. The supported OpenStack Services
include services which are independent of hypervisor choice (e.g. Keystone,
Glance, Horizon services) and the following hypervisor dependent
services:

* ``nova-compute``

* ``neutron-openvswitch-agent-xenapi``

* ``ceilometer-compute``


In XenServer, there is a privileged domain which is known as dom0;
and it can run a number of un-privileged domains which are known as
domUs (or VMs).
Most OpenStack services can run either in a XenServer VM or on a
separate baremetal host, but some services (which make direct use
of the hypervisor) must run in a VM on the XenServer host.  These
services will interact with the XenServer host via XenAPI to
perform privileged operations.

Preparation for compute node on XenServer hosts
===============================================

We need some boostrap tasks particularly for XenAPI compute nodes. The
tasks are implemented in the package of ``python-os-xenapi`` and exposed
to kolla-ansible via a single command - ``xenapi_bootstrap``. This package
is contained in the ``RDO CloudSIG repository`` (refer to `RDO_repos`_)
and will be installed on compute nodes at nova deployment. So we need ensure
this repository is reachable from the compute nodes or cache the repository
locally.

Create a compute VM on each XenServer host which will be used to boot
instances on. The VM must meet the common requirements declared by
kolla-ansible for KVM/QEMU deployment.

Additionally you should install PV driver in the VM `XenServer-documents`_;
and create the HIMN(Host Internal Management Network) for each compute VM
by following these steps:

1. From XenCenter, from the menu choose "View ->  Hidden Objects";

2. You will see HIMN in the host's 'Networking' page;

3. Create an interface on HIMN for the compute VM.

The remaining instructions are just the same as the preparations for
KVM/QEMU deployment.

Deployment
----------

Enable the virt type ``XenAPI`` and configure connection options in
``/etc/kolla/globals.yml``:

.. code-block:: console

    nova_compute_virt_type: "xenapi"
    xenserver_himn_ip: "169.254.0.1"
    xenserver_username: "root"
    xenserver_connect_protocol: "https"

.. note::

    When using ``https`` as the connection protocol, please refer XenServer
    user document to setup the signed SSL certificates to allow the secure
    communications between dom0 and domU. Otherwise, please use ``http`` for
    self-signed certificates.

You also need set the password for xenserver_username in
``/etc/kolla/passwords.yml``:

.. code-block:: console

    xenserver_password: "root_password"

Then you can start kolla-ansible deployment just following the general
deployment instructions (`Quick-Start`_).

References
==========

For more information on XenAPI OpenStack, see:

.. _RDO_repos: https://www.rdoproject.org/what/repos/

.. _XenAPI-OpenStack: https://docs.openstack.org/nova/latest/admin/configuration/hypervisor-xen-api.html

.. _XenServer-documents: https://docs.citrix.com/en-us/xenserver/current-release.html

.. _Quick-Start: https://docs.openstack.org/kolla-ansible/latest/user/quickstart.html
