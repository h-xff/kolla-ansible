.. _mariadb-deploy-arbitrator:

===================================
MariaDB arbitrator deployment guide
===================================

MariaDB arbitrator is a side component of a galera cluster and helps to keep
the cluster running when a node is failing. It prevents the cluster from
being split into several primary components and enter in a split-brain state.

.. note::
    The arbitrator component must be deployed on a specific ansible group of hosts.
    While Galera Arbitrator does not participate in replication, it does receive
    the same data as all other nodes. You must secure its network connection.
    (source: see galera mariadb website).

Enabling arbitrator functionality
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Global configuration change
---------------------------

To enable the arbitrator component, you must enable it via ``globals.yml``:

.. code-block:: console

   enable_mariadb_arbitrator: "yes"

Inventory
---------

Update your inventory file and add a group named "mariadb_arbitrator":

.. code-block:: console

    [mariadb_arbitrator]
    arbitrator01
    arbitrator02
    ...

Add the mariadb_arbitrator group in baremetal group:

.. code-block:: console

    [baremetal]
    ...
    control
    network
    ...
    mariadb_arbitrator

Deploy kolla-ansible
--------------------

Firstly, bootstrap the arbitrator nodes:

.. code-block:: console

    kolla-ansible -i INVENTORY bootstrap-servers --limit=mariadb_arbitrator

Pull the docker images:

.. code-block:: console

    kolla-ansible -i INVENTORY pull --limit=mariadb_arbitrator

Then, redeploy kolla-ansible mariadb role:

.. code-block:: console

    kolla-ansible -i INVENTORY deploy -t mariadb

Verification / checks
---------------------

Connect on a host that runs an arbitrator container:

.. code-block:: console

    docker exec -ti mariadb_arbitrator mysql -u <database_username> -p <database_password>

.. code-block:: console

    > SHOW GLOBAL STATUS LIKE 'wsrep_cluster_size';

Cluster size must reflect the number of all mariadb nodes (including
arbitrator nodes).

.. code-block:: console

    > SHOW GLOBAL STATUS LIKE 'wsrep_ready';

All arbitrator hosts must be in status **ON**.

You can review arbitrator logs as well to make sure no errors are reported.

==========
Appendixes
==========

Quorum components: https://galeracluster.com/library/documentation/weighted-quorum.html

Galera Arbitrator configuration: https://galeracluster.com/library/documentation/arbitrator.html
