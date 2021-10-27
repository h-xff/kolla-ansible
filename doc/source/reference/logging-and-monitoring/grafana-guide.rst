.. _grafana-guide:

=======
Grafana
=======

Overview
~~~~~~~~

`Grafana <https://grafana.com>`_ is open and composable observability and
data visualization platform. Visualize metrics, logs, and traces from
multiple sources like Prometheus, Loki, Elasticsearch, InfluxDB,
Postgres and many more..

Preparation and deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~

To enable Grafana, modify the configuration file ``/etc/kolla/globals.yml``
and change the following:

.. code-block:: yaml

   enable_grafana: "yes"

If you would like to set up Prometheus as a data source, additionally set:

.. code-block:: yaml

   enable_prometheus: "yes"

Please follow :doc:`Prometheus Guide <prometheus-guide>` for more information.

Custom dashboards provisioning
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Kolla Ansible sets custom dashboards provisioning using `Dashboard provider <https://grafana.com/docs/grafana/latest/administration/provisioning/#dashboards>`_.

Dashboard JSON files should be placed into the
``{{ node_custom_config }}/grafana/dashboards/`` folder. The use of
sub-folders is also supported when using a custom ``provisioning.yaml``
file. Dashboards will be imported into the Grafana dashboards 'General'
folder by default.

Grafana provisioner config can be altered by placing ``provisioning.yaml`` to
``{{ node_custom_config }}/grafana/`` folder.

For other settings, follow configuration reference:
`Dashboard provider configuration <https://grafana.com/docs/grafana/latest/administration/provisioning/#dashboards>`_.

Enable Grafana unified alerting
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Grafana 8.0 introduces a new alerting sub-system which integrates external
alerts like Prometheus alerts. Notification policies and Email notifications
can be configured in the Grafana web interface.

To enable Grafana unified alerting, modify the configuration file
``/etc/kolla/globals.yml`` and change the following:

.. code-block:: yaml

   grafana_enable_unified_alerts: "yes"

If you want to be notified via Email about alerts, SMTP need to be enabled.

.. code-block:: yaml

   grafana_enable_smtp: "yes"
   grafana_smtp_host: "localhost:25"
   grafana_smtp_user: ""
   grafana_smtp_password: ""
   grafana_smtp_cert_file: ""
   grafana_smtp_key_file: ""
   grafana_smtp_skip_verify: "no"
   grafana_smtp_from_address: "admin@grafana.localhost"
   grafana_smtp_from_name: "Grafana"
   grafana_smtp_ehlo_identity: "{{ inventory_hostname }}"
   grafana_smtp_starttls_policy: ""

Details about SMTP options can be found in the
`Configuration documentation <https://grafana.com/docs/grafana/latest/administration/configuration/#smtp>`_.

Email recipients and other contact points can be configured in the Grafana web
interface. For more informations about unified alerts, see Grafana
documentation:
`Grafana 8 alerts <https://grafana.com/docs/grafana/latest/alerting/unified-alerting/>`_.
