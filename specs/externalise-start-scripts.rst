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

When Kolla was created, we knew a lot less about the best way to run
services in containers compared to what we know now. There were many
efforts to make truly idempotent containers, where everything from
config to start scripts were baked in, and nothing could change without
upgrading the container. In practice, baking the start scripts into the
containers has essentially coupled the containers to kolla-ansible,
meaning kolla-ansible must be used with kolla containers, and vice
versa.

Managing config and start logic externally now seems to be becoming more
common place, making containers essentially lightweight packages for
processes, leaving the orchestration and config of those processes to
tools that specialise in this, e.g. ansible, k8s, etc. Moving the start and
management scripts from the Kolla images into kolla-ansible brings Kolla more
inline with current best practice, and will allow operators to mix and match
images as they wish, e.g. loci images, official database images, etc.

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

This change will move the various scripts (e.g. start.sh, extend_start.sh,
set_configs.py, etc.) into the kolla-ansible repository. They will then be bind
mounted into the images at runtime. This should not have any impact to existing
users of Kolla.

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
