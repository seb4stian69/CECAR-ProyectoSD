#!/bin/bash

echo "📊 Spree Frontend Kubernetes Status"
echo "===================================="
echo ""

# Cluster info
echo "🏢 Cluster Info:"
echo "================"
kubectl cluster-info
echo ""

# Nodes
echo "🖥️  Nodes:"
echo "=========="
kubectl get nodes -o wide
echo ""

# Deployments
echo "🚀 Deployments:"
echo "==============="
kubectl get deployments
echo ""

# Pods
echo "🔵 Pods:"
echo "========"
kubectl get pods -o wide
echo ""

# Services
echo "🌐 Services:"
echo "============"
kubectl get services
echo ""

# HPA
echo "📈 Horizontal Pod Autoscaler:"
echo "============================="
kubectl get hpa 2>/dev/null || echo "HPA not available (metrics-server may not be enabled)"
echo ""

# Pod details
echo "📋 Pod Resource Usage:"
echo "======================"
kubectl top pods 2>/dev/null || echo "Metrics not available (metrics-server may not be enabled)"
echo ""

# Node resource usage
echo "💻 Node Resource Usage:"
echo "======================="
kubectl top nodes 2>/dev/null || echo "Metrics not available (metrics-server may not be enabled)"
echo ""

# Access info
echo "🌍 Access Information:"
echo "======================"
MINIKUBE_IP=$(minikube ip 2>/dev/null)
if [ $? -eq 0 ]; then
    echo "NodePort URL: http://${MINIKUBE_IP}:30080"
    echo "Or run: minikube service spree-frontend"
else
    echo "Minikube is not running"
fi
