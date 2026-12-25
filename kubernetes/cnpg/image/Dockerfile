# Mirror of the cnpg images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push cnpg
# Keep the tags in step with the chart version in argocd/apps/.
# postgresql is the default of this operator version. The major version must match
# the running cluster: check it before you set imageName in keycloak/postgres.yaml.

FROM ghcr.io/cloudnative-pg/cloudnative-pg:1.31.0 AS operator
FROM ghcr.io/cloudnative-pg/postgresql:19.0-system-trixie AS postgresql
