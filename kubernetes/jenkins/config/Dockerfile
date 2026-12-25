# Jenkins controller with our CA certificates and plugins. Put the certificates in
# certs/ first (see certs/README.md), then:
#   docker build -t registry.example.com/platform/jenkins/jenkins-cert:2.591-jdk25 kubernetes/jenkins/config
#   docker push registry.example.com/platform/jenkins/jenkins-cert:2.591-jdk25
FROM jenkins/jenkins:2.591-jdk25

USER root

# ---- Custom CA certificates to trust Keycloak/Vault/GitLab/internal hosts ----
# Put PEM certificates with the .crt extension in certs/ next to the Dockerfile.
# A file can hold several certificates (chain/bundle).
# Each certificate is added to both the system trust store (curl, git) and Java cacerts (Jenkins).
ARG CACERTS_PASSWORD=changeit
COPY certs/ /usr/local/share/ca-certificates/custom/
RUN set -eu; \
    update-ca-certificates; \
    tmp=$(mktemp -d); \
    for f in /usr/local/share/ca-certificates/custom/*.crt; do \
      [ -e "$f" ] || continue; \
      name=$(basename "$f" .crt); \
      awk -v base="$tmp/$name" \
        '/-BEGIN CERTIFICATE-/{n++; out=base "-" n ".pem"} out{print > out} /-END CERTIFICATE-/{close(out); out=""}' "$f"; \
    done; \
    for p in "$tmp"/*.pem; do \
      [ -e "$p" ] || continue; \
      alias="custom-$(basename "$p" .pem)"; \
      keytool -delete -noprompt -cacerts -storepass "$CACERTS_PASSWORD" -alias "$alias" >/dev/null 2>&1 || true; \
      keytool -importcert -noprompt -cacerts -storepass "$CACERTS_PASSWORD" -alias "$alias" -file "$p"; \
      echo "imported $alias"; \
    done; \
    rm -rf "$tmp"

# ---- Plugins (pinned versions, jenkins-plugin-cli resolves dependencies) ----
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# ---- JCasC is NOT baked into the image ----
# casc_configs/ ships separately as the jenkins-casc ConfigMap (kustomize configMapGenerator),
# the Helm chart mounts it at /var/jenkins_home/casc_configs and sets CASC_JENKINS_CONFIG itself.
# The configAutoReload sidecar picks up ConfigMap changes without rebuilding the image.

# Disable the setup wizard: everything is configured through JCasC
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"

USER jenkins
