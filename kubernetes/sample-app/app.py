"""
Minimal Flask app that exposes Prometheus metrics at /metrics.
This is the pattern behind every "instrument your app" step in Month 3
of the learning plan - deliberately kept tiny so the observability
plumbing (not the app logic) is the point.
"""
import random
import time

from flask import Flask, Response
from prometheus_client import Counter, Histogram, generate_latest, CONTENT_TYPE_LATEST

app = Flask(__name__)

# These two metrics are exactly what the "RED method" dashboard needs:
# Rate (from REQUEST_COUNT), Errors (from the status label), Duration (from REQUEST_LATENCY)
REQUEST_COUNT = Counter(
    "http_requests_total", "Total HTTP requests", ["app", "endpoint", "status"]
)
REQUEST_LATENCY = Histogram(
    "http_request_duration_seconds", "Request latency", ["app", "endpoint"]
)


@app.route("/")
def hello():
    start = time.time()
    # Simulate occasional failures/slowness so the dashboards + alert rule
    # in prometheus/values.yaml actually have something to show.
    if random.random() < 0.02:
        status = "500"
        REQUEST_COUNT.labels(app="sample-app", endpoint="/", status=status).inc()
        REQUEST_LATENCY.labels(app="sample-app", endpoint="/").observe(time.time() - start)
        return Response("internal error", status=500)

    time.sleep(random.uniform(0.01, 0.15))
    status = "200"
    REQUEST_COUNT.labels(app="sample-app", endpoint="/", status=status).inc()
    REQUEST_LATENCY.labels(app="sample-app", endpoint="/").observe(time.time() - start)
    return {"message": "hello from sample-app", "status": "ok"}


@app.route("/healthz")
def healthz():
    return {"status": "healthy"}


@app.route("/metrics")
def metrics():
    return Response(generate_latest(), mimetype=CONTENT_TYPE_LATEST)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
