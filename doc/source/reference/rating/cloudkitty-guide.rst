.. _cloudkitty-guide:

=================================
Cloudkitty - Rating service guide
=================================

Overview
~~~~~~~~
Cloudkitty is the Openstack service used to rate your platform usage.
As a rating service, cloudkitty does not provide billing service such as:

- Generating a bill to send to your customers every month.

However, it provides you the building brick you can build your own billing
service upon internally.

Because cloudkitty is a flexible rating service, it's highly customizable while
still offering a generic approach to the rating of your platform.

It let you choose which metrics you want to rate, from which datasource and where
to finally store the processed rate of those resources.

This document will explain how to use the different features available and that
kolla-ansible support.

Cloudkitty Collector backend
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Cloudkitty natively support multiple collector backend.

By default kolla-ansible use the Openstack gnocchi backend,
however we also support using the following backend types:

- Prometheus - Use your prometheus metrics as dataset for cloudkitty to process.
- Monasca - Use Openstack monasca metrics as dataset for cloudkitty to process.

The configuration parameter related to this option is:
- cloudkitty_collector_backend

.. code-block:: yaml

   cloudkitty_collector_backend: prometheus
   cloudkitty_collector_backend: monasca

You can only set one option at a time within your globals.yml configuration file.

Cloudkitty Elasticsearch Storage Backend
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

As for collectors, Cloudkitty support multiple backend to store rating.
One of them is Elasticsearch and can be activated in kolla using a simple
global directive switch on your globals.yml configuration file:

- cloudkitty_storage_backend

.. code-block:: yaml

   cloudkitty_storage_backend: elasticsearch

You can only use one backend type at a time, selecting elasticsearch
will automatically install it and the required cloudkitty index.
