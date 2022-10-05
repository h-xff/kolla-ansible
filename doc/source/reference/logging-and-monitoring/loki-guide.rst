.. _loki-guide:

======================================
Grafana Loki - log aggregation system
======================================

Overview
~~~~~~~~
`Loki <https://grafana.com/oss/loki/>`_ is a opensource log aggregation system.
With Loki it is possible to store all logs centrally on one backend.
Loki supports these backends: S3, Swift and LocalStorage
Loki also supports the creation of rules to alert
using the Prometheus Alert Manager.

Preparation and deployment
~~~~~~~~~~~~~~~~~~~~~~~~~~

To enable Loki, modifiy configuration file ``/etc/kolla/globals.yml``
and change the following:

.. code-block:: yaml

   enable_loki: yes

As storage backend Loki uses localstorage by default.
However, Loki also offers the possibility to use Swift or S3.

If you would like to set up Swift as Storage Backend, additionally set:

.. code-block:: yaml

    loki_backend == 'swift'

Please follow Swift Guide for more information.
NOTE: Swift can only use the public endpoint yet.

If you would like to set up S3 as Storage Backend, additionally set:

.. code-block:: yaml

    loki_backend == 's3'

After the S3 integration is enabled the S3 credentials
can be added to the ``/etc/kolla/globals.yml``.

.. code-block:: yaml

    loki_s3_access_key: ""
    loki_s3_secret_key: ""
    loki_s3_region: ""
    loki_s3_bucket: ""
    loki_s3_hostname: ""

To create rules for the alert manager put a rules.yml in the config under /rules for loki.
For more Info see `Loki Alerting and Recording Rules <https://grafana.com/docs/loki/latest/rules/>`
