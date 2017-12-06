.. quickstart:

===========
Quick Start
===========

This guide provides step by step instructions to deploy OpenStack using Kolla
and Kolla-Ansible on bare metal servers or virtual machines.

Host machine requirements
=========================

The host machine must satisfy the following minimum requirements:

- 2 network interfaces
- 8GB main memory
- 40GB disk space

.. note::

    Root access to the deployment host machine is required.

Install kolla-ansible
=====================

Make sure the ``pip`` package manager is installed and upgraded to the latest
before proceeding:

::

    #CentOS
    yum install epel-release
    yum install python-pip
    pip install -U pip

    #Ubuntu
    apt-get update
    apt-get install python-pip
    pip install -U pip

Install dependencies needed to build the code with ``pip`` package manager.

::

    #CentOS
    yum install python-devel libffi-devel gcc openssl-devel libselinux-python

    #Ubuntu
    apt-get install python-dev libffi-dev gcc libssl-dev python-selinux

Kolla deploys OpenStack using `Ansible <http://www.ansible.com>`__. Install
Ansible from distribution packaging if the distro packaging has recommended
version available.

Some implemented distro versions of Ansible are too old to use distro
packaging. Currently, CentOS and RHEL package Ansible >2.0 which is suitable
for use with Kolla. Note that you will need to enable access to the EPEL
repository to install via yum -- to do so, take a look at Fedora's EPEL `docs
<https://fedoraproject.org/wiki/EPEL>`__ and `FAQ
<https://fedoraproject.org/wiki/EPEL/FAQ>`__.

On CentOS or RHEL systems, this can be done using:

::

    yum install ansible

Many DEB based systems do not meet Kolla's Ansible version requirements. It is
recommended to use pip to install Ansible >2.0. Finally Ansible >2.0 may be
installed using:

::

    pip install -U ansible

.. note:: It is recommended to use virtualenv to install non-system packages.

If DEB based systems include a version of Ansible that meets Kolla's version
requirements it can be installed by:

It's beneficial to add few configuration options to ansible

::

    [defaults]
    host_key_checking=False
    pipelining=True
    forks=100


Install Kolla for deployment or evaluation
==========================================

Install kolla-ansible and its dependencies using pip.

::

    pip install kolla-ansible

Copy the configuration files globals.yml and passwords.yml to /etc directory.

::

    #CentOS
    cp -r /usr/share/kolla-ansible/etc_examples/kolla /etc/kolla/

    #Ubuntu
    cp -r /usr/local/share/kolla-ansible/etc_examples/kolla /etc/kolla/

The inventory files (all-in-one and multinode) are located in
/usr/local/share/kolla-ansible/ansible/inventory. Copy the configuration files
to the current directory.

