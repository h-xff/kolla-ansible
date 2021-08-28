.. _user-messages-guide:

=============
User Messages
=============

Overview
~~~~~~~~

User messages are used to process all user-oriented message-related requests.
Through configuration, user-oriented messages and requests are allowed
to be sent to outward_rabbitmq, and notifications of resources are collected
from the outward_rabbitmq queue for processing and feedback to users, reducing
the resource query additional pressure on message queues and databases.

Enable notifications publishing in outward_rabbitmq
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

In order to publish notifications in outward_rabbitmq,
make sure the following line exists in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

    om_notify_use_outward_rabbitmq: "yes"


Modify notifications related information
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Make sure the following line exists in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

   outward_rabbitmq_user:
   outward_rabbitmq_port:
   outward_rabbitmq_management_port:
   outward_rabbitmq_cluster_port:
   outward_rabbitmq_epmd_port:

To modify the outward rabbitmq settings, you may set the relevant variables,
for example (these are the defaults):

.. code-block:: yaml

   outward_rabbitmq_user: "openstack"
   outward_rabbitmq_port: "5674"
   outward_rabbitmq_management_port: "15674"
   outward_rabbitmq_cluster_port: "25674"
   outward_rabbitmq_epmd_port: "4371"
