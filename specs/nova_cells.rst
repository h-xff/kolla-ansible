..
 This work is licensed under a Creative Commons Attribution 3.0 Unported
 License.

 http://creativecommons.org/licenses/by/3.0/legalcode

..
 This template should be in ReStructured text. The filename in the git
 repository should match the launchpad URL, for example a URL of
 https://blueprints.launchpad.net/kolla/+spec/awesome-thing should be named
 awesome-thing.rst . Please do not delete any of the sections in this
 template. If you have nothing to say for a whole section, just write: None
 For help with syntax, see http://www.sphinx-doc.org/en/stable/rest.html
 To test out your formatting, see http://www.tele3.cz/jbar/rest/rest.html

=========================
Support for Nova cells v2
=========================

* https://blueprints.launchpad.net/kolla-ansible/+spec/support-nova-cells
* https://blueprints.launchpad.net/kolla-ansible/+spec/cellsv2-rabbitmq-support

Nova cells facilitates scaling an OpenStack deployment beyond the point where
a central database or message queue may become a bottleneck. By splitting the
deployment into 'cells', each with it's own message queue and database, these
bottlenecks can be removed. Although this spec is centered around Nova Cells,
it also touches on support for scaling a Kolla Ansible deployment in general.

Problem description
===================

Kolla-Ansible does not provide support for Nova cells which limits the size
of the OpenStack deployments that it can manage.

Use cases
---------

1. As an operator, I want to manage a 10,000 node OpenStack deployment with
   Kolla-Ansible.
2. As an operator, I do not want my entire control plane to go offline if
   a central message queue or database cluster fails. By splitting the
   deployment into 'cells', each with their own message queue and database,
   I can isolate failures.
3. As an operator of a small OpenStack deployment managed by Kolla-Ansible,
   I want a clear path for scaling my deployment if I need to in the future.
4. As an operator of a large OpenStack deployment I want to be able to apply
   changes on a cell-by-cell basis so that I can reduce the risk of bringing
   down all cells if something goes wrong.
5. As an operator I don't want to have to manage a large number of Galera
   clusters or HAProxy + Keepalived pairs. I want to be able to deploy cells
   with a non-clustered database managed by Kolla Ansible.
6. As an operator I want to be able to scale the OpenStack API layer
   independently of the cells/compute layer so that I can react to increased
   API load.
7. As an operator I want to be able to scale the compute layer
   independently of the API layer to respond to increased compute demand.
8. As an operator I would like to keep cells lightweight. For example, I may
   use them as 'containers' for different types of hardware and in some cases
   there may be a number of small cells.
9. As an operator I have a number of small cells. I don't want to merge them
   into a larger cell because they contain different types of hardware. To
   reduce overhead I would like to use a single cell controller to manage
   groups of them.
10. As an operator, I want my compute layer to be decoupled from the API
    layer.  A rogue cell which brings down it's cell controller database
    should not affect API availability.
11. As an operator, I want to be able to scale individual cell controllers
    independently from my API or compute layer.
12. As an operator I don't want data intensive services such as Glance or
    Ceph sharing the same load balancer as the API services because they
    could easily saturate it and take out the APIs.
13. As an operator I want monitoring services to be isolated from other
    services, so that I can scale the monitoring deployment independently
    of the other services. I do not want a burst of logs or metrics to
    place heavy load on non-monitoring services.
14. As an operator I want to be able to flexibly use a dedicated database
    and/or message queue for services such as Neutron which may come under
    heavy load as the deployment scales up.

Proposed change
===============

Add support for scaling out a Kolla managed OpenStack deployment using Nova
cells v2. The following high level functionality should be supported:

* Nova

  * Support deploying a cluster of Nova services for each cell. Initially
    this will include ``nova-conductor`` and ``nova-compute``. It should
    be possible to place ``nova-conductor`` and the cell database on a
    separate node to the ``nova-compute`` service to provide isolation
    from the database for security [4].

  * The existing Nova API, conductor, scheduler, VNC/serial proxies and the
    placement API can remain on the control plane. The conductor will be
    promoted to a superconductor.

* Messaging

  * Support flexibly deploying RabbitMQ clusters

    * A cluster may be deployed per cell.
    * An additional cluster may be dedicated solely to Neutron, or another
      service which places high load on it.
    * A cluster may serve multiple cells using RabbitMQ vHosts.
    * Container names should be namespaced to avoid naming conflicts
      if one or more messaging services are deployed on the same node.

