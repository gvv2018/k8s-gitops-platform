# Mirror of the headlamp images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push headlamp
# Keep the tags in step with the chart version in argocd/apps/.

FROM ghcr.io/headlamp-k8s/headlamp:v0.46.0 AS headlamp
