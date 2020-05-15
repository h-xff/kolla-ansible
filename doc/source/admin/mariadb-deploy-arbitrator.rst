.. _mariadb-deploy-arbitrator:

===================================
MariaDB arbitrator deployment guide
===================================

MariaDB arbitrator is a side component of a galera cluster and helps to keep the cluster running 
while a node is failing. It prevents the cluster from being split into several primary components.

.. note::
    The arbitrator component must be deployed on a specific ansible group of hosts.
    While Galera Arbitrator does not participate in replication, it does receive the same data as all other nodes. 
    You must secure its network connection (source: see appendix)

Enabling arbitrator functionality
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

In order to enable arbitrator component, you must enable it via ``globals.yml``:

.. code-block:: console

   enable_mariadb_arbitrator: "yes"

Update your inventory file and add a group named "mariadb_arbitrator":

.. code-block:: console

    [mariadb_arbitrator]
    host01
    host02
    ...

Then, re-deploy kolla-ansible mariadb role:

.. code-block:: console

    kolla-ansible -i INVENTORY deploy -t mariadb

Verification / checks
~~~~~~~~~~~~~~~~~~~~~

Connect on a host that runs an arbitrator container:
.. code-block:: console

    docker exec -ti mariadb_arbitrator mysql -u <mariadb_username> -p <mariadb_password>
    > SHOW GLOBAL STATUS LIKE 'wsrep_cluster_size';

Check the output (all active nodes must be counted plus the arbitrator nodes).

.. code-block:: console

    > SHOW GLOBAL STATUS LIKE 'wsrep_ready';

All arbitrator hosts must be in status ON.

You can review arbitrator logs as well to make sure no errors are reported.

==========
Appendixes
==========

Quorum components: https://galeracluster.com/library/documentation/weighted-quorum.html

Galera Arbitrator configuration: https://galeracluster.com/library/documentation/arbitrator.html
