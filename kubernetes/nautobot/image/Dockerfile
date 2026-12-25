# Nautobot 2.4.x + the apps listed in PLUGINS (kubernetes/nautobot/values.yaml)
# + hvac, the HashiCorp Vault client. No credentials inside.
# Login support comes from the nautobot extras:
#   ldap  AD/LDAP (django-auth-ldap)
#   sso   OIDC, e.g. Keycloak (social-auth-core)
# Both are Django auth backends, not Nautobot apps: enable them through
# AUTHENTICATION_BACKENDS in values.yaml, not PLUGINS.
#
# Build, push, then set the same tag in kubernetes/nautobot/values.yaml:
#   docker build -t registry.example.com/platform/nautobot/nautobot-vault:2.4.49-py3.11 kubernetes/nautobot/image
#   docker push registry.example.com/platform/nautobot/nautobot-vault:2.4.49-py3.11
ARG NAUTOBOT_VERSION=2.4.49
FROM networktocode/nautobot:${NAUTOBOT_VERSION}-py3.11

# An ARG set before FROM must be declared again to be used below
ARG NAUTOBOT_VERSION
# nautobot-bgp-models 2.x is for Nautobot 2.4, 3.x needs Nautobot 3
ARG BGP_MODELS_VERSION=2.4.1
ARG HVAC_VERSION=2.4.0

# System site-packages belong to root
USER root

# Naming nautobot here makes the build fail instead of silently changing its version
RUN pip install --no-cache-dir \
      "nautobot[ldap,mysql,sso]==${NAUTOBOT_VERSION}" \
      "nautobot-bgp-models==${BGP_MODELS_VERSION}" \
      "hvac==${HVAC_VERSION}"

USER nautobot

# Fail the build if a login backend or its system libraries are missing
RUN python -c "import ldap, django_auth_ldap.config, social_django, social_core.backends.open_id_connect"
