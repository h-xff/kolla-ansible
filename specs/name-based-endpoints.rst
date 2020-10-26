..
This work is licensed under a Creative Commons Attribution 3.0 Unported
License. http://creativecommons.org/licenses/by/3.0/legalcode

======================================================
Kolla-ansible to handle public endpoints via DNS names
======================================================
This spec proposes a method for Kolla-ansible to handle endpoints via DNS
names, the current method in HAproxy only.

Problem Description
===================
When configuring HAproxy to execute the load balance of the different replicas
we have for the services (e.g. keystone, neutron, cinder, and others),
Kolla-ansible executes the balancing/forwarding of requests based on
IP address + service port via HAproxy. For HA, we then have a floating IP, which
is managed via a keepalived system.

For instance, all requests received in HAproxy in port 5000, are load-balanced
across all Keystone replicas.

The problem we are trying to solve is the use of names to represent the desired
service (either in the servername or in the context path of the request) in
OpenStack endpoints. If one wants to use a more meaningful names for the
endpoints, she/he would need to setup/configure the endpoints one by one,
and then setup a web proxy server to execute the balance based on DNS names or
context path of requests.

Moreover, there is a limitation to create control planes that stretch
over broadcast domains due to the floating IP that is currently used.
This is particular important for the internal services communications
that are all relying on this HAproxy setup.

Name-based endpoints solve these problems by creating more meaning URLs
(e.g. keystone.xyz.com, neutron.xyz.com, and so on or
openstack.xyz.com/keystone, and so on). Moreover, if we use name-based
endpoints, it would be possible to implement control plane streched over
different broadcast domains more easily without needing to rely solely on
the web proxy (HAproxy) to execute health checks and request forwarding.

Proposed Change
===============
First we need to address the DNS names generation (based on active
components/services). Currently, all endpoints (admin, internal, and public)
are externalised in variables. Therefore, if one wants to use servername into
those variables, he/she would need to override all of them. This does not
scale. For this problem, we would like to introduce a new variable to
Kolal-ansible (e.g. `endpoints_base_dns_name`), then we derive the endpoint
serve names with this variable (if it is informed) following the pattern:

* for public endpoints: <components/service>.<endpoints_base_dns_name>
* for admin endpoints: <components/service>-admin.<endpoints_base_dns_name>:<admin_service_port>
* for internal endpoints:
<components/service>-internal.<endpoints_base_dns_name>:<internal_service_port>

One alternative is to use context paths for public endpoints:
* for public endpoints: <public_endpoints_base_dns_name>\<component/service>

Admin and internal endpoints should not use the HAproxy for load balance and HA. 
Therefore, our goal here is to use the DNS names only + port of the service.

After that, we need to re-work the HAproxy to execute the balance of requests
based on names (either path or DNS names) for public endpoints, instead of ports.

Side note: if no name-based endpoint management is configured, the current
method is used. Therefore, we maintain the IP + port balance method.

The problem with the use of paths in internal and admin endpoints
is to create control planes that stretch over different broadcast
domains. To address the problem of stretched control planes,
we would need some DNS system to help us validate the control plane
services, and solve the server IP accordingly.

We have been running consul for over two years for such a scenario. Therefore,
we would need to introduce a consul role to address the streched control plane,
if one wants to implement a control plane that stretches over different
broadcast domains. However, we could also look for other alternatives.

Consul is not a replacement for HAproxy, but an addition. HAproxy is still used
by us to execute the SSL termination. The idea is to configure HAproxy to execute
service discovery with Consul. They (Consul and Haproxy) have an integration
to execute this process. This enables us to place HAproxy in a DMZ for instance, 
and then it (HAproxy) discovers all of the different IPs of the services
(via consul) and executes the load balance and health checks.

The internal communication of systems and admin endpoints would not need HAproxy anymore, 
as Consul would be able to validate the systems/services before solving the DNS names.
Therefore, the communication would be direct between the different systems, instead of
going through the HAproxy for internal requests.

Either way, we could (should?) separate these implementations. One that
addresses streched control planes, and the other that addresses
name-based load balance of requests.

Assignee(s)
-----------

Primary assignees:
- Rafael <rafael@apache.org>

Other contributors:

Work Items
----------

1) Define the method we want to handle URLs (either via DNS names or via path)

2) implement the name-endpoint management for admin, internal, and public URLs

3) implement the HAproxy changes to handle load balance based on bases
(according to the decision taken in step 1)

4) implement a consul role??


Dependencies
============

Consul, if we go as far as addressing streched control planes


References
==========
