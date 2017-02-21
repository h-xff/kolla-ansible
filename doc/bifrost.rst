=============
Bifrost Guide
=============

From the Bifrost developer documentation:

    Bifrost (pronounced bye-frost) is a set of Ansible playbooks that automates
    the task of deploying a base image onto a set of known hardware using
    Ironic.  It provides modular utility for one-off operating system
    deployment with as few operational requirements as reasonably possible.

Kolla uses Bifrost as a mechanism for bootstrapping an OpenStack control plane
on a set of baremetal servers.  Kolla provides a container image for Bifrost.
Kolla Ansible provides a playbook to configure and deploy the Bifrost
container, as well as building an image and provisioning it onto the baremetal
nodes.

Hosts in the System
===================

In a system deployed by Bifrost we define a number of classes of hosts.

Control host
    The control host is the host on which Kolla and Kolla Ansible will be
    installed, and is typically where the cloud will be managed from.
Deployment host
    The deployment host runs the Bifrost deploy container and is used to
    provision the cloud hosts.
Cloud hosts
    The cloud hosts run the OpenStack control plane, compute and storage
    services.

In many cases the control and deployment host will be the same, although this
is not mandatory.

Cloud Deployment Procedure
==========================

Cloud deployment using Kolla and Bifrost follows the following high level
steps:

#. Install and configure Kolla and Kolla Ansible on the control host.
#. Deploy Bifrost on the deployment host.
#. Use Bifrost to build a base OS image and provision cloud hosts with this
   image.
#. Deploy OpenStack services on the cloud hosts.

Preparation
===========

Prepare the Control Host
------------------------

Follow the :doc:`quickstart` guide instructions to install Kolla, Kolla Ansible
and their dependencies.

Prepare the Deployment Host
---------------------------

RabbitMQ requires that the system's hostname resolves to the IP address that it
has been configured to use, which with Bifrost will be ``127.0.0.1``.  Bifrost
will attempt to modify ``/etc/hosts`` on the deployment host to ensure that
this is the case.  Docker bind mounts ``/etc/hosts`` into the container from a
volume.  This prevents atomic renames which will prevent Ansible from fixing
the
``/etc/hosts`` file automatically.

To enable Bifrost to be bootstrapped correctly add an entry to ``/etc/hosts``
resolving the deployment host's hostname to ``127.0.0.1``, for example::

    ubuntu@bifrost:/repo/kolla$ cat /etc/hosts
    127.0.0.1 bifrost localhost

    # The following lines are desirable for IPv6 capable hosts
    ::1 ip6-localhost ip6-loopback
    fe00::0 ip6-localnet
    ff00::0 ip6-mcastprefix
    ff02::1 ip6-allnodes
    ff02::2 ip6-allrouters
    ff02::3 ip6-allhosts
    192.168.100.15 bifrost

Build a Bifrost Container Image
===============================

This section provides instructions on how to build a container image for
Bifrost using Kolla.

Enable Source Build Type
------------------------

Currently Kolla only supports the source install type for the Bifrost image.

Configuration File
~~~~~~~~~~~~~~~~~~

If required, generate a default configuration file for ``kolla-build``::

    tox -e genconfig

Modify ``kolla-build.conf``, setting ``install_type`` to ``source``::

    install_type = source

Command line
~~~~~~~~~~~~

Alternatively if you do not wish to use the ``kolla-build.conf``
you can enable a source build by appending ``-t source`` to
your ``kolla-build`` or ``tools/build.py`` command.

Build container
---------------

Development
~~~~~~~~~~~

::

    tools/build.py bifrost-deploy

Production
~~~~~~~~~~

::

    kolla-build bifrost-deploy

Configure and Deploy a Bifrost Container
========================================

This section provides instructions for how to configure and deploy a container
running Bifrost services.

Prepare Kolla Ansible Configuration
-----------------------------------

