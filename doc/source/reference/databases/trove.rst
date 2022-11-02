========================
Trove - Database Service
========================

Overview
========

Trove provides DBaaS services for OpenStack:

-  REST API for database management
-  Multi-tenant
-  Intergrated with Swift for Backup/Restore features.
-  Intergrated with Cinder for Creating volume and snapshot.
-  Integrated with Keystone for authentication
-  Intergrated with rabbitmq for communicating between trove control plane and trove guest-agent.
-  Support mysql, postgresql and mariadb datastores.

Enabling Trove
==============

Enable the Trove service in ``globals.yml``:

.. code-block:: yaml

   enable_trove: "yes"

Networking
----------

Trove management network is used for communicating with rabbitmq, Openstack control plane and docker registry.
see the :trove-doc:`management network  <admin/run_trove_in_production.html#management-network>` for more details.

Typically, a VLAN or Flat is used for the Trove management network, in this case it's needed to enable Neutron provider
networks:

.. code-block:: yaml

   enable_neutron_provider_networks: yes

Registering OpenStack resources
-------------------------------

Kolla Ansible will register the following resources:

* Nova SSH keypair
* Neutron network and subnet
* Neutron security groups

The Network resource may be customised before deployment.

Customise network and subnet
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Configure Trove management network and subnet with ``trove_mgmt_network`` in
``globals.yml``.

See the ``os_network`` and ``os_subnet`` Ansible modules for details. Supported
parameters:

The network parameter has the following supported parameters:

- ``external`` (optional)
- ``mtu`` (optional)
- ``name``
- ``provider_network_type`` (optional)
- ``provider_physical_network`` (optional)
- ``provider_segmentation_id`` (optional)
- ``shared`` (optional)
- ``subnet``

The subnet parameter has the following supported parameters:

- ``allocation_pool_start`` (optional)
- ``allocation_pool_end`` (optional)
- ``cidr``
- ``enable_dhcp`` (optional)
- ``gateway_ip`` (optional)
- ``name``
- ``no_gateway_ip`` (optional)
- ``ip_version`` (optional)
- ``ipv6_address_mode`` (optional)
- ``ipv6_ra_mode`` (optional)

For example:

.. code-block:: yaml

    trove_mgmt_network:
      name: trove-managemnt-network
      shared: true
      external: true
      provider_network_type: flat
      provider_physical_network: physnet1
      subnet:
        name: mgmt-subnet
        cidr: "{{ trove_mgmt_network_cidr }}"
        gateway_ip: 10.1.2.1
        enable_dhcp: yes
    # Trove management network subnet CIDR.
    trove_mgmt_network_cidr: 10.1.2.0/24

External dependences
====================

Object Storage
--------------

By default, Trove uses Swift as storage backend for backing up and restoring. Typically, Ceph RGW is common used for
an implementation of object storage in production.

see :kolla-ansible-doc:`Ceph RGW <reference/storage/external-ceph-guide.html#RadosGW>` for more details.

If your deployment doesn't have an Object Storage service installed, then you have to use Cinder as storage backend. In
this case, Trove will create a volume snapshot for data volume instead of saving data to Object Storage.

Docker registry
---------------

It's recommended to setup a private docker registry that Trove guest agent can use to pull images.

See :trove-doc:`trove registry <admin/building_guest_images.html#use-your-own-docker-images>` for more details.

After the registry is installed, you need to mirror datastore images and build backup images to the registry.
`Skopeo <https://github.com/containers/skopeo>`_ is a tool that can complete this task well.

For examples:

.. code-block:: console

   skopeo copy --dest-tls-verify=false docker://mysql:8.0 docker://<your-registry-address>/<organization>/mysql:8.0
   skopeo copy --dest-tls-verify=false docker://quay.io/openstack.trove/db-backup-mysql:8.0 docker://<your-registry-address>/<organization>/db-backup-mysql:8.0

Customise Trove Configuration
=============================

In most scenarios, you need to customize the Trove configuration before deploying it with Kolla Ansible.

* Configuring common used options in ``/etc/kolla/config/trove.conf``:

.. code-block:: ini

    [DEFAULT]
    # if you are using an insecure registry
    docker_insecure_registries = <registry-address>:<registry-port>
    # if you are using cinder as storage backend(Default is Swift).
    storage_strategy=cinder

