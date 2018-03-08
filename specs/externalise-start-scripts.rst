..
 This work is licensed under a Creative Commons Attribution 3.0 Unported
 License.

 http://creativecommons.org/licenses/by/3.0/legalcode

===============================
Externalise Kolla Start Scripts
===============================

https://blueprints.launchpad.net/kolla/+spec/externalise-scripts

This spec details the necessary changes which would allow us to decouple
kolla-ansible from the kolla images.

Problem description
===================

Currently Kolla wraps a lot of the logic needed to start services in scripts
baked into it's images. Likewise, the config files are copied in at runtime
using a helper script (`set_configs`).

While there is nothing inherently wrong with this pattern, it couples the
images and deployment tooling quite tightly, making it difficult for operators
to substitute in their own or third party images. Likewise, it makes the Kolla
images themselves less useful to operators wanting to use the images but not
kolla-ansible.

Use cases
---------
1. As an operator, I would like to use loci[0] images with kolla-ansible.

2. As an operator, I would like to use the official rabbitmq[1] image with
   kolla-ansible, rather than the kolla maintained one.

3. As a developer, I would like to use Kolla images with my own custom
   orchestration, without feeling I need to conform to the config layout and
   commands defined in the those images.

Proposed change
===============

This change proposes to move the various scripts (e.g. start.sh,
extend_start.sh, set_configs.py, etc.) into the kolla-ansible repository. They
will then be bind mounted into the images at runtime. This should not have any
impact to existing users of Kolla.

Once this happens, it would then be possible to then tidy up a lot of these
scripts, i.e. they can be simplified / reduced in scope.

Scripts will remain in the Kolla images for at least one cycle, following
standard deprecation processes.

Security impact
---------------
If an attacker was to gain access to a system, the bind mounted scripts could
be modified to cause harm. However, if an attacker has got to the point where
they have permissions to modify the scripts and restart containers to pick
these up, you are already compromised. Will still minimise risk by ensuring
files are copied with appropriate permissions, and bind mounted as read only in
the containers.

Performance Impact
------------------
None.

Implementation
==============

Assignee(s)
-----------

Primary assignee:
  pbourke

Milestones
----------

Target Milestone for completion:
  rocky

Work Items
----------

* Move the scripts for one service as a proof of concept and to establish a
  pattern[2]
* Apply this pattern across the rest of the services.
* Mark the scripts within the images as deprecated.

Testing
=======
The existing gate jobs should be sufficient to test this work, i.e. if things
continue to deploy, we have not broken anything.

Documentation Impact
====================
Documentation should be updated to reflect this change and to inform operators
how they might use this functionality.

References
==========
[0] https://github.com/openstack/loci
[1] https://hub.docker.com/_/rabbitmq/
[2] https://review.openstack.org/#/c/550500/
