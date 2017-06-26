.. _collectd-plugins-configuration:

==============================
Collectd Plugins Configuration
==============================

The collectd container can be configured to enable additional plugins.

Once you have built your collectd image correctly, with all of your plugin
requirements, you can add additional configuration files to be read by collectd.

* Enable the collectd container to read these additional configuration
  files in your globals.yml:

  ::

    enable_collectd_plugins: "yes"

* Add all of your desired .conf files to the following location:
  ``/etc/kolla/config/collectd/``. You may have to create the collectd directory
  before you do this.

Collectd-ceilometer-plugin Configuration
========================================

The following are instructions on how to enable the collectd-ceilometer-plugin.

Build your collectd image following the instructions in
``kolla/doc/template-override/collectd-ceilometer-plugin.rst``.

In your globals.yml file, depending on which plugins from the
collectd-ceilometer-plugin repo you want to enable. Enable ceilometer, gnocchi
and/or aodh respectively:

  ::

   enable_collectd: "yes"
   enable_ceilometer: "yes"
   enable_gnocchi: "yes"
   enable_aodh: "yes"

By default ceilometer uses mongodb as a backend for ceilometer. If you are
using this plugin you should change this to gnocchi:

  ::

   ceilometer_database_type: "gnocchi"
   ceilometer_event_type: "gnocchi"

Additional Configuration Files
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Samples of the additional .conf files required for this plugin can be found here;
https://github.com/openstack/collectd-ceilometer-plugin/tree/master/etc/collectd.conf.d.
At a minimum you will need the collectd-gnocchi-plugin.conf file.

In these files you may need to edit the following lines:

* Set the ModulePath, to where the plugin is loaded within the container itself:

  ::

    ModulePath "/plugins/collectd-plugin-collectd-ceilometer-plugin-archive-master"

* Set the OS_AUTH_URL to match your kolla deployment, the should be the
  internal address of your keystone service:

  ::

    OS_AUTH_URL "<OS_AUTH_URL>"
