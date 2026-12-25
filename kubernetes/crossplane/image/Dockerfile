# Mirror of the crossplane images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push crossplane
# Keep the tags in step with the chart version in argocd/apps/.
# The Proxmox provider is a Crossplane package, not a normal image: a docker build
# drops its package annotations. Copy it as is with skopeo or crane instead.

FROM xpkg.crossplane.io/crossplane/crossplane:v2.5.0 AS crossplane
