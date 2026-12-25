# Mirror of the cilium images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push cilium
# Keep the tags in step with the chart version in argocd/apps/.
# The chart pins upstream digests: set useDigest: false when you switch to these.

FROM quay.io/cilium/cilium:v1.20.5@sha256:aa72499f075ad729947ea91b026218aceba24f1a8e4534bf36b8368c7c561526 AS agent
FROM quay.io/cilium/operator-generic:v1.20.5@sha256:c6e7de6665aa9701db86c4fe46828a75a0d167afe084a9ffb5bce34b2c4fa8c4 AS operator
FROM quay.io/cilium/cilium-envoy:v1.39.6-1794557904-dee711ff0e84b106edd0abcdd71961af1b870359@sha256:bdef13043ebaa7b9dcd8e3a86be41080bb5369e017cd759a12daf89e2b8fafe7 AS envoy