* Configuring common used options in ``/etc/kolla/config/trove/trove-guestagent.conf``:

    [DEFAULT]
    # if you are using cinder as storage backend.
    storage_strategy=cinder
    # configuring docker images
    [mysql]
    # backup image is only needed when the storage_strategy is swift.
    backup_docker_image =  <your-registry-address>/<organization>/db-backup-mysql
    docker_image =  <your-registry-address>/<organization>/mysql

    [mariadb]
    # backup image is only needed when the storage_strategy is swift.
    backup_docker_image =  <your-registry-address>/<organization>/db-backup-mariadb
    docker_image =  <your-registry-address>/<organization>/mariadb

    [postgresql]
    # backup image is only needed when the storage_strategy is swift.
    backup_docker_image =  <your-registry-address>/<organization>/db-backup-postgresql
    docker_image =  <your-registry-address>/<organization>/postgres

Deploying
=========

Deploy Trove with Kolla Ansible:

.. code-block:: console

   kolla-ansible deploy -i <inventory> --tags common,horizon,trove

Once the installation is completed, you need to :ref:`register an guest image
in glance <trove-guest-image>`.

.. _trove-guest-image:

Trove guest image
=================

In this step, it is recommended to create a fresh Ubuntu VM to build the guest image, because trovestack will install
system packages. For more details, see :trove-doc:`Trove guest image <admin/building_guest_images.html#building-guest-images>`.

Cloning the Trove repository:

.. code-block:: console

   sudo git clone https://opendev.org/openstack/trove -b <branch>

Building the image with trovestack script:

.. code-block:: console

    cd trove/integration/scripts
    ./trovestack build-image ubuntu jammy false ubuntu

Uploading the image to glance:

.. code-block:: console

    openstack image create trove-guest-ubuntu-jammy \
    --private \
    --disk-format qcow2 \
    --container-format bare \
    --tag trove \
    --file ~/images/trove-guest-ubuntu-jammy.qcow2

Verifying
=========

Source admin user openrc
-------------------------

.. code-block:: console

   source /etc/kolla/admin-openrc.sh

Create datastore version
------------------------

In this example, we will create a MySQL 8.0 datastore version.

.. code-block:: console

   openstack datastore version create 8.0 mysql mysql  "" --image-tags trove  --active  --version-number 8.0

Load datastore config parameters
--------------------------------

Trove uses the trove-manage script to load datastore config parameters. In Kolla deployment, this script is located in the trove-api container.

.. code-block:: console

   sudo docker exec -it -u root trove_api bash
   trove-manage db_load_datastore_config_parameters mysql 8.0 /var/lib/kolla/venv/lib/<python-version>/site-packages/trove/templates/mysql/validation-rules.json
   exit

.. note::

    The `validation-rules.json` can be updated corresponding with the datastore version.

Create database instance
------------------------

Choose a flavor
~~~~~~~~~~~~~~~

.. code-block:: console

    openstack database flavor list

Create database instance
~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: console

    openstack database instance create mysql --flavor <flavor-id>  --size 1 --nic net-id=<network-id>  --databases test --users userA:password --datastore mysql --datastore-version 8.0  --allowed-cidr 0.0.0.0/0

.. note::

    If the database instance is stuck in building status, please check whether the trove-manage-network is able to connect to rabbitmq.

Connect to the database
~~~~~~~~~~~~~~~~~~~~~~~

Pick a favorite tool to connect to the database with host: <the IP of the database instance>, username: userA, password: password.

Troubleshooting
===============

ssh into database instance
--------------------------

.. code-block:: console

    ssh -i /etc/kolla/trove-taskmanager/trove_ssh_key ubuntu@<management-ip-of-the-db-instance>

After logging into the instance, please check the guest agent log in ``/var/log/trove/guest-agent.log``.

Upgrade
=======

If you are upgrading from Epoxy release, which means that the network, Nova keypair, and Neutron security groups should be registered
manually before and you should already have the resource IDs, then just fill them in ``global.yaml`` with the correct configuration
as following:

.. code-block:: yaml

   trove_nova_keypair: <keypair-name>
   trove_management_security_groups: <security group id>
   trove_management_networks: <network-id>
