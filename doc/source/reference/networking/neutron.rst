.. _neutron:

============================
Neutron - Networking Service
============================

Preparation and deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~

Neutron is enabled by default in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

   #enable_neutron: "{{ enable_openstack_core | bool }}"

Neutron external interface is used for communication with external world
(e.g. provider networks, floating IPs, etc).
For setting up the neutron external interface please modify
``/etc/kolla/globals.yml``:

.. code-block:: yaml

   neutron_external_interface: "eth1"

.. note::
   This is used by hosts in the 'network' group, and hosts in the 'compute' group if
   enable_neutron_provider_networks is set or DVR is enabled.

For using provider networks in instances you also need to set in
``/etc/kolla/globals.yml``:

.. code-block:: yaml

   enable_neutron_provider_networks: yes

By default - kolla-ansible uses openvswitch as it's underlying network mechanism,
you can change that using neutron_plugin_agent variable in
``/etc/kolla/globals.yml``:

.. code-block:: yaml

   neutron_plugin_agent: "openvswitch"

When using OpenvSwitch and newer kernels (4.3+) - you can switch to using native
OVS firewall driver by using configuration override (see :ref:`service-config`).
You can set it in ``/etc/kolla/config/neutron/ml2_conf.ini``:

.. code-block:: ini

   [security_group]
   firewall_driver = "openvswitch"

