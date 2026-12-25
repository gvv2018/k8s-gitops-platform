#!/usr/bin/env bash
# Build the images in kubernetes/*/ and push them to our own registry.
#
#   scripts/build-images.sh --list                 show what would be built
#   scripts/build-images.sh [app...]               build only
#   scripts/build-images.sh --push [app...]        build and push
#   scripts/build-images.sh --push --force [app]   also overwrite existing tags
#
# app is a folder name in kubernetes/; without one, all apps are built.
# Run "docker login" for the registry first.
#
# Mirror Dockerfiles ("FROM <image> AS <stage>") keep the upstream path and tag:
#   quay.io/prometheus/prometheus:v1 -> $REGISTRY/prometheus/prometheus:v1
# Custom images name their target in a "# docker push <image>" comment.
set -euo pipefail

DEFAULT_REGISTRY=registry.example.com/platform
REGISTRY=${REGISTRY:-$DEFAULT_REGISTRY}
PLATFORM=${PLATFORM:-linux/amd64}
push=false force=false list=false apps=()

for arg in "$@"; do
  case $arg in
    --push) push=true ;;
    --force) force=true ;;
    --list) list=true ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $arg" >&2; exit 2 ;;
    *) apps+=("$arg") ;;
  esac
done

cd "$(dirname "$0")/.."
failed=()

# 0: tag exists, 1: it does not, 2: could not tell
tag_exists() {
  local out
  if out=$(docker manifest inspect "$1" 2>&1); then return 0; fi
  if grep -qiE 'no such manifest|manifest unknown|not found|name unknown' <<<"$out"; then return 1; fi
  echo "$out" >&2
  return 2
}

# build <dockerfile> <target image> [stage]
build() {
  local file=$1 image=$2 stage=${3:-} rc=0
  if $list; then echo "$file${stage:+ [$stage]} -> $image"; return; fi
  if $push && ! $force; then
    tag_exists "$image" || rc=$?
    if [ "$rc" = 0 ]; then echo "SKIP  $image (already in the registry)"; return; fi
    if [ "$rc" = 2 ]; then echo "FAIL  $image (cannot check the registry)" >&2; failed+=("$image"); return; fi
  fi
  echo "BUILD $image"
  if ! docker build --platform "$PLATFORM" ${stage:+--target "$stage"} -t "$image" -f "$file" "$(dirname "$file")" </dev/null; then
    failed+=("$image"); return
  fi
  if $push && ! docker push "$image" </dev/null; then failed+=("$image"); fi
}

process() {
  local file=$1 custom ref stage path
  custom=$(sed -nE 's/^#[[:space:]]+docker push ([^[:space:]]+).*/\1/p' "$file" | tr -d '\r')
  if [ -n "$custom" ]; then
    build "$file" "$REGISTRY/${custom#"$DEFAULT_REGISTRY"/}"
    return
  fi
  while read -r ref stage; do
    path=${ref%@*}                       # drop the digest
    build "$file" "$REGISTRY/${path#*/}" "$stage"
  done < <(sed -nE 's/^FROM ([^[:space:]]+) AS ([^[:space:]]+).*/\1 \2/p' "$file" | tr -d '\r')
}

if [ ${#apps[@]} -eq 0 ]; then
  for dir in kubernetes/*/; do apps+=("$(basename "$dir")"); done
fi

for app in "${apps[@]}"; do
  found=false
  for file in "kubernetes/$app"/{image,image-redis,config}/Dockerfile; do
    if [ -f "$file" ]; then found=true; process "$file"; fi
  done
  if ! $found; then echo "No Dockerfile for $app" >&2; failed+=("$app"); fi
done

if [ ${#failed[@]} -gt 0 ]; then
  printf 'FAILED: %s\n' "${failed[@]}" >&2
  exit 1
fi
