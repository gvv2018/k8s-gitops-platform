# Mirror of the opensearch images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push opensearch
# Operator: keep in step with argocd/apps/opensearch.yaml. The rest: with manifests/.

FROM docker.io/opensearchproject/opensearch-operator:3.0.0 AS operator
FROM docker.io/opensearchproject/opensearch:3.9.0 AS opensearch
FROM docker.io/opensearchproject/opensearch-dashboards:3.9.0 AS dashboards
FROM docker.io/lmenezes/cerebro:0.9.4 AS cerebro
