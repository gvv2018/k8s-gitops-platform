# Mirror of the certmanager images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push certmanager
# Keep the tags in step with the chart version in argocd/apps/.

FROM quay.io/jetstack/cert-manager-controller:v1.21.3 AS controller
FROM quay.io/jetstack/cert-manager-webhook:v1.21.3 AS webhook
FROM quay.io/jetstack/cert-manager-cainjector:v1.21.3 AS cainjector
FROM quay.io/jetstack/cert-manager-acmesolver:v1.21.3 AS acmesolver
FROM quay.io/jetstack/cert-manager-startupapicheck:v1.21.3 AS startupapicheck
