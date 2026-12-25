# Mirror of the keda images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push keda
# Keep the tags in step with the chart version in argocd/apps/.

FROM ghcr.io/kedacore/keda:2.21.2 AS operator
FROM ghcr.io/kedacore/keda-metrics-apiserver:2.21.2 AS metrics-apiserver
FROM ghcr.io/kedacore/keda-admission-webhooks:2.21.2 AS admission-webhooks
