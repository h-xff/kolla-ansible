.. _user-messages-guide:

=============
User Messages
=============

User messages are used to process all user-oriented message-related requests

Support notifications deployment in outward_rabbitmq
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

In order to deploy notifications in outward_rabbitmq,
make sure the following line exists in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

    om_notify_transport: "rabbit"
    om_notifications_outward_rabbitmq_enable: "yes"


Modify notifications related information
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Make sure the following line exists in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

   outward_rabbitmq_user:
   outward_rabbitmq_port:
   outward_rabbitmq_management_port:
   outward_rabbitmq_cluster_port:
   outward_rabbitmq_epmd_port:

For example:

.. code-block:: yaml

   outward_rabbitmq_user: "openstack"
   outward_rabbitmq_port: "5674"
   outward_rabbitmq_management_port: "15674"
   outward_rabbitmq_cluster_port: "25674"
   outward_rabbitmq_epmd_port: "4371"
