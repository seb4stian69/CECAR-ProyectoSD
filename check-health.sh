#!/bin/bash

# Script para verificar el estado de healthchecks de todos los servicios
# Parte de la arquitectura HA del proyecto-sd

echo "=========================================="
echo "🏥 Verificación de Estado de Servicios HA"
echo "=========================================="
echo ""

# Colores para output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Función para verificar estado de contenedor
check_container() {
    local name=$1
    local status=$(docker inspect --format='{{.State.Status}}' "$name" 2>/dev/null)
    local health=$(docker inspect --format='{{.State.Health.Status}}' "$name" 2>/dev/null)

    if [ -z "$status" ]; then
        echo -e "${RED}✗${NC} $name: NO EXISTE"
        return 1
    fi

    if [ "$status" != "running" ]; then
        echo -e "${RED}✗${NC} $name: $status"
        return 1
    fi

    # Si tiene healthcheck
    if [ "$health" != "<no value>" ] && [ -n "$health" ]; then
        if [ "$health" = "healthy" ]; then
            echo -e "${GREEN}✓${NC} $name: running (healthy)"
        elif [ "$health" = "starting" ]; then
            echo -e "${YELLOW}⟳${NC} $name: running (starting...)"
        else
            echo -e "${RED}✗${NC} $name: running (unhealthy)"
        fi
    else
        echo -e "${GREEN}✓${NC} $name: running (no healthcheck)"
    fi
}

echo "📊 CAPA DE BASE DE DATOS"
echo "------------------------"
check_container "db-1"
check_container "db-2"
check_container "db-3"
check_container "lb-db"
echo ""

echo "🔧 CAPA DE BACKEND"
echo "------------------"
check_container "spree-backend-1"
check_container "spree-backend-2"
check_container "spree-backend-3"
check_container "lb-backend"
echo ""

echo "🌐 CAPA DE FRONTEND"
echo "-------------------"
check_container "frontend-1"
check_container "frontend-2"
check_container "frontend-3"
check_container "lb-frontend"
echo ""

echo "💾 SERVICIOS AUXILIARES"
echo "-----------------------"
check_container "redis"
echo ""

echo "=========================================="
echo "📈 PRUEBAS DE CONECTIVIDAD"
echo "=========================================="
echo ""

# Test endpoints
echo -n "Frontend (http://localhost:8080): "
http_code=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8080 2>/dev/null)
if [ "$http_code" = "200" ] || [ "$http_code" = "301" ] || [ "$http_code" = "302" ]; then
    echo -e "${GREEN}✓ OK${NC} ($http_code)"
else
    echo -e "${RED}✗ FAIL${NC} ($http_code)"
fi

echo -n "Backend API (http://localhost:3000): "
http_code=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3000 2>/dev/null)
if [ "$http_code" = "200" ] || [ "$http_code" = "401" ]; then
    echo -e "${GREEN}✓ OK${NC} ($http_code)"
else
    echo -e "${RED}✗ FAIL${NC} ($http_code)"
fi

echo -n "Database (localhost:5432): "
if timeout 2 bash -c 'cat < /dev/null > /dev/tcp/localhost/5432' 2>/dev/null; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAIL${NC}"
fi

echo ""
echo "=========================================="
echo "📊 ESTADÍSTICAS HAPROXY"
echo "=========================================="
echo ""
echo "→ DB Stats:       http://localhost:8404"
echo "→ Backend Stats:  http://localhost:8405"
echo "→ Frontend Stats: http://localhost:8406"
echo ""

# Resumen HAProxy
echo "Resumen de backends activos:"
echo "----------------------------"
for port in 8404 8405 8406; do
    case $port in
        8404) label="Database" ;;
        8405) label="Backend " ;;
        8406) label="Frontend" ;;
    esac

    up_count=$(curl -s http://localhost:$port 2>/dev/null | grep -c "active_up" || echo "0")
    echo "$label: $up_count nodos UP"
done

echo ""
echo "=========================================="
echo "✅ Verificación completada"
echo "=========================================="
