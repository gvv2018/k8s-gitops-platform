# Mirror of the nutanix-csi images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push nutanix-csi
# Keep the tags in step with the chart version in argocd/apps/.

FROM docker.io/nutanix/ntnx-csi:3.10.0 AS csi
FROM docker.io/nutanix/ntnx-csi-precheck:3.10.0 AS precheck
FROM docker.io/nutanix/ntnx-csi-authagent:3.10.0 AS authagent
FROM registry.k8s.io/sig-storage/csi-provisioner:v5.3.0 AS provisioner
FROM registry.k8s.io/sig-storage/csi-attacher:v4.13.1 AS attacher
FROM registry.k8s.io/sig-storage/csi-resizer:v2.3.1 AS resizer
FROM registry.k8s.io/sig-storage/csi-snapshotter:v8.7.1 AS snapshotter
FROM registry.k8s.io/sig-storage/csi-external-health-monitor-controller:v0.18.0 AS health-monitor
FROM registry.k8s.io/sig-storage/csi-node-driver-registrar:v2.18.1 AS node-driver-registrar
FROM registry.k8s.io/sig-storage/livenessprobe:v2.20.1 AS livenessprobe
