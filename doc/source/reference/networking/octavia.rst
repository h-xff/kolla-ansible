=======
Octavia
=======

Octavia provides load balancing as a service. This guide covers configuration
of Octavia for the Amphora driver. See the :octavia-doc:`Octavia documentation
<>` for full details. The :octavia-doc:`installation guide
<install/install-ubuntu.html>` is a useful reference.

Configuration on Kolla deployment
=================================

installation
------------

Enable octavia service in ``/etc/kolla/globals.yml``

.. code-block:: yaml

   enable_octavia: "yes"

Generate octavia certificates

.. code-block:: console

   kolla-ansible octavia-certificates

Configure octavia management network

.. code-block:: yaml

   octavia_amp_network:
     name: lb-mgmt-net
     provider_network_type: vlan
     provider_segmentation_id: 1000
     provider_physical_network: physnet1
     external: true
     shared: false
     subnet:
       name: lb-mgmt-subnet
       cidr: "10.1.2.0/24"
       allocation_pool_start: "10.1.2.100"
       allocation_pool_end: "10.1.2.200"
       gateway_ip: "10.1.2.1"
       enable_dhcp: yes

   enable_neutron_provider_networks: yes

.. note::

   uncomment the octavia_amp_network dict in globals.yml. ensure the network and subnet information are match your external configuration

.. important::

   This must be a network that is accessible from the octavia-worker nodes and should accees the octavia-health-manager nodes though octavia_network_interface.
   Typically a VLAN provider network is used. In that case it will be necessary to enable Neutron provider networks.

Configure the octavia_network_interface in ``globals.yml``

.. code-block:: yaml

   octavia_network_interface: <network interface on octavia health-manager node>

.. note::

   Configure the name of the network interface on the octavia-health-manager nodes used to access the Octavia management network.
   If using a VLAN provider network, ensure that the traffic is also bridged to Open vSwitch on the controllers.


Install octavia with kolla

.. code-block:: console

   kolla-ansible -i ~/<your_inventory_file> deploy --tags common,horizon,octavia

Waiting the installation is completed, you need register a amphora image
in glance.

Amphora image
-------------

It is necessary to build an Amphora image. On CentOS / RHEL 8:

.. code-block:: console

   sudo dnf -y install epel-release
   sudo dnf install -y debootstrap qemu-img git e2fsprogs policycoreutils-python-utils

On Ubuntu:

.. code-block:: console

   sudo apt -y install debootstrap qemu-utils git kpartx

Acquire the Octavia source code:

.. code-block:: console

   git clone https://opendev.org/openstack/octavia -b <branch>

Install ``diskimage-builder``, ideally in a virtual environment:

.. code-block:: console

   python3 -m venv dib-venv
   source dib-venv/bin/activate
   pip install diskimage-builder

Create the Amphora image:

.. code-block:: console

   cd octavia/diskimage-create
   ./diskimage-create.sh

Source octavia user openrc

.. code-block:: console

   source /etc/kolla/octavia-openrc.sh

.. note::

   Ensure that you have executed ``kolla-ansible post-deploy``

Register the image in Glance:

.. code-block:: console

   openstack image create amphora-x64-haproxy.qcow2 --container-format bare --disk-format qcow2 --private --tag amphora --file amphora-x64-haproxy.qcow2 --property hw_architecture='x86_64' --property hw_rng_model=virtio

.. note::

   the tag should match the ``octavia_amp_image_tag`` in ``/etc/kolla/globals.yml``, by default,
   the tag is "amphora", octavia uses the tag to determine which image to use.

Customize resources
===================

The following options should be added to globals.yml.


Customize Amphora flavor
------------------------

The default amphora flavor is named amphora with 1 vcpus, 1G ram
and 5G disk. you can customize this flavor by change
``octavia_amphora_flavor``  in ``/etc/kolla/globals.yml``

.. code-block:: yaml

   octavia_amp_flavor:
     name: "amphora"
     is_public: no
     vcpus: 1
     ram: 1024
     disk: 5

Customize Certificates
----------------------

by default, kolla generates octavia certificates with default
certificates information. you can customize those information
by adding variables in ``glabal.yml``, for example:

.. code-block:: yaml

   octavia_certs_country: US
   octavia_certs_state: Oregon
   octavia_certs_organization: OpenStack
   octavia_certs_organizational_unit: Octavia

.. note::

   variables in ``glabal.yml`` will overwrite the default vaule.
   more predefined variables see: https://github.com/openstack/kolla-ansible/blob/master/ansible/roles/octavia-certificates/defaults/main.yml

Debug
=====

ssh to amphora
--------------

login into one of octavia-worker nodes, and ssh into amphora.

.. code-block:: console

   ssh -i /etc/kolla/octavia-worker/octavia_ssh_key ubuntu@<amphora_ip>

.. note::

   amphora private key is located at ``/etc/kolla/octavia-worker/octavia_ssh_key`` on all
   octavia-worker nodes.

Upgrade
=======

if you upgrade from 'Ussuri', you must disable ``octavia_auto_configure`` in
``globals.yml`` and keep your other octavia config like before.
