# Architecture

## The full picture, top to bottom

```
                          ┌─────────────────────────────────┐
                          │        AWS Account               │
                          │                                    │
                          │  ┌──────────────────────────────┐ │
                          │  │  VPC (10.10.10.0/24)           │ │
                          │  │                                  │ │
                          │  │  IGW (one, VPC-level)            │ │
                          │  │    │                             │ │
                          │  │  ┌─┴────────────┬──────────────┐│ │
                          │  │  AZ1              AZ2            ││ │
                          │  │  public subnet    public subnet  ││ │
                          │  │  (NAT GW here)    (NAT GW here)  ││ │
                          │  │  private subnet   private subnet ││ │
                          │  │  (EKS nodes)      (EKS nodes)    ││ │
                          │  └──────────────────────────────────┘│ │
                          │                                        │
                          │  EKS Control Plane (managed by AWS)    │
                          └─────────────────────────────────────────┘
                                        │
                                        │  kubectl / GitOps
                                        ▼
                          ┌─────────────────────────────────┐
                          │   Kubernetes cluster               │
                          │                                      │
                          │  ArgoCD  ──watches──►  this git repo │
                          │    │  (syncs whatever it finds)      │
                          │    ├─► Prometheus + Alertmanager     │
                          │    ├─► Grafana                        │
                          │    ├─► Rancher (cluster mgmt/Fleet)   │
                          │    └─► sample-app (2 replicas)         │
                          │           │                            │
                          │           └─ exposes /metrics          │
                          │                  │                     │
                          │        ServiceMonitor tells             │
                          │        Prometheus to scrape it          │
                          └─────────────────────────────────────────┘
```

## Request/data flow, in words

1. **Terragrunt applies the VPC module** → real AWS networking exists:
   1 VPC, 1 IGW, 2 AZs each with a public+private subnet, 2 NAT Gateways.
2. **Terragrunt applies the EKS module**, which depends on the VPC's
   outputs (subnet IDs) automatically — no copy-pasting IDs between
   modules. This creates the EKS control plane (AWS-managed) and a node
   group of EC2 instances sitting in the **private** subnets (workers don't
   need public IPs — they reach the internet, e.g. to pull container
   images, via the NAT Gateway).
3. **You install ArgoCD once**, by hand, into the fresh cluster, and apply
   a single `root-app.yaml`. From this point on, ArgoCD is the only thing
   that touches the cluster's application layer — you edit YAML in this
   repo, commit, and ArgoCD notices and syncs. This is what "GitOps" means
   in practice: **git is the source of truth, not `kubectl apply` history.**
4. **ArgoCD deploys Prometheus, Grafana, Rancher, and the sample app**,
   because those are the Application manifests it finds in `kubernetes/argocd/apps/`.
5. **The sample app exposes `/metrics`.** On its own, this does nothing —
   Prometheus doesn't know it exists yet. The `ServiceMonitor` object is
   what bridges the gap: it tells Prometheus "there's a service labeled
   `app: sample-app`, scrape its `/metrics` endpoint every 15 seconds."
6. **Grafana queries Prometheus** to render dashboards; **Alertmanager**
   fires based on the alert rule in `prometheus/values.yaml` (error rate
   > 1% for 5 minutes — a simple SLO-style alert).
7. **IRSA (IAM Roles for Service Accounts)**, set up in the EKS module,
   means if Prometheus (or any pod) needs to call an AWS API (e.g. read
   CloudWatch), it does so by *assuming* an IAM role scoped to its exact
   Kubernetes service account — no AWS access keys stored anywhere in the
   cluster. This is the concrete version of the "roles are assumed, not
   permanent" conversation, running for real.

## Where a real incident would show up in this stack

If `sample-app`'s error rate spikes:
`Alertmanager fires → notifies on-call (Slack/PagerDuty, not wired up in
this lab) → you check the Grafana dashboard → you check Prometheus queries
directly if needed → you check `kubectl logs`/`kubectl describe pod` on the
cluster → you follow docs/runbook.md.`

This is the loop most SRE work actually lives in — not writing new
Terraform every day, but this detect → diagnose → mitigate → learn cycle.
