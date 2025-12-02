#!/bin/bash

echo "=== Diagnóstico de Backends ==="
echo ""

echo "1. Estado de contenedores backend:"
docker ps --filter "name=spree-backend" --format "{{.Names}}: {{.Status}}" 2>&1 || echo "Error: necesitas permisos docker"
echo ""

echo "2. Test de conectividad a cada backend:"
for i in 1 2 3; do
    echo -n "  Backend-$i: "
    timeout 2 curl -s -o /dev/null -w "%{http_code}" http://spree-backend-$i:3000/ 2>/dev/null || echo "No accesible"
done
echo ""

echo "3. Logs recientes de backend-1 (últimas 50 líneas):"
docker logs --tail 50 spree-backend-1 2>&1 || echo "Error: necesitas permisos docker"
echo ""

echo "4. Estado del healthcheck de HAProxy:"
curl -s http://localhost:8405 | grep -A 5 "backend-" | head -20
echo ""

echo "=== Fin del diagnóstico ==="
