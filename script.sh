#!/bin/bash
# Build and push Docker images to a registry (Linux/K3s variant of build-images.ps1)
# Usage: DOCKER_USER=<your-dockerhub-user> ./script.sh [with-newrelic|without-newrelic]
# Note: if you push to Docker Hub, change the image names in the deployment repo manifests
#       from "newrelic-demo/<service>:<tag>" to "$DOCKER_USER/<service>:<tag>".

set -euo pipefail

DOCKER_USER="${DOCKER_USER:?Set DOCKER_USER to your Docker Hub username}"
MODE="${1:-without-newrelic}"

if [[ "$MODE" == "with-newrelic" ]]; then
  DOCKERFILE_NAME="Dockerfile-with-NewRelic"
  TAG="withnewrelic"
else
  DOCKERFILE_NAME="Dockerfile"
  TAG="withoutnewrelic"
fi

services=("dotnet" "react-crud-app" "python")

for service in "${services[@]}"; do
  echo "=== Building $service using $DOCKERFILE_NAME ==="
  docker build -t "$DOCKER_USER/$service:$TAG" -f "$service/$DOCKERFILE_NAME" "$service"

  echo "=== Pushing $service ==="
  docker push "$DOCKER_USER/$service:$TAG"
done

echo "All images built and pushed successfully!"
