.. _external-mariadb-guide:

================
External Mariadb 
================

Sometimes it is necessary to connect OpenStack services to an existing Mariadb 
cluster instead of deploying it with Kolla. This can be achieved with only a
few configuration steps in Kolla.

Requirements
============

* An existing installation of Mariadb cluster 

Enabling External Mariadb 
=========================

Using external Mariadb with Kolla means not to deploy Mariadb via Kolla. Therefore,
disable Mariadb deployment in ``/etc/kolla/globals.yml``

::

  enable_mariadb: "no"

The ``enable_mariadb: "no"`` triggers the activation of external mariadb
mechanism in Kolla.

Configuring External Mariadb 
============================

Configuring Mariadb includes two steps:

1) Grant root user proper privileges. 
2) Create haproxy user without password. 

#. The mariadb configuration is done by complete these steps:

   * Use the database access client to connect to the database server as the
     ``root`` user:

     .. code-block:: console

        $ mysql -u root -p

   * Grant root user proper privileges: 

     .. code-block:: console

        MariaDB [(none)]> GRANT ALL PRIVILEGES ON *.* TO 'root'@'localhost' \
          IDENTIFIED BY 'DATABASE_PASSWORD' WITH GRANT OPTION; 
        MariaDB [(none)]> GRANT ALL PRIVILEGES ON *.* TO 'root'@'%' \
          IDENTIFIED BY 'DATABASE_PASSWORD' WITH GRANT OPTION; 
    
     Replace ``DATABASE_DBPASS`` with a suitable password in ``/etc/kolla/passwords.yml``.

   * Create haproxy user without password:

     .. code-block:: console

        GRANT ALL PRIVILEGES ON *.* TO 'haproxy'@'%';

   * Exit the database access client.


Validate that the external mariadb in a state where Kolla may use it
to deploy the other projects. Provide the correct path to inventory
file in the following commands.

::

    kolla-ansible prechecks -i /path/to/multinode --tags external-mariadb

    Deploy OpenStack.

    ::

        kolla-ansible deploy -i /path/to/multinode
