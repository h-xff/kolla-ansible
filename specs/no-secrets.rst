..
 This work is licensed under a Creative Commons Attribution 3.0 Unported
 License.

 http://creativecommons.org/licenses/by/3.0/legalcode

..
 This template should be in ReSTructured text. The filename in the git
 repository should match the launchpad URL, for example a URL of
 https://blueprints.launchpad.net/kolla/+spec/awesome-thing should be named
 awesome-thing.rst . Please do not delete any of the sections in this
 template. If you have nothing to say for a whole section, just write: None
 For help with syntax, see http://www.sphinx-doc.org/en/stable/rest.html
 To test out your formatting, see http://www.tele3.cz/jbar/rest/rest.html

=================
No secrets please
=================

https://blueprints.launchpad.net/kolla/+spec/secrets

Currently when running kolla-ansible via automation (especially with say
`zuul`_ or other programs) and `ara`_ the amount of passwords and/or secrets
and/or tokens shown in various places is somewhat staggering. This is
generally bad as it allows for the location of where that automation runs (or
its logs) to be found and used in some malicious fashion.

.. _ara: http://ara.readthedocs.io/
.. _zuul: https://docs.openstack.org/infra/zuul/

Problem description
===================

There are a variety of secrets output when kolla-ansible is ran under a
variety of different situations (image downloading, configuring services,
running bootstraps...). While we need to fix these (so that they do not
appear in logs/output) we also need to establish some baseline policy that
going forward is practiced (and enforced) that ensures that there is a sense
of *security by default* (instead of a security after the fact).

Proposed change
===============

So to first fix the problem, all locations that are spewing out passwords
and secrets into kolla-ansible output need to be hit with a blunt hammer via
the usage of `no_log`. This will stop the immediate bleeding and let users
that have built automation that runs kolla-ansible continue doing so in a
safe manner.

The second step is to go back and inspect each `no_log` more closely and
determine if a different and less blunt approach can be used to ensure that
secrets for whatever ansible module is being ran are not output into any
corresponding log.

Security impact
---------------

It's directly related to it since once you can get access to the logs (or ara
which also captures a variant of the logs) which
show the secrets the whole of the openstack that is deployed can be
owned.

Performance Impact
------------------

None.

Alternatives
------------

* Do not run kolla-ansible via automation and do not share the logs with
  anyone or anything.

Implementation
==============

Assignee(s)
-----------

Primary assignee: TBD

Milestones
----------

Target Milestone for completion: TBD

Work Items
----------

Work items or tasks -- break the feature up into the things that need to be
done to implement it. Those parts might end up being done by different people,
but we're mostly trying to understand the timeline for implementation.

Testing
=======

Likely we should do runs through zuul using a known set of passwords and
then scan the output logs (and/or ara as well) for the known set of passwords
and if any have been found then the build/commit should be aborted and the
problem should be investigated.

Documentation Impact
====================

Likely needs some work to tell people that passwords will not be logged.

References
==========

Any links to external documentation.
