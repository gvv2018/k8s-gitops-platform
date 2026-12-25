# Mirror of the argocd images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push argocd
# Argo CD is installed with an unpinned helm install (README, Bootstrap). These tags
# are from chart argo-cd 10.20.14: set them to the version running in the cluster.

FROM quay.io/argoproj/argocd:v3.6.7 AS argocd
FROM ghcr.io/dexidp/dex:v2.46.1 AS dex
FROM ecr-public.aws.com/docker/library/redis:8.6.4-alpine AS redis
FROM ecr-public.aws.com/docker/library/haproxy:3.3.10-alpine AS haproxy
