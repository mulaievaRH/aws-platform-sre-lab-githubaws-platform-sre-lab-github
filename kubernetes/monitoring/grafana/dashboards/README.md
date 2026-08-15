# Dashboards folder

In a real setup, exported Grafana dashboard JSON files go here (e.g.
`sample-app-overview.json`), and a ConfigMap/sidecar picks them up
automatically on Grafana startup.

To get a real one: build a dashboard by hand in the Grafana UI (Dashboard ->
Export -> Save JSON), commit it here, and it becomes version-controlled and
reproducible - no more "someone built a great dashboard once and it's not
backed up anywhere," which is a very common real-world failure mode.

For your Month 3 observability work: start with one panel (request rate),
add error rate, then latency (p50/p95/p99). That's the classic "RED method"
(Rate, Errors, Duration) - a good default shape for any service dashboard.
