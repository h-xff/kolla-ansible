==========
Nova Cells
==========

Overview
========

Nova cells V2 is a feature that allows Nova deployments to be scaled out to
a larger size than would otherwise be possible. This is achieved through
sharding of the compute nodes into pools known as *cells*, with each cell
having a separate message queue and database.

Further information on cells can be found in the Nova documentation
:nova-doc:`here <user/cells.html>` and :nova-doc:`here
<user/cellsv2-layout.html>`. This document assumes the reader is familiar with
the concepts of cells.

Cells: deployment perspective
=============================

From a deployment perspective, nova cell support involves separating the Nova
services into two sets - global services and per-cell services.

Global services:

* ``nova-api``
* ``nova-scheduler``
* ``nova-super-conductor`` (in multi-cell mode)

Per-cell control services:

* ``nova-conductor``
* ``nova-novncproxy``
* ``nova-serialproxy``
* ``nova-spicehtml5proxy``

Per-cell compute services:

* ``nova-compute``
* ``nova-compute-ironic`` (for Ironic cells)
* ``nova-libvirt``
* ``nova-ssh``

Service placement
-----------------

There are a number of ways to place services in a multi-cell environment.

Single cell topology
~~~~~~~~~~~~~~~~~~~~

The single cell topology is used by default, and is limited to a single cell::

            +----------------+
            |                ++
            |                |-+
            |   controllers  |-|
            |                |-|
            |                |-|
            +------------------|
             +-----------------|
              +----------------+

    +--------------+     +--------------+
    |              |     |              |
    |   cell 1     |     |   cell 1     |
    |   compute 1  |     |   compute 2  |
    |              |     |              |
    +--------------+     +--------------+

All control services run on the controllers, and there is no superconductor.

Dedicated cell controller topology
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

In this topology, each cell has a dedicated group of controllers to run cell
control services. The following diagram shows the topology for a cloud with two
cells::

                                    +----------------+
                                    |                ++
                                    |                |-+
                                    |   controllers  |-|
                                    |                |-|
                                    |                |-|
                                    +------------------|
                                     +-----------------|
                                      +----------------+

                       +----------------+        +----------------+
                       |                ++       |                ++
                       |   cell 1       |-+      |   cell 2       |-+
                       |   controllers  |-|      |   controllers  |-|
                       |                |-|      |                |-|
                       +------------------|      +------------------|
                        +-----------------|       +-----------------|
                         +----------------+        +----------------+

    +--------------+     +--------------+        +--------------+     +--------------+
    |              |     |              |        |              |     |              |
    |   cell 1     |     |   cell 1     |        |   cell 2     |     |   cell 2     |
    |   compute 1  |     |   compute 2  |        |   compute 1  |     |   compute 2  |
    |              |     |              |        |              |     |              |
    +--------------+     +--------------+        +--------------+     +--------------+

Shared cell controller topology
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

An alternative configuration is to place the cell control services for multiple
cells on a single shared group of cell controllers::

                                    +----------------+
                                    |                ++
                                    |                |-+
                                    |   controllers  |-|
                                    |                |-|
                                    |                |-|
                                    +------------------|
                                     +-----------------|
                                      +----------------+

                                    +----------------+
                                    |                ++
                                    |   shared cell  |-+
                                    |   controllers  |-|
                                    |                |-|
                                    +------------------|
                                     +-----------------|
                                      +----------------+

    +--------------+     +--------------+        +--------------+     +--------------+
    |              |     |              |        |              |     |              |
    |   cell 1     |     |   cell 1     |        |   cell 2     |     |   cell 2     |
    |   compute 1  |     |   compute 2  |        |   compute 1  |     |   compute 2  |
    |              |     |              |        |              |     |              |
    +--------------+     +--------------+        +--------------+     +--------------+

This configuration is not yet supported by Kolla Ansible.

Databases & message queues
--------------------------

The global services require access to a database for the API and cell0
databases, in addition to a message queue. Each cell requires its own database
and message queue. These could be separate database and message queue clusters,
or shared database and message queue clusters partitioned via database names
and virtual hosts. Currently Kolla Ansible supports deployment of a shared
database cluster and message queue cluster.

Configuration
=============

.. seealso::

   Configuring Kolla Ansible for deployment of multiple cells typically
   requires use of :ref:`inventory host and group variables
   <multinode-host-and-group-variables>`.

Enabling multi-cell support
---------------------------

Support for deployment of multiple cells is disabled by default - nova is
deployed in single conductor mode.

Deployment of multiple cells may be enabled by setting ``enable_cells`` to
``yes`` in ``globals.yml``. This deploys nova in superconductor mode, with
separate conductors for each cell.

Naming cells
------------

By default, all cell services are deployed in a single unnamed cell. This
behaviour is backwards compatible with previous releases of Kolla Ansible.

To deploy hosts in a different cell, set the ``nova_cell_name`` variable
for the hosts in the cell. This can be done either using host variables or
group variables.

Groups
------

In a single cell deployment, the following Ansible groups are used to determine
the placement of services:

* ``compute``: ``nova-compute``, ``nova-libvirt``, ``nova-ssh``
* ``nova-novncproxy``: ``nova-novncproxy``
* ``nova-scheduler``: ``nova-scheduler``
* ``nova-serialproxy``: ``nova-serialproxy``
* ``nova-spicehtml5proxy``: ``nova-spicehtml5proxy``

In a multi-cell deployment, this is still necessary - compute hosts must be in
the ``compute`` group. However, to provide further control over where cell
services are placed, the following variables are used:

* ``nova_cell_compute_group``
* ``nova_cell_novncproxy_group``
* ``nova_cell_scheduler_group``
* ``nova_cell_serialproxy_group``
* ``nova_cell_spicehtml5proxy_group``

For backwards compatibility, these are set to the original group names.  For a
multi-cell deployment, they should be set to the name of a group containing
only the compute hosts in that cell.

Databases
---------

Message queues
--------------
