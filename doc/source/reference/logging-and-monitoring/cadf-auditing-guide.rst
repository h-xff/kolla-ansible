.. _cadf-auditing-guide:

=============
CADF Auditing
=============

Overview
~~~~~~~~

For auditing purposes there is Keystone middleware library. It provides
an optional WSGI middleware filter which allows to audit API requests
for each component of OpenStack. The audit middleware filter utilises
context information to build the CADF event. Audit middleware configuration
has to be defined in custom API paste files.

Configuration
~~~~~~~~~~~~~
To enable CADF auditing set in your ``globals.yml``:

.. code-block:: yaml

   enable_audit_notifications: "yes"

and put custom api-paste.ini files to corresponding folders within
``{{ node_custom_config }}``.

When you want to change default audit notifications topic uncomment and
edit variable ``audit_notifications_topic`` in ``globals.yml``:

.. code-block:: yaml

   audit_notifications_topic: "new-topic"

In the same way you can change audit notifications topics of services
separately (overriding topic set in ``audit_notifications_topic``) by
setting variables (in ``globals.yml``):

* audit_notifications_topic_cinder
* audit_notifications_topic_glance
* audit_notifications_topic_gnocchi
* audit_notifications_topic_heat
* audit_notifications_topic_ironic
* audit_notifications_topic_keystone
* audit_notifications_topic_neutron
* audit_notifications_topic_nova
* audit_notifications_topic_panko
* audit_notifications_topic_trove

For more information about CADF auditing configuration please see:
`OpenStack Audit Middleware Documentation
<https://docs.openstack.org/keystonemiddleware/latest/audit.html>`__

Custom api-paste.ini files
~~~~~~~~~~~~~~~~~~~~~~~~~~

API paste files contain configuration for API middleware pipelines.
Kolla-Ansible has mechanism for deploying custom API paste files overriding
default ones.

Custom paste files are copied from following path:
``{{ node_custom_config }}/{{ project_name }}/
{{ project_name }}-api-paste.ini``
- e.g. for neutron-server default api-paste.ini, the path is:
``/etc/kolla/config/neutron/neutron-api-paste.ini``
(in case the ``{{ node_custom_config }}`` points to ``/etc/kolla/config`` ).

Example of custom ``api-paste.ini`` snippet of auditing configuration
(nova-api):

.. code-block:: ini

   ...
   [composite:openstack_compute_api_v21]
   use = call:nova.api.auth:pipeline_factory_v21
   noauth2 = cors http_proxy_to_wsgi compute_req_id faultwrap request_log sizelimit osprofiler noauth2 osapi_compute_app_v21
   keystone = cors http_proxy_to_wsgi compute_req_id faultwrap request_log sizelimit osprofiler authtoken keystonecontext audit osapi_compute_app_v21

   [composite:openstack_compute_api_v21_legacy_v2_compatible]
   use = call:nova.api.auth:pipeline_factory_v21
   noauth2 = cors http_proxy_to_wsgi compute_req_id faultwrap request_log sizelimit osprofiler noauth2 legacy_v2_compatible osapi_compute_app_v21
   keystone = cors http_proxy_to_wsgi compute_req_id faultwrap request_log sizelimit osprofiler authtoken keystonecontext legacy_v2_compatible audit osapi_compute_app_v21

   ...

   [filter:audit]
   paste.filter_factory = keystonemiddleware.audit:filter_factory
   audit_map_file = /etc/pycadf/nova_audit_map.yaml

.. note::

   To properly audit api requests, the audit middleware requires an
   api_audit_map.conf to be defined. The project’s corresponding
   api_audit_map.conf file is included in the pyCADF library. Currently
   included audit map files are listed at `OpenStack pyCADF Documentation
   <https://docs.openstack.org/pycadf/latest/audit_maps.html>`__
