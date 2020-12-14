.. _mariadb-shards:

================
MariaDB Shards
================

A database shard, or simply a shard, is a horizontal partition of data
in a database or search engine. Each shard is held on a separate database
server/cluster, to spread load. Some data within a database remains present
in all shards, but some appears only in a single shard.
Each shard acts as the single source for this subset of data.

Kolla supports sharding on service's database level, so every database can be
hosted on different shard while accessible through ``kolla_internal_vip_address``.

This documentation only explains the part where mariadb role installs that shards
and how to configure it.
Another part of implementation is defined in ProxySQL documentation HERE <TODO in followup patches>.

This setup can be used also without ProxySQL, just to deploy MariaDB clusters simultaneously
for whatever reason user want to do it (for example cells).

Deployment
~~~~~~~~~~

In order to deploy several MariaDB cluster, you will need to edit
inventory file in way described below:

#. Add ``mariadb_shard_id`` hostvar to hosts which are members
   of common cluster (shard) as it is in example below:

   .. code-block:: ini

      [mariadb]
      server1ofcluster0
      server2ofcluster0
      server1ofcluster1 mariadb_shard_id=1
      server2ofcluster1 mariadb_shard_id=1
      server1ofcluster2 mariadb_shard_id=2
      server2ofcluster2 mariadb_shard_id=2

.. note::

   If ``mariadb_shard_id`` is not defined for host in inventory file it will be set automatically
   to ``mariadb_default_database_shard_id`` (default 0) from ``group_vars/all.yml`` and can be
   overwritten in ``/etc/kolla/globals.yml``. Shard which is marked as default is special in case
   of backup or loadbalance, as it is described below.

Loadbalancer
------------
Kolla currently supports balancing only for default shard. This will be
changed in future by replacement of HAProxy with ProxySQL. This results in
certain limitations as described below.

Backup and restore
------------------

Backup and restore is working only for default shard as kolla currently using HAProxy
solution for MariaDB loadbalancer which is simple TCP and has configured only default
shard hosts as backends, therefore backup script will reach only default shard on ``kolla_internal_vip_address``.
