.. _custom-logging-guide:

============================
Custom Logging Configuration
============================

If you need to deploy Open Stack services with custom logging configuration,
there is the way to override default logging configuration from Kolla images.

Simply put your ``logging.conf`` file to the
``{{ node_custom_config }}/<< service name >>/`` directory
(by default, path to ``{{ node_custom_config }}/nova/`` is e.g.
``/etc/kolla/config/nova/``).

When Kolla detects ``logging.conf`` file in
``{{ node_custom_config }}/<< service name >>/``, it overwrites default
``logging.conf`` for that particular service.
