.. _haproxy-guide:

=============
HAProxy Guide
=============

Kolla Ansible supports high-availability deployment of
Openstack and other services. High-availability in kolla
is implented as pair of Keepalived which holds virtual IP
and Haproxy which do load-balancing of traffic to service backends.
These two components has to be installed on same baremetals
and they are installed to group haproxy by default.

Preparation and deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~

Modify the configuration file ``/etc/kolla/globals.yml`` and change
the following:

.. code-block:: yaml

   enable_haproxy: "yes"
   enable_keepalived: "yes"

Configuration
~~~~~~~~~~~~~

To reduce the time dead connections to VIP address will be closed by kernel
after failover, modify kernel option ``net.ipv4.tcp_retries2`` by setting
the following in ``/etc/kolla/globals.yml``, this is usefull especially for DB.

.. code-block:: yaml

   haproxy_host_ipv4_tcp_retries2: 6
