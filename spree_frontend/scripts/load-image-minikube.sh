#!/bin/bash

echo "📦 Loading Docker image to Minikube..."

# Build the image first
./scripts/build-docker.sh

if [ $? -ne 0 ]; then
    echo "❌ Failed to build image"
    exit 1
fi

# Load image to Minikube
echo "⬆️  Loading image to Minikube..."
minikube image load spree-frontend:latest

if [ $? -eq 0 ]; then
    echo "✅ Image loaded successfully to Minikube!"

    # Verify image is loaded
    echo ""
    echo "🔍 Verifying image in Minikube:"
    minikube image ls | grep spree-frontend
else
    echo "❌ Failed to load image to Minikube"
    exit 1
fi
