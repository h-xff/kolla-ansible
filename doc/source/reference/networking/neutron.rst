.. _neutron:

=======
Neutron
=======

Preparation and deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~

Neutron is enabled by default:

.. code-block:: yaml

   #enable_neutron: "{{ enable_openstack_core | bool }}"

Neutron external interface is used for communication with external world
(e.g. provider networks, floatin IPs, etc).
For setting up the neutron external interface please modify ``/etc/kolla/globals``:

.. code-block:: yaml

   neutron_external_interface: "eth1"

By default - kolla-ansible uses openvswitch as it's underlying network mechanism,
you can change that neutron_plugin_agent variable in ``/etc/kolla/globals``:

.. code-block:: yaml

   # Valid options are [ openvswitch, linuxbridge, vmware_nsxv, vmware_nsxv3, vmware_dvs, opendaylight ]
   neutron_plugin_agent: "openvswitch"

When using OpenvSwitch and newer kernels (4.3+) - you can switch to using native OVS firewall driver
by setting neutron_firewall_driver variable in ``/etc/kolla/globals``:

.. code-block:: yaml

   neutron_firewall_driver: "openvswitch"

