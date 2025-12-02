#!/bin/bash

echo "🚀 Setting up Minikube cluster for Spree Frontend"
echo "=================================================="

# Check if minikube is installed
if ! command -v minikube &> /dev/null; then
    echo "❌ Minikube is not installed. Please install it first."
    echo "Visit: https://minikube.sigs.k8s.io/docs/start/"
    exit 1
fi

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl is not installed. Please install it first."
    exit 1
fi

# Stop existing cluster if running
echo "🛑 Stopping existing Minikube cluster (if any)..."
minikube stop 2>/dev/null

# Delete existing cluster if exists
echo "🗑️  Deleting existing Minikube cluster (if any)..."
minikube delete 2>/dev/null

# Start Minikube with 1 master + 3 workers = 4 nodes total
echo "🎯 Starting Minikube cluster..."
echo "Configuration: 1 Master + 3 Workers"

minikube start \
  --nodes=4 \
  --cpus=2 \
  --memory=2048 \
  --driver=docker \
  --kubernetes-version=v1.28.0

if [ $? -ne 0 ]; then
    echo "❌ Failed to start Minikube"
    exit 1
fi

echo ""
echo "✅ Minikube cluster started successfully!"
echo ""

# Show cluster info
echo "📊 Cluster Information:"
echo "======================="
kubectl cluster-info

echo ""
echo "🔍 Node Status:"
echo "==============="
kubectl get nodes -o wide

echo ""
echo "🏷️  Labeling worker nodes..."
kubectl label node minikube-m02 node-role.kubernetes.io/worker=worker 2>/dev/null
kubectl label node minikube-m03 node-role.kubernetes.io/worker=worker 2>/dev/null
kubectl label node minikube-m04 node-role.kubernetes.io/worker=worker 2>/dev/null

echo ""
echo "🔍 Updated Node Status with Labels:"
kubectl get nodes --show-labels

echo ""
echo "✅ Minikube setup complete!"
echo ""
echo "📝 Next steps:"
echo "  1. Build Docker image: ./scripts/build-docker.sh"
echo "  2. Load image to Minikube: ./scripts/load-image-minikube.sh"
echo "  3. Deploy to Kubernetes: ./scripts/deploy-k8s.sh"
