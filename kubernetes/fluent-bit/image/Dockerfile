# Mirror of the fluent-bit images into our own registry, one stage per image.
# Build and push: scripts/build-images.sh --push fluent-bit
# Keep the tags in step with the chart version in argocd/apps/.

FROM cr.fluentbit.io/fluent/fluent-bit:5.2.2 AS fluent-bit
