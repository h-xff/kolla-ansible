.. _designate-guide:

=======================
Designate - DNS service
=======================

Overview
~~~~~~~~

Designate provides DNSaaS services for OpenStack:

- REST API for domain/record management.
- Multi-tenant.
- Integrated with Keystone for authentication.
- Integrated with Nova and Neutron for floating IPs/ports
  domain name resolution support.
- Support for Bind9 and Infoblox as authoritative DNS servers out of the box.

Configuration on Kolla deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Enable Designate service in ``/etc/kolla/globals.yml``

.. code-block:: yaml

   enable_designate: "yes"

.. important::

  If multiple nodes are assigned to be Designate workers, then you must
  enable a supported coordination backend, currently only ``redis``
  is supported. The backend choice can be overridden via the
  ``designate_coordination_backend`` variable. It defaults to ``redis``
  when ``redis`` is enabled (``enable_redis`` is set to ``yes``).

Backend configuration
---------------------

Openstack Designate service supports many DNS backends however, kolla-ansible
itself only has support for the ISC Bind9 and Infoblox backend types.

.. important::

  If you're willing to implement additional DNS Server backend feel free to
  contribute to kolla-ansible.

ISC Bind 9 backend
^^^^^^^^^^^^^^^^^^

Configure Designate options in ``/etc/kolla/globals.yml``

.. code-block:: yaml

  designate_backend: "bind9"

Infoblox backend
^^^^^^^^^^^^^^^^

.. important::

  When using Infoblox as the Designate backend the MDNS node
  requires the container to listen on port 53. As this is a privileged
  port you will need to build your designate-mdns container to run
  as the user root rather than designate.

.. important::
  When running a container in privileged mode, you're essentially
  disabling the security mechanisms provided by the container engine
  and giving the container almost the same level of access to
  the host as applications running directly on the host system.
  This can lead to serious security issues.

Configure Designate options in ``/etc/kolla/globals.yml``

.. code-block:: yaml

  designate_backend: "infoblox"
  designate_backend_infoblox_nameservers: "192.168.1.1,192.168.1.2"
  designate_infoblox_host: "192.168.1.1"
  designate_infoblox_wapi_url: "https://infoblox.example.com/wapi/v2.1/"
  designate_infoblox_auth_username: "username"
  designate_infoblox_ns_group: "INFOBLOX"

Configure Designate options in ``/etc/kolla/passwords.yml``

.. code-block:: yaml

  designate_infoblox_auth_password: "password"

For more information about how the Infoblox backend works, see
:designate-doc:`Infoblox backend <admin/backends/infoblox.html>`.

Pools configuration
---------------------

Kolla-ansible supports Designate multi-pool capability natively.
By default we create a kolla pool which use our own Bind 9 image
deployment as the default pool for the Designate central service.

This pool is always used as the default pool for the Designate central service,
however anyone can add custom pools.

Custom additional pools need to be configured in ``/etc/kolla/globals.yml``

.. important::

  Because the way the pools are generated, you need to keep the kolla default
  pool otherwise the service deployment won't work.

  You can find your generated kolla default pool within one of your controllers
  at the following default location: `/etc/kolla/designate-worker/pools.yaml`

Here is an example:

.. code-block:: yaml

  designate_pools:
    - name: default
      id: 756552a9-859f-4e28-91be-dce0f4604a40
      description: Default bind9 pool provided by kolla.
      scheduler_attributes:
        - "tier: standard"
      ns_records:
        - hostname: "ns1.openstack.org"
          priority: 1
        - hostname: "ns2.openstack.org"
          priority: 2

    - name: "tier-1"
      id: "ffdd4fff-f706-4305-82e1-2fcf4de32e67"
      description: "Gold tier DNS pool provided by user."
      scheduler_attributes:
        - "tier: gold"
      ns_records:
        - hostname: "ns1.acme.org"
          priority: 1
        - hostname: "ns2.acme.org"
          priority: 2
      also_notifies:
        - host: "external.example.org"
          port: 53

miniDNS Consideration
---------------------

Designate miniDNS (mDNS) service is responsible to update the authoritative dns
server with changes from ressources on tenants.

miniDNS is specifically developed to let designate scale horizontally.

.. important::

  As such it should remain unreachable from any external
  service or network on your platform deployment up until you fit with
  the scenario that require it to be exposed.

  This scenario is when you use an external authoritative dns server
  as your zone manager.

  Exemple: Your authoritative dns servers is managed by another IT team.

  This is required because of the way Designate differentiate
  targets (where designate apply changes) and nameservers
  (where designate look if changes applied).
  on pools management.

  With such scenario, your external authoritative dns server need to access
  miniDNS to retrieve updates of the openstack platform and made them
  available to your organization.

Neutron and Nova Integration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Neutron and Nova integration is now automatically enabled by default.
Kolla-ansible now defaults to the `subnet-dns-publish-fixed-ip` neutron
extension.

With older version of designate and kolla-ansible you were required to use
designate-sink, however starting with the Wallaby release it's no longer
required as everything is automatically and natively managed through
neutron and nova services themselves.

If you need to use designate-sink, feel free to use older neutron/nova
or kolla-ansible release documentation.

For further specific dns-integration implementation, feel free to refer to
`designate latest documentation
<https://docs.openstack.org/designate/latest/user/neutron-integration.html>`__.

Verify operation
~~~~~~~~~~~~~~~~

List available networks:

.. code-block:: console

  openstack network list

Associate a domain to a network:

.. code-block:: console

  openstack network set <NETWORK_ID> --dns-domain sample.openstack.org.

Start an instance:

.. code-block:: console

  openstack server create \
    --image cirros \
    --flavor m1.tiny \
    --key-name mykey \
    --nic net-id=${NETWORK_ID} \
    my-vm

Check DNS records in Designate:

.. code-block:: console

  openstack recordset list sample.openstack.org.

  +--------------------------------------+---------------------------------------+------+---------------------------------------------+--------+--------+
  | id                                   | name                                  | type | records                                     | status | action |
  +--------------------------------------+---------------------------------------+------+---------------------------------------------+--------+--------+
  | 5aec6f5b-2121-4a2e-90d7-9e4509f79506 | sample.openstack.org.                 | SOA  | sample.openstack.org.                       | ACTIVE | NONE   |
  |                                      |                                       |      | admin.sample.openstack.org. 1485266928 3514 |        |        |
  |                                      |                                       |      | 600 86400 3600                              |        |        |
  | 578dc94a-df74-4086-a352-a3b2db9233ae | sample.openstack.org.                 | NS   | sample.openstack.org.                       | ACTIVE | NONE   |
  | de9ff01e-e9ef-4a0f-88ed-6ec5ecabd315 | 192-168-190-232.sample.openstack.org. | A    | 192.168.190.232                             | ACTIVE | NONE   |
  | e5623d73-4f9f-4b54-9045-b148e0c3342d | my-vm.sample.openstack.org.           | A    | 192.168.190.232                             | ACTIVE | NONE   |
  +--------------------------------------+---------------------------------------+------+---------------------------------------------+--------+--------+

Query instance DNS information to Designate ``dns_interface`` IP address:

.. code-block:: console

  dig +short -p 5354 @<DNS_INTERFACE_IP> my-vm.sample.openstack.org. A
  192.168.190.232

For more information about how Designate works, see
`Designate, a DNSaaS component for OpenStack
<https://docs.openstack.org/designate/latest/>`__.
