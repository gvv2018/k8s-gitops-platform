# Mirror of the external-secrets images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push external-secrets
# Keep the tags in step with the chart version in argocd/apps/.

FROM ghcr.io/external-secrets/external-secrets:v2.15.0 AS external-secrets
