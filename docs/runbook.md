# Runbook: sample-app High Error Rate

**Alert name:** `SampleAppHighErrorRate`
**Fires when:** error rate (HTTP 5xx / total requests) exceeds 1% for 5+ minutes.
**Severity:** page (wakes someone up / pulls someone off other work)

This is a template for the kind of runbook a real SRE team keeps for every
alert that can fire. The goal: whoever's on-call, even at 3am and half
awake, can follow this without having to think hard.

## 1. Acknowledge

Acknowledge the alert in Alertmanager/PagerDuty so it stops re-notifying
while you work.

## 2. Assess impact (2 minutes)

- Open the Grafana dashboard for sample-app.
- Check: is this ALL traffic failing, or a subset (one endpoint, one AZ,
  one pod)?
- Check request volume — is this a real spike in errors, or just very low
  traffic making the percentage misleading (e.g. 1 error out of 3 requests
  = 33%, technically breaches the alert but isn't really a crisis)?

## 3. Check the obvious things first, in this order

1. **Recent deploy?** Check ArgoCD — did `sample-app`, or something it
   depends on, sync recently? A bad rollout is the single most common
   cause of a sudden error spike.
   ```
   kubectl get application sample-app -n argocd
   ```
2. **Pod health:**
   ```
   kubectl get pods -n sample-app
   kubectl describe pod <pod-name> -n sample-app
   kubectl logs <pod-name> -n sample-app --tail=100
   ```
3. **Node/cluster level issue?** Check if this is isolated to sample-app or
   if other apps in the cluster are also affected (points to a
   cluster-wide problem: node issue, DNS, networking).

## 4. Mitigate

- **If it's a bad deploy:** roll back via ArgoCD (revert the git commit
  that changed the manifest/image tag, let ArgoCD auto-sync the rollback —
  this is one of the real advantages of GitOps: rollback = git revert).
- **If it's resource exhaustion (OOMKilled, CPU throttling):** check
  `kubectl top pods -n sample-app`; consider scaling replicas up as an
  immediate mitigation while investigating root cause.
- **If it's a downstream dependency** (a database, another service): check
  that dependency's own health/dashboards.

## 5. Confirm resolution

Watch the Grafana dashboard for error rate to drop back under 1% and stay
there for at least 10 minutes before considering this resolved.

## 6. Postmortem (within 48 hours, blameless)

Write up, without assigning blame to any individual:
- **Timeline:** when did it start, when was it detected, when was it fixed.
- **Root cause:** what actually caused it (be specific — "a bad deploy"
  isn't enough; *why* did the deploy cause errors).
- **Detection:** did the alert fire promptly, or was there a gap? Could
  detection be faster?
- **Action items:** concrete, assigned, with a deadline (e.g. "add a
  readiness probe check for X" or "add a canary step before full rollout").

The point of a blameless postmortem isn't to feel good about mistakes —
it's that people investigate and report honestly (including their own
mistakes) only when they're not afraid of being blamed, which produces
much better root-cause analysis than a culture of blame does.
