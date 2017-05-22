.. _security:

==============
Kolla Ansible Operations Best Practices
==============

kolla-ansible environment shutdown and restart
===================
Shutting down the kolla-ansible environment is not as easy as shutting down all nodes blindly. mariadb use Galera to ensure synchronisation and it will not tolarate going down abruptly.

This section will provide a method that will allow you to restart your environment after a complete shutdown.

Steps
=====

Find your mariadb password in your /etc/kolla/passwords.yml file:

::

    grep ^database_password /etc/kolla/passwords.yml | cut -d' ' -f 2

    ckZoS17Pkg4LfMZJQIhKoJvML4P6KnOhm4lk3znW

Take note of the password. It will be required later.

Get a list of all the controller nodes by looking in your multinode deployment file. For example:

::

    [control]
    # These hostname must be resolvable from your deployment host
    kolla1.ducourrier.com
    kolla2.ducourrier.com

SSH into each node one by one and run the following commands. Use the password you got earlier after the "-p":

::

    ssh root@kolla1.ducourrier.com
    docker exec -it mariadb mysqladmin -u root -pckZoS17Pkg4LfMZJQIhKoJvML4P6KnOhm4lk3znW shutdown ; docker stop mariadb
    exit

    ssh root@kolla2.ducourrier.com
    docker exec -it mariadb mysqladmin -u root -pckZoS17Pkg4LfMZJQIhKoJvML4P6KnOhm4lk3znW shutdown ; docker stop mariadb
    exit

Shutdown all your kolla-ansible nodes and perform any maintenance needed. After rebooting all your kolla-ansible nodes login to the deployment node and run:

::

    kolla-ansible mariadb_recovery -i multinode

Everything should now be back to normal.
