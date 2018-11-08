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

Proposed change
===============

Add support for scaling out a Kolla managed OpenStack deployment using Nova
cells v2. The following high level functionality should be supported:

* Nova

  * Support deploying a cluster of Nova services for each cell. Initially
    this will include nova-conductor and nova-compute.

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
      traffic across the cell database cluster and the Nova cell services.

* Automatic deployment and registration of cells with the Nova API
* Unique credentials per cell for database and message queues

Configuration
-------------

Cells will be defined in ``group_vars/all.yml`` and groups of nodes will
be defined in the inventory. For example, the following may be
defined in  ``group_vars/all.yml``:

::

  cells:
    - name: cell1
      rabbitmq:
        group: cell1-infra
      database:
        group: cell1-infra
      haproxy:
        group: cell1-infra
      nova_compute:
        group: cell1-compute
      nova_conductor:
        group: cell1-compute
    - name: cell2
      rabbitmq:
        group: rabbitmq-cluster
        vhost: cell2
        port: 4567
        username: foo
        password: bar
      database:
        name: cell2
        address: https://10.0.0.1:1234
        username: foo
        password: bar
      haproxy:
        group: cell2-haproxy
      nova_compute:
        group: cell2-nova-compute
      nova_conductor:
        group: cell2-nova-conductor


With the following example inventory:

::

  ################ Cell 1 ####################
  [cell1-infra]
  infra1

  [cell1-compute]
  compute1
  compute2
  compute3

  ################ Cell 2 ####################
  [rabbitmq-cluster]
  rabbitmq1
  rabbitmq2
  rabbitmq3

  [cell2-haproxy]
  infra2
  infra3

  [cell2-nova-compute]
  compute4
  compute5
  compute6

  [cell2-nova-conductor]
  compute4
  compute5
  ############################################


Out of scope
------------

The following are not part of this spec, but the implementation should support
adding them in the future:

* Deploying baremetal machines with Ironic
* Registering externally managed cells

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
