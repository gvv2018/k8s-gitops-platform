# Mirror of the monitoring images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push monitoring
# Keep the tags in step with the chart version in argocd/apps/.

FROM quay.io/prometheus-operator/prometheus-operator:v0.95.2 AS operator
FROM quay.io/prometheus-operator/prometheus-config-reloader:v0.95.2 AS config-reloader
FROM quay.io/prometheus/prometheus:v3.17.0-distroless AS prometheus
FROM quay.io/prometheus/alertmanager:v0.35.1-distroless AS alertmanager
FROM quay.io/prometheus/node-exporter:v1.13.1-distroless AS node-exporter
FROM registry.k8s.io/kube-state-metrics/kube-state-metrics:v2.21.0 AS kube-state-metrics
FROM docker.io/grafana/grafana:13.4.0-distroless AS grafana
FROM quay.io/kiwigrid/k8s-sidecar:2.14.3 AS sidecar
FROM docker.io/library/busybox:1.38.0 AS init-chown-data
FROM ghcr.io/jkroepke/kube-webhook-certgen:1.11.2 AS webhook-certgen
