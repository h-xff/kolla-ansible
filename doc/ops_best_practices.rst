.. _ops_best_practices:

=======================================
Kolla Ansible Operations Best Practices
=======================================

kolla-ansible environment shutdown and restart
==============================================
Shutting down the kolla-ansible environment is not as easy as shutting down all nodes blindly.
The mariadb container use Galera to ensure synchronisation with other mariadb containers and does
not tolarate going down abruptly.

This section will provide a method that will allow you to shutdown all your kolla-ansible nodes
and restart them to a fully functional environment.

Steps
=====

Find your mariadb password by ilooking in your /etc/kolla/passwords.yml file:

::

    grep ^database_password /etc/kolla/passwords.yml | cut -d' ' -f 2

    ckZoS17Pkg4LfMZJQIhKoJvML4P6KnOhm4lk3znW

Take note of the password as it will be required in a later step.

Get a list of all the controller nodes by looking in your multinode deployment file. For example:

::

    [control]
    # These hostname must be resolvable from your deployment host
    kolla1.ducourrier.com
    kolla2.ducourrier.com

SSH into each node one by one and run the following commands. Use the password you got earlier after
the "-p":

::

    ssh root@kolla1.ducourrier.com
    docker exec -it mariadb mysqladmin -u root -pckZoS17Pkg4LfMZJQIhKoJvML4P6KnOhm4lk3znW \
    shutdown ; docker stop mariadb
    exit

    ssh root@kolla2.ducourrier.com
    docker exec -it mariadb mysqladmin -u root -pckZoS17Pkg4LfMZJQIhKoJvML4P6KnOhm4lk3znW \
    shutdown ; docker stop mariadb
    exit

This will leave all other containers up and running so they will shutdown and restart on their own
when the node is brought down. Only the mariadb container that was manually stopped in the steps
above will remain turned off. We will take care of bringing it up later on.

Shutdown all your kolla-ansible nodes by using your normal process (like shuting down a VM in
vCenter) and perform any maintenance needed in the environment. After rebooting all your
kolla-ansible nodes login to the deployment node and run:

::

    kolla-ansible mariadb_recovery -i multinode

Everything should now be back to normal. If some of the containers are not started for some reason
you can run deploy to start up the rest of the containers.
