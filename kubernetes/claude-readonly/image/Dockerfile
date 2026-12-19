# Claude Code CLI + kubectl, for the on-demand read-only cluster check
# (kubernetes/claude-readonly/manifests/cronjob.yaml). No credentials inside:
# the Claude key comes from the claude-readonly-credentials Secret at runtime,
# cluster access from the pod's ServiceAccount token.
#
# Build and push (see README, "Claude read-only access"):
#   docker build -t registry.example.com/platform/claude-readonly:1.0.0 kubernetes/claude-readonly/image
#   docker push registry.example.com/platform/claude-readonly:1.0.0
FROM node:22-slim

# Pin both when you build a release; "stable"/"latest" take the newest at build time
ARG KUBECTL_VERSION=stable
ARG CLAUDE_CODE_VERSION=latest

RUN set -eu; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl jq; \
    rm -rf /var/lib/apt/lists/*; \
    if [ "$KUBECTL_VERSION" = "stable" ]; then KUBECTL_VERSION=$(curl -fsSL https://dl.k8s.io/release/stable.txt); fi; \
    curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl"; \
    chmod +x /usr/local/bin/kubectl; \
    npm install -g "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}"; \
    npm cache clean --force; \
    kubectl version --client; \
    claude --version

# Image user "node" (uid 1000); HOME and /tmp are emptyDirs in the pod
USER node
ENV HOME=/home/node
WORKDIR /work

ENTRYPOINT ["claude"]
