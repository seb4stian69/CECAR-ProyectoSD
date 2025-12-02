#!/bin/bash

echo "🧹 Cleaning up Kubernetes resources..."

# Delete all resources
kubectl delete -f k8s/hpa.yaml 2>/dev/null
kubectl delete -f k8s/service.yaml 2>/dev/null
kubectl delete -f k8s/deployment.yaml 2>/dev/null

echo ""
echo "✅ Cleanup complete!"
echo ""
echo "🔍 Remaining resources:"
kubectl get all