Follow the instructions in :doc:`quickstart` to prepare Kolla Ansible's global
configuration file ``globals.yml``.  For Bifrost, the
``bifrost_network_interface`` variable should be set to the name of the
interface that will be used to provision bare metal cloud hosts if this is
different than ``network_interface``.  For example to use ``eth1``::

.. code-block:: yaml

   bifrost_network_interface: eth1

Note that this interface should typically have L2 network connectivity with the
bare metal cloud hosts in order to provide DHCP leases with PXE boot options.

Prepare Bifrost Configuration
-----------------------------

Bifrost configuration files should be placed in the Kolla custom configuration
directory (by default this is ``/etc/kolla/config``) or in a ``bifrost``
subdirectory.

Create a Bifrost Inventory
~~~~~~~~~~~~~~~~~~~~~~~~~~

The file ``servers.yml`` defines the Bifrost hardware inventory that will be
used to populate Ironic.  See the Bifrost dynamic inventory examples for
further details.

For example, the following inventory defines a single node managed via the
Ironic ``agent_ipmitool`` driver.  The inventory contains credentials required
to access the node's BMC via IPMI, the MAC addresses of the node's NICs, an IP
address to configure the node's configdrive with, a set of scheduling
properties and a logical name.

.. code-block:: yaml

  ---
  cloud1:
      uuid: "31303735-3934-4247-3830-333132535336"
      driver_info:
        power:
          ipmi_username: "admin"
          ipmi_address: "192.168.1.30"
          ipmi_password: "root"
      nics:
        -
          mac: "1c:c1:de:1c:aa:53"
        -
          mac: "1c:c1:de:1c:aa:52"
      driver: "agent_ipmitool"
      ipv4_address: "192.168.1.10"
      properties:
        cpu_arch: "x86_64"
        ram: "24576"
        disk_size: "120"
        cpus: "16"
      name: "cloud1"

The required inventory will be specific to your hardware and environment.

Create Bifrost Configuration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The file ``bifrost.yml`` provides global configuration for the Bifrost
playbooks.  By default Kolla mostly uses Bifrost's default variale values.  For
details on Bifrost's variables see the Bifrost documentation.

For example:

.. code-block:: yaml

   mysql_service_name: mysql
   ansible_python_interpreter: /var/lib/kolla/venv/bin/python
   enabled_drivers: agent_ipmitool,agent_ipminative
   # uncomment below if needed
   # dhcp_pool_start: 192.168.2.200
   # dhcp_pool_end: 192.168.2.250
   # dhcp_lease_time: 12h
   # dhcp_static_mask: 255.255.255.0

Create Disk Image Builder Configuration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The file ``dib.yml`` provides configuration for Bifrost's image build
playbooks.  By default Kolla mostly uses Bifrost's default variable values when
building the baremetal OS and deployment images.  For details on Bifrost's
variables see the Bifrost documentation.

For example to use the ``ubuntu`` Disk Image Builder OS element:

.. code-block:: yaml

   dib_os_element: ubuntu

Deploy Bifrost
--------------

The Bifrost container can be deployed either using Kolla Ansible or manually.

Kolla Ansible
~~~~~~~~~~~~~

Development
___________

::

    tools/kolla-ansible deploy-bifrost

Production
__________

::

    kolla-ansible deploy-bifrost

Manual
~~~~~~

Start Bifrost Container
_______________________

::

    docker run -it --net=host -v /dev:/dev -d --privileged --name bifrost_deploy kolla/ubuntu-source-bifrost-deploy:3.0.1

Copy Configuration Files
________________________

.. code-block:: console

    docker exec -it bifrost_deploy mkdir /etc/bifrost
    docker cp /etc/kolla/config/bifrost/servers.yml bifrost_deploy:/etc/bifrost/servers.yml
    docker cp /etc/kolla/config/bifrost/bifrost.yml bifrost_deploy:/etc/bifrost/bifrost.yml
    docker cp /etc/kolla/config/bifrost/dib.yml bifrost_deploy:/etc/bifrost/dib.yml

