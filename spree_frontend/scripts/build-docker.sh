#!/bin/bash

# Build Docker image for Spree Frontend
echo "🐳 Building Docker image for Spree Frontend..."

# Build the image
docker build -t spree-frontend:latest .

if [ $? -eq 0 ]; then
    echo "✅ Docker image built successfully!"
    echo "📦 Image: spree-frontend:latest"

    # Show image info
    docker images | grep spree-frontend
else
    echo "❌ Failed to build Docker image"
    exit 1
fi
