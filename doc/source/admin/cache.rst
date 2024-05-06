Caching Configuration
=====================

This section details the configuration of caching in services utilizing
the
`oslo.cache <https://docs.openstack.org/oslo.cache/latest/index.html>`__
library.

Supported Backends
------------------

Kolla-ansible currently supports two native backends:

-  Pooled Memcache (default) - ``memcached``
-  Redis Sentinel - ``redis``

By default, caching is enabled with Memcached as the backend.


Configuration for OpenStack Services
------------------------------------

Global configuration for all  services using variables


.. code:: yaml

   cache_enabled: "yes"
   cache_backend: "memcached"

Configuration is can also be individual for each service using variables
formatted as ``<service name>_cache_<variable name>``.

For example:

.. code:: yaml

   nova_cache_enabled: "yes"
   nova_cache_backend: "redis"


By default, global configuration is used.


Keystone
~~~~~~~~

Keystone offers additional options to toggle caching on or off for
different components. Please refer to the `Keystone
documentation <https://docs.openstack.org/keystone/latest/admin/configuration.html#caching-layer>`__
for details. These options have no effect if ``keystone_cache_enabled``
is set to ``false``, in which case, all caching is disabled.

.. code:: yaml

   keystone_cache_enabled_identity: "yes"
   keystone_cache_enabled_token: "yes"
   keystone_cache_enabled_federation: "yes"