Bootstrap Bifrost
_________________

::

    docker exec -it bifrost_deploy bash

Generate an SSH Key
___________________

::

    ssh-keygen

Bootstrap and Start Services
____________________________

.. code-block:: console

    cd /bifrost
    ./scripts/env-setup.sh
    . env-vars
    . /opt/stack/ansible/hacking/env-setup
    cat > /etc/rabbitmq/rabbitmq-env.conf << EOF
    HOME=/var/lib/rabbitmq
    EOF
    ansible-playbook -vvvv -i /bifrost/playbooks/inventory/target /bifrost/playbooks/install.yaml -e @/etc/bifrost/bifrost.yml -e @/etc/bifrost/dib.yml -e skip_package_install=true

Validate the Deployed Container
===============================

.. code-block:: console

    docker exec -it bifrost_deploy bash
    cd /bifrost
    . env-vars

Running "ironic node-list" should return with no nodes, for example

.. code-block:: console

    (bifrost-deploy)[root@bifrost bifrost]# ironic node-list
    +------+------+---------------+-------------+--------------------+-------------+
    | UUID | Name | Instance UUID | Power State | Provisioning State | Maintenance |
    +------+------+---------------+-------------+--------------------+-------------+
    +------+------+---------------+-------------+--------------------+-------------+

Enroll and Deploy Physical Nodes
================================

Once we have deployed a Bifrost container we can use it to provision the bare
metal cloud hosts specified in the inventory file.  Again, this can be done
either using Kolla Ansible or manually.

Kolla Ansible
-------------

Development
~~~~~~~~~~~

::

    tools/kolla-ansible deploy-servers

Production
~~~~~~~~~~

::

    kolla-ansible deploy-servers

Manual
------

.. code-block:: console

    docker exec -it bifrost_deploy bash
    cd /bifrost
    . env-vars
    . /opt/stack/ansible/hacking/env-setup
    export BIFROST_INVENTORY_SOURCE=/etc/bifrost/servers.yml
    ansible-playbook -vvvv -i /bifrost/playbooks/inventory/bifrost_inventory.py /bifrost/playbooks/enroll-dynamic.yaml -e "ansible_python_interpreter=/var/lib/kolla/venv/bin/python" -e @/etc/bifrost/bifrost.yml

    docker exec -it bifrost_deploy bash
    cd /bifrost
    . env-vars
    . /opt/stack/ansible/hacking/env-setup
    export BIFROST_INVENTORY_SOURCE=/etc/bifrost/servers.yml
    ansible-playbook -vvvv -i /bifrost/playbooks/inventory/bifrost_inventory.py /bifrost/playbooks/deploy-dynamic.yaml -e "ansible_python_interpreter=/var/lib/kolla/venv/bin/python" -e @/etc/bifrost/bifrost.yml

At this point Ironic should clean down your nodes and install the default
OS image.

Advanced Configuration
======================

Bring Your Own Image
--------------------

TODO

Bring Your Own SSH Key
----------------------

To use your own SSH key after you have generated the ``passwords.yml`` file
update the private and public keys under ``bifrost_ssh_key``.

Known issues
============

SSH daemon not running
----------------------

By default ``sshd`` is installed in the image but may not be enabled.  If you
encounter this issue you will have to access the server physically in recovery
mode to enable the ``sshd`` service. If your hardware supports it, this can be
done remotely with ``ipmitool`` and Serial Over LAN. For example

.. code-block:: console

    ipmitool -I lanplus -H 192.168.1.30 -U admin -P root sol activate

References
==========

Bifrost documentation: http://docs.openstack.org/developer/bifrost/

Bifrost troubleshooting guide: http://docs.openstack.org/developer/bifrost/troubleshooting.html

Bifrost code repository: https://github.com/openstack/bifrost

