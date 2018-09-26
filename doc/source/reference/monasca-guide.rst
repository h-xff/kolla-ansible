.. _monasca-guide:

================
Monasca in Kolla
================

Overview
~~~~~~~~
Monasca provides monitoring-as-a-service for OpenStack. It consists
of a large number of micro-services coupled together by Apache Kafka.
If it is enabled in Kolla, it is automatically configured to collect
logs and metrics from across the control plane. These logs and metrics
are accessible from the Monasca APIs to anyone with credentials for
the OpenStack project to which they are posted.

Monasca is not just for the control plane. Monitoring data can just as
easily be gathered from tenant deployments, by for example baking the
Monasca Agent into the tenant image, or installing it post-deployment
using an orchestration tool.

Finally, one of the key tenets of Monasca is that it scalable. In Kolla,
the deployment has been designed from the beginning to work in a
highly available configuration across multiple nodes. Traffic is typically
balanced across multiple instances of a service by HAProxy, or in other
cases using the native load balancing mechanism provided by the service.
For example, topic partitions in Kafka. Of course, if you start out with
a single server that's fine too, and if you find that you need to improve
capacity later on down the line, adding additional nodes should be a
fairly straightforward exercise.

Pre-deployment Configuration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Enable Monasca in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

  enable_monasca: "yes"

.. end

Currently Monasca is only supported using the source install type
Kolla images. If you are using the binary install type you should
set the following override in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

  monasca_install_type: "source"

.. end

Until the Monasca Kafka client is upgraded it is currently required
to run Kafka in compatibility mode. This can be achieved by adding some
custom Kafka configuration:

.. code-block:: console

  echo "log.message.format.version=0.9.0.0" >> /etc/kolla/config/kafka.server.properties

.. end

Until Monasca is upgraded to support recent versions of InfluxDB, it is
necessary to downgrade to an older version of InfluxDB. This requires using
an old version of the config file which should be placed in
``/etc/kolla/config/influxdb.conf``, with the example contents:

.. code-block:: ini

  reporting-disabled = true
  bind-address = "{{ api_interface_address }}:8088"

  [meta]
    enabled = true
    dir = "/var/lib/influxdb/meta"
    bind-address = "{{ api_interface_address }}:8088"
    http-bind-address = ":8091"
    https-enabled = false
    https-certificate = ""
    retention-autocreate = true
    election-timeout = "1s"
    heartbeat-timeout = "1s"
    leader-lease-timeout = "500ms"
    commit-timeout = "50ms"
    cluster-tracing = false
    raft-promotion-enabled = true
    logging-enabled = true
    pprof-enabled = false
    lease-duration = "1m0s"

  [data]
    enabled = true
    dir = "/var/lib/influxdb/data"
    engine = "tsm1"
    max-wal-size = 104857600
    wal-flush-interval = "10m0s"
    wal-partition-flush-delay = "2s"
    wal-dir = "/var/lib/influxdb/wal"
    wal-logging-enabled = true
    wal-ready-series-size = 30720
    wal-compaction-threshold = 0.5
    wal-max-series-size = 1048576
    wal-flush-cold-interval = "5s"
    wal-partition-size-threshold = 52428800
    query-log-enabled = true
    cache-max-memory-size = 524288000
    cache-snapshot-memory-size = 26214400
    cache-snapshot-write-cold-duration = "1h0m0s"
    compact-full-write-cold-duration = "24h0m0s"
    max-points-per-block = 0
    data-logging-enabled = true

  [cluster]
    force-remote-mapping = false
    write-timeout = "5s"
    shard-writer-timeout = "5s"
    max-remote-write-connections = 3
    shard-mapper-timeout = "5s"

  [retention]
    enabled = true
    check-interval = "30m0s"

  [shard-precreation]
    enabled = true
    check-interval = "10m0s"
    advance-period = "30m0s"

  [admin]
    enabled = true
    bind-address = "{{ api_interface_address }}:{{ influxdb_admin_port }}"
    https-enabled = false
    https-certificate = "/etc/ssl/influxdb.pem"

  [monitor]
    store-enabled = true
    store-database = "_internal"
    store-interval = "10s"

  [subscriber]
    enabled = true

  [http]
    enabled = true
    bind-address = "{{ api_interface_address }}:{{ influxdb_http_port }}"
    auth-enabled = false
    log-enabled = true
    write-tracing = false
    pprof-enabled = false
    https-enabled = false
    https-certificate = "/etc/ssl/influxdb.pem"

  [collectd]
    enabled = false
    bind-address = "{{ api_interface_address }}::25826"
    database = "collectd"
    retention-policy = ""
    batch-size = 5000
    batch-pending = 10
    batch-timeout = "10s"
    read-buffer = 0
    typesdb = "/usr/share/collectd/types.db"

  [opentsdb]
    enabled = false
    bind-address = "{{ api_interface_address }}:4242"
    database = "opentsdb"
    retention-policy = ""
    consistency-level = "one"
    tls-enabled = false
    certificate = "/etc/ssl/influxdb.pem"
    batch-size = 1000
    batch-pending = 5
    batch-timeout = "1s"
    log-point-errors = true

  [continuous_queries]
    log-enabled = true
    enabled = true
    run-interval = "1s"

  [hinted-handoff]
    enabled = true
    dir = "/var/lib/influxdb/hh"
    max-size = 1073741824
    max-age = "168h0m0s"
    retry-rate-limit = 0
    retry-interval = "1s"
    retry-max-interval = "1m0s"
    purge-interval = "1h0m0s"

.. end

Finally it should be noted that support for Kibana and Grafana integration has
not yet been enabled. This will come in future commits.

Building images
~~~~~~~~~~~~~~~

To build any custom images required by Monasca see the instructions in the
Kolla repo: `kolla/doc/source/admin/template-override/monasca.rst`.

The remaining images may be pulled from Docker Hub, but if you need to build
them manually you can use the following commands:

.. code-block:: console

  $ kolla-build -t source monasca
  $ kolla-build kafka zookeeper storm elasticsearch logstash kibana grafana

.. end

If you want to deploy Monasca standalone you will also need the following
images:

.. code-block:: console

  $ kolla-build cron fluentd mariadb kolla-toolbox keystone memcached keepalived haproxy

.. end

Note that deploying Monasca standalone isn't fully supported yet, and it's
likely that you'll want to integrate with an external Keystone deployment
for tight integration with your OpenStack deployment,

Deployment
~~~~~~~~~~
Run the deploy as usual:

.. code-block:: console

  $ kolla-ansible deploy

.. end
