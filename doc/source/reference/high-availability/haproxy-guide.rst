.. _haproxy-guide:

=============
HAProxy Guide
=============

Kolla Ansible supports a Highly Available (HA) deployment of
Openstack and other services. High-availability in Kolla
is implented as via Keepalived and HAProxy. Keepalived manages virtual IP
addresses, while HAProxy load-balances traffic to service backends.
These two components must be installed on the same hosts
and they are deployed to hosts in the ``loadbalancer`` group.

Preparation and deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~

HAProxy and Keepalived are enabled by default. They may be disabled by
setting the following in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

   enable_haproxy: "no"
   enable_keepalived: "no"

Configuration
~~~~~~~~~~~~~

Failover tuning
---------------

When a VIP fails over from one host to another, hosts may take some
time to detect that the connection has been dropped. This can lead
to service downtime.

To reduce the time by the kernel to close dead connections to VIP
address, modify the ``net.ipv4.tcp_retries2`` kernel option by setting
the following in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

   haproxy_host_ipv4_tcp_retries2: 6

This is especially helpful for connections to MariaDB. See
`here <https://pracucci.com/linux-tcp-rto-min-max-and-tcp-retries2.html>`__,
`here <https://blog.cloudflare.com/when-tcp-sockets-refuse-to-die/>`__ and
`here <https://access.redhat.com/solutions/726753>`__ for
further information about this kernel option.

Backend weights
---------------

When different baremetal are used in infrastructure as haproxy backends
or they are overloaded for some reason, kolla-ansible is able to change
weight of backend per sevice. Weight can be any integer value from 1 to
256.

To set weight of backend per service, modify inventory file as below:

.. code-block:: ini

   [control]
   server1 haproxy_nova_api_weight=10
   server2 haproxy_nova_api_weight=2 haproxy_keystone_internal_weight=10
   server3 haproxy_keystone_admin_weight=50

Additional services
-------------------

It is possible to configure HAProxy to load balance additional services by
placing an HAProxy configuration snippet in a file in
``/etc/kolla/config/haproxy/services.d/*.cfg``.

For example, to configure an HTTP service listening on the external VIP,
port 1234, with backends on hosts in the ``control`` group:

.. code-block:: console

   #jinja2: lstrip_blocks: True
   {%- set external_tls_bind_info = 'ssl crt /etc/haproxy/haproxy.pem' if kolla_enable_tls_external|bool else '' %}

   frontend my_service_front
       mode http
       {# Delete any pre-populated XFP header #}
       http-request del-header X-Forwarded-Proto
       {% for http_option in haproxy_frontend_http_extra %}
       {{ http_option }}
       {% endfor %}
       {# Replace the XFP header for external https requests #}
       http-request set-header X-Forwarded-Proto https if { ssl_fc }
       bind {{ kolla_external_vip_address }}:1234 {{ external_tls_bind_info }}
       default_backend my_service_back

   backend my_service_back
       mode http
       {% for http_option in haproxy_backend_http_extra %}
       {{ http_option }}
       {% endfor %}
       {% for host in groups['control'] %}
       {% set host_name = hostvars[host].ansible_facts.hostname %}
       {% set host_ip = 'api' | kolla_address(host) %}
       server {{ host_name }} {{ host_ip }}:1234 check inter 2000 rise 2 fall 5
       {% endfor %}
