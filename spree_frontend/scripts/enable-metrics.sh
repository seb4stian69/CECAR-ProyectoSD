#!/bin/bash

echo "📊 Enabling Metrics Server in Minikube..."

# Enable metrics-server addon
minikube addons enable metrics-server

if [ $? -eq 0 ]; then
    echo "✅ Metrics server enabled!"
    echo ""
    echo "⏳ Waiting for metrics-server to be ready..."
    sleep 10

    # Wait for metrics to be available
    echo "🔄 Checking metrics availability..."
    for i in {1..30}; do
        if kubectl top nodes &> /dev/null; then
            echo "✅ Metrics are now available!"
            echo ""
            kubectl top nodes
            echo ""
            kubectl top pods 2>/dev/null || echo "No pods running yet"
            exit 0
        fi
        echo "  Waiting... ($i/30)"
        sleep 2
    done

    echo "⚠️  Metrics server is enabled but metrics not yet available"
    echo "   This may take a few more minutes"
else
    echo "❌ Failed to enable metrics server"
    exit 1
fi
