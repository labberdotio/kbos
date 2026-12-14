#!/usr/bin/env bash
set -ex

LOCAL_REGISTRY="${LOCAL_REGISTRY:-buildregistry.localdomain}"

# Docker tags only allow [a-zA-Z0-9._-]; replace anything else with '-'
GIT_BRNCH=$(git rev-parse --abbrev-ref HEAD | sed 's/[^A-Za-z0-9._-]/-/g')
GIT_SHA=$(git rev-parse HEAD | cut -c 1-8)

IMAGE="${LOCAL_REGISTRY}/kbos:${GIT_BRNCH}-${GIT_SHA}"
LATEST_IMAGE="${LOCAL_REGISTRY}/kbos:latest"

podman build -t $IMAGE -f Dockerfile.app.production .
podman push --tls-verify=false $IMAGE
podman tag $IMAGE $LATEST_IMAGE
podman push --tls-verify=false $LATEST_IMAGE
