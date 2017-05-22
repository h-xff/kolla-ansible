.. _operating-kolla:

===============
Operating Kolla
===============

Upgrading
=========
Kolla's strategy for upgrades is to never make a mess and to follow consistent
patterns during deployment such that upgrades from one environment to the next
are simple to automate.

Kolla implements a one command operation for upgrading an existing deployment
consisting of a set of containers and configuration data to a new deployment.

Kolla uses the ``x.y.z`` semver nomenclature for naming versions. Kolla's
Liberty version is ``1.0.0`` and the Mitaka version is ``2.0.0``. The Kolla
community commits to release z-stream updates every 45 days that resolve
defects in the stable version in use and publish those images to the Docker Hub
registry. To prevent confusion, the Kolla community recommends using an alpha
identifier ``x.y.z.a`` where ``a`` represents any customization done on the
part of the operator. For example, if an operator intends to modify one of the
Docker files or the repos from the originals and build custom images for the
Liberty version, the operator should start with version 1.0.0.0 and increase
alpha for each release. Alpha tag usage is at discretion of the operator. The
alpha identifier could be a number as recommended or a string of the operator's
choosing.

If the alpha identifier is not used, Kolla will deploy or upgrade using the
version number information contained in the release. To customize the
version number uncomment openstack_version in globals.yml and specify
the version number desired.

For example, to deploy a custom built Liberty version built with the
``kolla-build --tag 1.0.0.0`` operation, change globals.yml::

    openstack_version: 1.0.0.0

Then run the command to deploy::

    kolla-ansible deploy

If using Liberty and a custom alpha number of 0, and upgrading to 1, change
globals.yml::

    openstack_version: 1.0.0.1

Then run the command to upgrade::

    kolla-ansible upgrade

.. note:: Varying degrees of success have been reported with upgrading
  the libvirt container with a running virtual machine in it. The libvirt
  upgrade still needs a bit more validation, but the Kolla community feels
  confident this mechanism can be used with the correct Docker graph driver.

.. note:: The Kolla community recommends the btrfs or aufs graph drivers for
  storing data as sometimes the LVM graph driver loses track of its reference
  counting and results in an unremovable container.

.. note:: Because of system technical limitations, upgrade of a libvirt
  container when using software emulation (``virt_type = qemu`` in nova.conf),
  does not work at all. This is acceptable because KVM is the recommended
  virtualization driver to use with Nova.


Kolla-Ansible Environment Shutdown and Restart
==============================================
Shutting down the kolla-ansible environment is not as easy as shutting down all nodes blindly.

This section will provide a method that will allow you to shutdown all your kolla-ansible nodes
and restart them to a fully functional environemnt.

First, get a list of all the controller nodes by looking in your multinode deployment file. For
example:

::

    [control]
    # These hostname must be resolvable from your deployment host
    kolla1.ducourrier.com
    kolla2.ducourrier.com

Now that we have a list of nodes we need to interact with we can pick one of the two options below
to stop mariadb:

Option 1
--------

Simple and quick but could possibly cause issues with the DB if the container takes longer
than the docker timeout to terminate. Run ``docker stop mariadb`` via SSH on each node like in the
following example:

::

    ssh root@kolla1.ducourrier.com docker stop mariadb

    ssh root@kolla2.ducourrier.com docker stop mariadb


Option 2
--------

More complex but should ensure enough time to shutdown the DB before stopping the
container. Find your mariadb password by looking in your ``/etc/kolla/passwords.yml`` file:

::

    grep ^database_password /etc/kolla/passwords.yml | cut -d' ' -f 2

    securepassword

Take note of the password as it will be required in a later step.

Get a list of all the controller nodes by looking in your multinode deployment file. For example:

::

    [control]
    # These hostname must be resolvable from your deployment host
    kolla1.ducourrier.com
    kolla2.ducourrier.com

SSH into each node one by one and run the following commands. Use the password you got earlier after
the ``-p``:

::

    ssh root@kolla1.ducourrier.com
    docker exec -it mariadb mysqladmin -u root -psecurepassword shutdown ; docker stop mariadb
    exit

    ssh root@kolla2.ducourrier.com
    docker exec -it mariadb mysqladmin -u root -psecurepassword shutdown ; docker stop mariadb
    exit


Running one of the options above will leave all other containers up and running so they will
shutdown and restart on their own when the node is brought down. Only the mariadb container that was
manually stopped in the steps above will remain turned off when the nodes come back up. We will take
care of bringing it up later on.

You can now shutdown all your kolla-ansible nodes by using your standard process (like shutting down
a VM in vCenter) and perform any maintenance needed in the environment.

After rebooting all your kolla-ansible nodes, login to the deployment node and run:

::

    kolla-ansible mariadb_recovery -i multinode

Everything should now be back to normal. If some of the containers are not started for some reason
you can re-run ``kolla-ansible deploy -i <inventory>`` to start up the rest of the containers.


Tips and Tricks
===============
Kolla ships with several utilities intended to facilitate ease of operation.

``tools/cleanup-containers`` is used to remove deployed containers from the
system. This can be useful when you want to do a new clean deployment. It will
preserve the registry and the locally built images in the registry, but will
remove all running Kolla containers from the local Docker daemon. It also
removes the named volumes.

``tools/cleanup-host`` is used to remove remnants of network changes
triggered on the Docker host when the neutron-agents containers are launched.
This can be useful when you want to do a new clean deployment, particularly one
changing the network topology.

``tools/cleanup-images`` is used to remove all Docker images built by Kolla
from the local Docker cache.

``kolla-ansible -i INVENTORY deploy`` is used to deploy and start all Kolla
containers..

``kolla-ansible -i INVENTORY destroy`` is used to clean up containers and
volumes in the cluster.

``kolla-ansible -i INVENTORY mariadb_recovery`` is used to recover a
completely stopped mariadb cluster.

``kolla-ansible -i INVENTORY prechecks`` is used to check if all requirements
are meet before deploy for each of the OpenStack services.

``kolla-ansible -i INVENTORY post-deploy`` is used to do post deploy on deploy
node to get the admin openrc file.

``kolla-ansible -i INVENTORY check`` is used to do post-deployment smoke
tests.

.. note::
  In order to do smoke tests, requires ``kolla_enable_sanity_checks=yes``.
