=====================
Service Upgrade Check
=====================

This role provides support for performing pre-upgrade checks, in a
service-agnostic manner.

Example of usage:

.. code-block:: yaml

   ---
   - import_role:
       role: service-upgrade-check
     vars:
       service_upgrade_check_project_name: "{{ project_name }}"
       service_upgrade_check_service: "{{ keystone_services['keystone'] }}"
       service_upgrade_docs_url: https://docs.openstack.org/keystone/latest/cli/keystone-status.html#keystone-status-utility
     tags: always
