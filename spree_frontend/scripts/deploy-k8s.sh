#!/bin/bash

echo "🚀 Deploying Spree Frontend to Kubernetes..."
echo "=============================================="

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl is not installed"
    exit 1
fi

# Check if cluster is running
if ! kubectl cluster-info &> /dev/null; then
    echo "❌ Kubernetes cluster is not running"
    echo "💡 Run: ./scripts/setup-minikube.sh"
    exit 1
fi

# Apply Kubernetes manifests
echo "📝 Applying Kubernetes manifests..."

# Deploy the application
echo "  ➜ Deploying application..."
kubectl apply -f k8s/deployment.yaml

# Create service
echo "  ➜ Creating service..."
kubectl apply -f k8s/service.yaml

# Create HPA (optional, requires metrics-server)
echo "  ➜ Creating HPA..."
kubectl apply -f k8s/hpa.yaml 2>/dev/null || echo "  ⚠️  HPA creation failed (metrics-server may not be enabled)"

echo ""
echo "⏳ Waiting for deployment to be ready..."
kubectl rollout status deployment/spree-frontend --timeout=180s

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Deployment successful!"
    echo ""
    echo "📊 Deployment Status:"
    echo "===================="
    kubectl get deployments

    echo ""
    echo "🔍 Pods:"
    echo "========"
    kubectl get pods -o wide

    echo ""
    echo "🌐 Services:"
    echo "============"
    kubectl get services

    echo ""
    echo "📈 HPA Status:"
    echo "=============="
    kubectl get hpa 2>/dev/null || echo "HPA not available"

    echo ""
    echo "🌍 Access the application:"
    echo "=========================="
    echo "  NodePort: http://$(minikube ip):30080"
    echo "  Or run: minikube service spree-frontend"

else
    echo "❌ Deployment failed"
    echo ""
    echo "🔍 Pod status:"
    kubectl get pods
    echo ""
    echo "📋 Recent events:"
    kubectl get events --sort-by='.lastTimestamp' | tail -20
    exit 1
fi