* Database

  * Support flexibly deploying databases

    * Any number of databases may be deployed, and services should be
      configurable to use any one of them. For example there may be
      a single database per cell which all services use, multiple
      databases per cell, one of which is dedicated to Neutron, or a
      single database used by all services across multiple cells.

    * It should be possible to avoid co-locating databases with Nova compute
      services for security reasons.

  * Support optionally using externally managed databases.

  * Support using mixtures of externally and internally
    (deployed by Kolla Ansible) managed databases.

  * Do not support deploying clustered databases for cells to reduce
    complexity. This can be considered in later work.

  * Support setting of the slave connection string to support master
    /slave pairs in the future. Note that this is a lighter weight
    alternative to a Galera cluster which allows for load to be
    distributed across the master and the slave for services such as
    Nova which support it.

  * Container names should be namespaced to avoid naming conflicts
    if one or more databases are deployed on the same node.

* Automatic deployment and registration of cells with the Nova API
* Unique credentials per cell for database and message queues

Configuration
-------------

Cell configuration will be defined in an inventory folder. To decouple
the cell controllers from the cells, the cell controller will be
defined separately. This will allow cells and their controllers to
be managed in isolation, as well as an arbitrary mapping of cells
to controllers. For example, the structure of the folder may look like
this:

.. code-block:: bash

    $ tree inventory
    inventory
    ├── cell1
    ├── cell2
    ├── cell3
    ├── shared_service_group
    ├── group_vars
    │   ├── cell1
    │   ├── cell2
    │   ├── cell3
    │   └── shared_service_group
    └── host_vars

The cell infrastructure will be described by inventory files defined in
``inventory/``. In the following example, cell 1 is a monolithic cell meaning
that it defines it's own database, message queue and controller. When
configuring the cell, tags can be used to perform operations on different
components.

.. code-block:: none

  $ cat inventory/cell1

  # This parent cell is defined so that all settings for the cell can be
  # defined in a single group_vars file.
  [cell-1:children]
  cell-1-controller
  cell-1-compute

  ###### Cell controller ######

  [cell-1-controller]
  controller1

  [cells-mariadb:children]
  cell-1-controller

  [cells-rabbitmq:children]
  cell-1-controller

  [cells-nova-conductor:children]
  cell-1-controller

  ###### Cell compute ######

  [cell-1-compute]
  compute1
  compute2
  compute3

  [cells-nova-compute:children]
  cell-1-compute

  [cells-neutron-agents:children]
  cell-1-compute

On the other hand, cells 2 and 3 share a common cell controller which is
defined in a separate inventory file. An example definition of cell 2 is
given below.

.. code-block:: none

  $ cat inventory/cell2

  # This parent cell is defined so that a dedicated cell controller could
  # easily be added to the cell at a later date (see cell 1).
  [cell-2:children]
  cell-2-compute

  [cell-2-compute]
  compute4
  compute5
  compute6

  [cells-nova-compute:children]
  cell-2-compute

  [cells-neutron-agents:children]
  cell-2-compute

The shared service group is used by cells 2 and 3. It contains a database,
a message queue and Nova conductor. It could also host other services
such as Glance, Neutron or Prometheus Server, but for simplicity those are
not considered here:

.. code-block:: none

  $ cat inventory/shared_service_group

  [shared_service_group:children]
  controller1

  [cells-mariadb:children]
  shared_service_group

  [cells-rabbitmq:children]
  shared_service_group

  [cells-nova-conductor:children]
  shared_service_group

Group vars for each cell can be set by adding files into the inventory
``group_vars`` folder. For example, cell 1, which defines it's
own exclusive infrastructure contains:

.. code-block:: yaml

  $ cat inventory/group_vars/cell1
  ---
  # RabbitMQ service
  cell_rabbitmq_instance_name: "cell_1_rabbitmq"
  cell_rabbitmq_user: "admin"
  cell_rabbitmq_password: "{{ cell1_rabbitmq_password }}"
  cell_rabbitmq_port: "1057"

  # MariaDB service
  cell_mariadb_database_user: "root"
  cell_mariadb_database_password: "{{ cell1_database_password }}"
  cell_mariadb_database_port: 1234

  # Nova services
  # cell_nova_api_database_connection: {{ api_database }}
  # cell_nova_database_connection: {{ cell1_database_connection }}
  # cell_nova_transport_url: {{ cell1_rabbitmq_url }}
  ...

Cell 2, which uses a shared infrastructure, might look like this:

.. code-block:: yaml

  $ cat inventory/group_vars/cell2
  ---
  # Nova compute settings
  # cell_nova_api_database_connection: {{ api_database }}
  # cell_nova_database_connection: {{ shared_service_group_cell2_database_connection }}
  # cell_nova_transport_url: {{ shared_service_group_rabbitmq_url }}
  ...

Cell 3 might be almost identical to cell 2:

.. code-block:: yaml

  $ cat inventory/group_vars/cell3
  ---
  # Nova compute settings
  # cell_nova_api_database_connection: {{ api_database }}
  # cell_nova_database_connection: {{ shared_service_group_cell3_database_connection }}
  # cell_nova_transport_url: {{ shared_service_group_rabbitmq_url }}
  ...

And the shared infrastructure might look like this:

.. code-block:: yaml

  $ cat inventory/group_vars/shared_service_group
  ---
  # RabbitMQ service
  cell_rabbitmq_instance_name: "shared_rabbitmq"
  cell_rabbitmq_user: "admin"
  cell_rabbitmq_password: "{{ shared_rabbitmq_password }}"
  cell_rabbitmq_port: "1057"

  # MariaDB service
  cell_mariadb_database_user: "root"
  cell_mariadb_database_password: "{{ shared_database_password }}"

  # Nova conductor settings
  # cell_nova_api_database_connection: {{ api_database }}
  # cell_nova_database_connection: {{ shared_service_group_conductor_database_connection }}
  # cell_nova_transport_url: {{ shared_service_group_rabbitmq_url }}
  ...
Host vars can also be used if required.

With the above example, all cells can be deployed by running:

.. code-block:: bash

  kolla-ansible deploy -i inventory

Or to deploy a single cell:

.. code-block:: bash

  kolla-ansible deploy -i inventory/cell2

An alternative approach is to use inventory vars in each cell inventory file.
In this approach each cell would be defined entirely by a single file, however
due to the lower precedence of inventory vars, this approach would require
larger changes to kolla-ansible roles to support overriding the required
variables.

Out of scope
------------

The following are not part of this spec, but the implementation should support
adding them in the future:

* Deploying baremetal machines with Ironic
* Registering externally managed cells
* Deploying a separate RabbitMQ cluster for storing cell notifications in a
  central repository

Security impact
---------------

It will be possible to use a unique pass-phrase for each database and message
queue cluster so that if an attacker gains access to one cluster, they will
not automatically have access to all other clusters. Compared to a non-cells
deployment this offers a modest improvement in security.

Performance Impact
------------------

Since the default deployment of Nova is a cells configuration, nothing should
change for existing users. The performance of large OpenStack deployments will
improve since they will be able to take advantage of the Nova cells scaling
concept. For these deployments, availability should improve because cells will
be able to fail independently of each other.

Alternatives
------------

Limit the size of OpenStack deployments to prevent the scaling issues solved
by Nova cells from becoming apparent. Whilst some operators may be able to
run multiple, smaller OpenStack deployments, this model is not suitable for
everyone.

Implementation
==============

Assignee(s)
-----------

Primary assignee:
  dszumski

Milestones
----------

Target Milestone for completion:
  Train-2 (25th July 2019)

Work Items
----------

* Support flexibly deploying instances of RabbitMQ

  * A good start has been made here: https://review.openstack.org/#/c/569219
  * Must be optional in case a user wants to use RabbitMQ vHosts

* Support flexibly deploying MariaDB (single node, without HAProxy)

  * Must be optional in case a user wants to use an external DB

* Support deploying Nova compute and Nova conductor per cell
* Support automatic registration of cells with the Nova API

  * See the abandoned review here: https://review.openstack.org/#/c/585484/

* Document how cells are defined

Testing
=======

* Support deploying multiple Nova cells in the Kolla Vagrant development
  environment. This will aid development and facilitate early testing.

* Add feature test in Zuul based on the reference architecture:

  * API controllers x3: APIs, super conductors, Galera, RabbitMQ, Keystone, etc

  * Cell controller: cell conductor, Galera, RabbitMQ, Glance, maybe Neutron?

  * Cell computes for 2 cells: Nova compute, Neutron agents


Documentation Impact
====================

Documentation will be extended to explain how Nova cells can be enabled. This
will include a diagram.

References
==========

[1] https://docs.openstack.org/nova/latest/user/cells.html
[2] https://www.openstack.org/videos/sydney-2017/adding-cellsv2-to-your-existing-nova-deployment
[3] https://docs.openstack.org/nova/latest/user/cellsv2-layout.htm
[4] https://docs.openstack.org/newton/config-reference/compute/conductor.html