::

   #CentOS
   cp /usr/share/kolla-ansible/ansible/inventory/* .

   #Ubuntu
   cp /usr/local/share/kolla-ansible/ansible/inventory/* .

Install Kolla for development
=============================

Clone the Kolla and Kolla-Ansible repositories from git.

::

    git clone https://github.com/openstack/kolla
    git clone https://github.com/openstack/kolla-ansible

Kolla-ansible holds configuration files (globals.yml and passwords.yml) in
etc/kolla.  Copy the configuration files to /etc directory.

::

    cp -r kolla-ansible/etc/kolla /etc/kolla/

Kolla-ansible holds the inventory files (all-in-one and multinode) in
ansible/inventory. Copy the configuration files to the current directory.

::

    cp kolla-ansible/ansible/inventory/* .


Prepare initial configuration
=============================

Inventory
---------

Next step is to prepare our inventory file. Inventory is ansible file where we
specify node roles and access credentials.

Edit first section ofthis file with connection details of your environment.

Example inventory:

::

    [control]
    10.0.0.[10:12] ansible_user=ubuntu ansible_password=foobar ansible_become=true # Ansible supports syntax like [10:12] - that means 10, 11 and 12. Become clausule means "use sudo"

    [network:children]
    control   # when you specify group_name:children, it will use contents of group specified

    [compute]
    10.0.0.[13:14] ansible_user=ubuntu ansible_password=foobar ansible_become=true

    [monitoring]
    10.0.0.10  # this group is for monitoring node. We will not deploy monitoring today as it's not production ready. We need to fill it nonetheless. Use one controller

    [storage:children]
    compute

    [deployment]
    localhost       ansible_connection=local become=true # use localhost and sudo

To read more about inventory files, check `Ansible documentation <http://docs.ansible.com/ansible/latest/intro_inventory.html>`_.

To confirm that our inventory is correct run

::

    ansible -i ./multinode -m raw -a "ls" all

Kolla passwords
---------------

Passwords used in our deployment are stored in

::

    /etc/kolla/passwords.yml

You either need to fill blank passwords yourself or you can use tool to
generate secure randomized passwords.

::

    kolla-genpwd

Kolla globals.yml
-----------------

globals.yml is main configuration file for Kolla-Ansible. There are few options
that are required to deploy Kolla

*Image options*

We need to specify images we will use for our deployment. In this guide we
will use DockerHub provided pre-built images. To learn more about building
mechanism, please refer `image building documentation <https://docs.openstack.org/kolla/latest/admin/image-building.html>`_.

First, we need to specify distribution of images. Choices are:

- Centos
- Ubuntu
- Oraclelinux
- Debian
- RHEL

CentOS 7 and Ubuntu 16.04 are currently used are are most popular.

::

    kolla_base_distro: "centos"

Next we need to specify which "type" of installation we want to use.
Choices are binary - using repositories like apt or yum or source - using raw
source packages.

.. note::

    This only affects OpenStack services. Infrastructure services like ceph are
    always "binary".

.. note::

    Source builds are proven to be slightly more reliable than binary.

::

    kolla_install_type: "source"

To use DockerHub images, default image tag has to be overriden. Images are
tagged with release names. For example to use stable Pike images set

::

    openstack_release: "pike"

It's highly recommended to use same version of images as kolla-ansible. That
means if pip was used to install kolla-ansible, that means it's latest stable
version so openstack release should be set to pike. If git was used with master
branch, DockerHub also provides daily builds of master branch (which is now
queens):

::

    openstack_release: "queens"


*Networking*

Kolla-Ansible requires few networking options to be set.

We need to set network interfaces used by OpenStack.

First interface to set is "network_interface". This is default interface for
multiple management-type networks.

::

    network_interface: "eth1"

Second we need to set interface for flat network (public network) that will be
used by neutron.

::

    neutron_external_interface: "eth2"

To learn more about network configuration, refer `Network overview <https://github.com/openstack/kolla-ansible/blob/master/doc/source/admin/production-architecture-guide.rst#network-configuration>`_.

Next we need to provide floating IP for management traffic. This IP will be
managed by keepalived to provide high availability, and should be set to be
*not used* address in network that is connected to our network_interface.

::

    kolla_internal_vip_address: "10.1.0.250"

*Enable additional services*

By default Kolla-Ansible provides bare compute kit, however it does provide
support for vast selection of additional serivces. To enable them, set
enable_* to "yes". Please refer service guide first.


Deployment
==========

After configuration is set, we can proceed to deployment phase. First we need
to setup basic host-level dependencies, like docker.

Kolla-Ansible provides playbook that will install all required services in
correct versions.

::

    kolla-ansible -i ./multinode bootstrap-servers

After that is done, we run our preflight checks

::

    kolla-ansible -i ./multinode prechecks

And finally proceed to actual OpenStack deployment

::

    kolla-ansible -i ./multinode deploy

When this playbook finishes, OpenStack should be up, running and functional!

Using OpenStack
===============

OpenStack requires openrc file where credentials for admin user etc are set.
To generate this file run

::

    kolla-ansible post-deploy
    source /etc/kolla/admin-openrc.sh

Install basic openstack cli clients:

::
    pip install python-openstackclient python-glanceclient python-neutronclient

Depending how you installed Kolla-Ansible, there is script that will create
example networks, images etc.

::

    . /usr/share/kolla-ansible/init-runonce  # for pip install and CentOS host
    . /usr/local/share/kolla-ansible  # for pip install and Ubuntu host
    . kolla-ansible/tools/init-runonce  # for git pulled source

