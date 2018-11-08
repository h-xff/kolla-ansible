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
bottlenecks can be removed.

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
   deployment into 'cells' I can isolate failures.
3. As an operator of a small OpenStack deployment managed by Kolla-Ansible,
   I want a clear path for scaling my deployment if I need to in the future.
4. As an operator of a large OpenStack deployment I want to be able to apply
   changes on a cell-by-cell basis so that I can reduce the risk of bringing
   down all cells if something goes wrong.

Proposed change
===============

Add support for scaling out a Kolla managed OpenStack deployment using Nova
cells v2. The following high level functionality should be supported:

* Nova

  * Support deploying a cluster of Nova services for each cell. Initially
    this will include ``nova-conductor`` and ``nova-compute``.

  * The existing Nova API, conductor, scheduler and the placement API can
    remain on the control plane. The conductor will be promoted to a
    superconductor.

* Messaging

  * Support optionally deploying a RabbitMQ cluster per cell
  * Support using a shared RabbitMQ cluster with vHosts
  * Support using mixtures of both of the above

* Database

  * Support optionally deploying a database cluster per cell

    * Should not normally be hosted on the same nodes as the Nova compute
      services for security reasons.

  * Support optionally using an external database per cell
  * Support optionally using an internal database per cell

    * For example a database cluster deployed for another cell, or the
      database cluster deployed for the control plane

  * Support using mixtures of external databases and distinct clusters

* HAProxy / Keepalived

  * Support deploying HAProxy/Keepalived for each cell

    * Used for providing a single point of access to, and for load balancing
      traffic across the cell database cluster.
    * Initially this will always be deployed, but in the future it may
      be possible to disable it and use a single instance of MariaDB.

* Automatic deployment and registration of cells with the Nova API
* Unique credentials per cell for database and message queues

Configuration
-------------

Cell configuration will be defined in an inventory folder. For example,
the structure of the folder may look like this:

.. code-block:: bash

    $ tree inventory
    inventory
    ├── cell1
    ├── cell2
    ├── group_vars
    │   ├── cell1
    │   └── cell2
    └── host_vars

The cell infrastructure will be described by inventory files defined in
``inventory/``. For example:

.. code-block:: none

  $ cat inventory/cell1

  # This parent cell is defined so that all settings for the cell can be
  # defined in a single group_vars file.
  [cell1:children]
  cell1-infra
  cell1-compute

  [cell1-infra]
  infra1

  [cell1-compute]
  compute1
  compute2
  compute3

  [cells-mariadb:children]
  cell1-infra

  [cells-rabbitmq:children]
  cell1-infra

  [cells-rabbitmq-vhost:children]
  # Not used in this example but could be created on the cluster defined above
  # or an existing cluster.

  [cells-nova-compute:children]
  cell1-compute

  [cells-nova-conductor:children]
  cell1-compute

.. code-block:: none

  $ cat inventory/cell2

  [cell2:children]
  rabbitmq-cluster
  cell2-nova-compute
  cell2-nova-conductor

  [rabbitmq-cluster]
  rabbitmq1
  rabbitmq2
  rabbitmq3

  [cell2-nova-compute]
  compute4
  compute5
  compute6

  [cell2-nova-conductor]
  compute4
  compute5

  [cells-mariadb:children]
  # External DB is used

  [cells-rabbitmq:children]
  rabbitmq-cluster

  [cells-nova-compute:children]
  cell2-nova-compute

  [cells-nova-conductor:children]
  cell2-nova-conductor

Group vars for each cell can be set by adding files into the inventory
``group_vars`` folder, for example:

.. code-block:: yaml

  $ cat inventory/group_vars/cell1
  ---
  # RabbitMQ service
  cell_rabbitmq_instance_name: "cell_1_rabbitmq"
  cell_rabbitmq_user: "admin"
  cell_rabbitmq_password: "{{ cell1_rabbitmq_password }}"
  cell_rabbitmq_port: "1057"

  # MariaDB service
  cell_haproxy_internal_vip_address: "172.28.128.251"
  cell_keepalived_virtual_router_id: 54
  cell_mariadb_database_user: "root"
  cell_mariadb_database_password: "{{ cell1_database_password }}"

  # Nova services
  # cell_nova_transport_url calculated from default
  ...

.. code-block:: yaml

  $ cat inventory/group_vars/cell2
  ---
  # RabbitMQ service
  cell_rabbitmq_instance_name: "cell_2_rabbitmq"

  # Nova services
  cell_nova_transport_url: "{{ om_rpc_transport }}://{% for host in groups['cell1-infra'] %}{{ cell_rabbitmq_user }}:{{ cell_rabbitmq_password }}@{{ hostvars[host]['ansible_' + hostvars[host]['api_interface']]['ipv4']['address'] }}:{{ cell_rabbitmq_port }}{% if not loop.last %},{% endif %}{% endfor %}/{{ om_rpc_vhost }}"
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
* Deploying a separate RabbitMQ cluster for storing cell notificiations in a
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
  <launchpad-id or None>

Milestones
----------

Target Milestone for completion:
  stein-2 (10th January 2019)

Work Items
----------

* Support deploying a message queue per cell

  * A good start has been made here: https://review.openstack.org/#/c/569219
  * Must be optional in case a user wants to use RabbitMQ vHosts

* Support deploying a database per cell

  * Must be optional in case a user wants to use an external DB

* Support deploying HAProxy/Keepalived per cell

  * For simplicity follow the existing model in Kolla where even if a single
    instance of a service is deployed it is made accessible via a VIP.

* Support deploying Nova compute and Nova conductor per cell
* Support automatic registration of cells with the Nova API

  * See the abandoned review here: https://review.openstack.org/#/c/585484/

* Document how cells are defined

Testing
=======

* Support deploying multiple Nova cells in the Kolla Vagrant development
  environment. This will aid development and facilitate early testing.
* Add a feature test in Zuul

Documentation Impact
====================

Documentation will be extended to explain how Nova cells can be enabled. This
will include a diagram.

References
==========

[1] https://docs.openstack.org/nova/latest/user/cells.html
[2] https://www.openstack.org/videos/sydney-2017/adding-cellsv2-to-your-existing-nova-deployment
[3] https://docs.openstack.org/nova/latest/user/cellsv2-layout.htm
