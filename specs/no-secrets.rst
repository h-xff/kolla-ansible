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

There are a variety of secrets or secret containing output when
kolla-ansible is ran under a
variety of different situations (image downloading, configuring services,
running bootstraps...). While we need to fix these (so that they do not
appear in logs/output) we also need to establish some baseline policy that
going forward is practiced by the community (and eventually enforced) that
ensures that there is a sense of *security by default* (instead of a
*security after the fact*).

Proposed change
===============

So to fix this there is going to need to be a multi-prong set of solutions
that will need be applied and ensured applied on an ongoing basis. Let's
go through the steps that will help in solving the wider issue.

1. The first step will of course be to identify all the places that are
   leaking passwords/secrets into logs. There are currently a known set
   but likely a whole bug topic should be made for these (and the reviews
   that fix those bugs should be prioritized). Some of the current reviews
   that exist are.

   * https://review.openstack.org/#/c/545407/
   * https://review.openstack.org/#/c/545402/
   * (and more)

2. The second step is to identify the ansible modules that are leaking and
   then attempt to go into the module code and add a targeted `no_log` on
   the module parameter that is leaking. This will work for certain issues
   but will not be a total solution.

3. For cases where a module parameter is not leaking but a module input
   is leaking we should try to use the `loop_control`_ concept that allows
   for labeling the loop entries so that the inputs of that loop are not
   dumped out to logs/screen (this is typically the case for downloading
   images, when a download request requires some registry user + password).

4. For cases where the ``kolla_toolbox`` module is dumping output that
   contains secrets (this is seen typically when say it runs some nova
   bootstrap command) we should have this module take a ``no_log_output``
   variable which will be used to suppress the output of cases where this
   module is dumping secrets.

   * When this does not work we may have to alter the different invocations
     of the ``kolla_toolbox`` module and create real commands that correctly
     hide the parameters they proxy to the underlying docker ansible
     runtime (or we may have to work through some kind of new ansible
     invocation style/connection tyle that does something
     like ``docker+ssh`` and treat the docker ansible more **like**
     an RPC target).

5. For any other cases the larger *hammer* of per-task ``no_log`` will
   be used (though hopefully this solution should be lightly used).

.. _loop_control: http://docs.ansible.com/ansible/latest/playbooks_loops.html#loop-control

Security impact
---------------

It is directly related to it since once you can get access to the ansible
logs (or ara or gist or other automation which could capture a variant
of the logs) that show the secrets the whole of the openstack that is
deployed can be owned by hackers or other (that is bad).

Performance Impact
------------------

None.

Alternatives
------------

* Do not run kolla-ansible via automation and do not share the logs with
  anyone or anything (not even co-workers).

Implementation
==============

Assignee(s)
-----------

Primary assignee: harlowja

Milestones
----------

Target Milestone for completion: ?

Work Items
----------

Testing
=======

Likely we should do runs through zuul using a known (ie generated ahead
of time via the ``generate_passwords`` command) set of passwords and
then scan the output logs (and/or ara as well) for the known set of passwords
and if any have been found then the build/commit should be aborted and the
problem should be investigated (and fixed).

Documentation Impact
====================

Likely needs some work to tell people that passwords will not be logged under
certain cases and those people should expect and understand this.

References
==========
