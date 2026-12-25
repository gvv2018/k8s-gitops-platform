# Mirror of the keycloak images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push keycloak
# The Keycloak operator is not deployed from this repo, so its version is not known
# here. Set both tags to the operator version running in the cluster.

FROM quay.io/keycloak/keycloak:26.8.4 AS keycloak
FROM quay.io/keycloak/keycloak-operator:26.8.4 AS operator
