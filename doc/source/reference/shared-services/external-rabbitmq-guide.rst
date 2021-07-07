.. _external-rabbitmq-guide:

=================
External Rabbitmq
=================

Sometimes, for various reasons (Redundancy, organisational policies, etc.),
it might be necessary to use an externally Rabbitmq cluster.
This use case can be achieved by simply taking some extra steps:

Requirements
~~~~~~~~~~~~

* An existing Rabbitmq cluster, reachable from all of your
  nodes.

Enabling External Rabbitmq support
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

In order to enable external Rabbitmq support,
you will first need to disable Rabbitmq deployment,
by ensuring the following line exists within ``/etc/kolla/globals.yml`` :

.. code-block:: yaml

   enable_rabbitmq: "no"


Overwriting transport_url within ``globals.yml``
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

When you use external rabbitmq cluster, you must overwrite transport_url
within ``/etc/kolla/globals.yml``

.. code-block:: yaml

   rpc_transport_url:
   notify_transport_url:
   nova_cell_rpc_transport_url:
   nova_cell_notify_transport_url:

.. note::

   Ensure the rabbitmq user used in transport_url has been exsist.
