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

.. note::

   octavia uses two-way TLS Authentication, so we need create 4 certificates for
   octavia, by default, for security, we don't generate certificates automatically.
   if you want to generate certificates automatically, you can enable octavia_certs_generate
   in ``/etc/kolla/globals.yml``

Enable octavia_certs_generate(optional)

.. code-block:: yaml

   octavia_certs_generate: "yes"

Install octavia with kolla

.. code-block:: console

   kolla-ansible -i ~/<your_inventory_file> deploy --tags octavia

Waiting the installation is complete, you need register a amphora image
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

   openstack image create amphora-x64-haproxy.qcow2 --container-format bare --disk-format qcow2 --private --tag amphora --file amphora-x64-haproxy.qcow2

.. note::

   the tag should match the ``octavia_amp_image_tag`` in ``/etc/kolla/globals.yml``, by default,
   the tag is "amphora", octavia uses the tag to determine which image to use.

Customize resources
===================

Customize Amphora flavor
------------------------

The default amphora flavor is called amphora with 1 vcpus, 1G ram,
and 5G disk. you can Customize this flavor by change
``octavia_amphora_flavor`` in ``/etc/kolla/globals.yml``


.. code-block:: yaml

   octavia_amphora_flavor:
     flavorid:
     name: "amphora"
     vcpus: 1
     ram: 1024
     disk: 5

Customize Network and subnet
----------------------------

There are two types network in the deployment of octavia,
one is tenant and the other is called provider.

by default, we use tenant network type, we will create a neutron port
and a dummy network nic 'o-hm0', the neutron port bind to the o-hmo
network nic and the 'o-hm0' nic used as `octavia_network_interface`,
then we will get through the communication between amphora and
octavia-worker.

.. note::

   only the openvswtich of neutron plugin agent is supported currently.

provide network type indicates that we will create a provider network,
this network must is accessible from the octavia worker nodes.
Typically a VLAN provider network is used. in this case, you should change
``octavia_provider_network`` to match your external switch.

configure provider network

.. code-block:: yaml

   octavia_network_type: "provider"

   octavia_provider_network:
     name: lb-provider-net
     provider_network_type: vlan
     provider_physical_network: physnet1
     provider_segmentation_id: 1000
     external: yes
     shared: no
     subnet:
       name: lb-provider-subnet
       cidr: 192.168.124.0/24 (ensure the cidr match the external switch configuration)
       gateway_ip: 192.168.124.1
       allocation_pool_start: 192.168.124.100
       allocation_pool_end: 192.168.124.120

   octavia_network_interface: "eth0" (the nic which the network created above can access)

   enable_neutron_provider_networks: yes

Customize Certificates
----------------------

Follow the :octavia-doc:`octavia documentation
<admin/guides/certificates.html>` to generate certificates for Amphorae. These
should be copied to the Kolla Ansible configuration as follows:

.. code-block:: ini

   cp client_ca/certs/ca.cert.pem /etc/kolla/config/octavia/client_ca.cert.pem
   cp server_ca/certs/ca.cert.pem /etc/kolla/config/octavia/server_ca.cert.pem
   cp server_ca/private/ca.key.pem /etc/kolla/config/octavia/server_ca.key.pem
   cp client_ca/private/client.cert-and-key.pem /etc/kolla/config/octavia/client.cert-and-key.pem

Debug
=====

only octavia worker nodes can access amphora when
``octavia_network_type`` is tenant.

login into one of octavia-worker nodes, and ssh into amphora.

.. code-block:: console

   ssh -i /etc/kolla/octavia-worker/.ssh/octavia_ssh_key ubuntu@<amphora_ip>

.. note::

   amphora private key is located at ``/etc/kolla/octavia-worker/.ssh`` on all
   octavia-worker nodes.

Upgrade
=======

if you Upgrade from 'Ussuri', just disable ``octavia_auto_configure`` in
``/etc/kolla/globals.yml``, then configure octavia like before.
