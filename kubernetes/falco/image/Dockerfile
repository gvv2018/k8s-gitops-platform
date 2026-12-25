# Mirror of the falco images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push falco
# Keep the tags in step with the chart version in argocd/apps/.

FROM docker.io/falcosecurity/falco:0.45.2 AS falco
FROM docker.io/falcosecurity/falcoctl:0.14.3 AS falcoctl
FROM docker.io/falcosecurity/falcosidekick:2.35.1 AS falcosidekick
