#!/bin/bash

#############################################
# Script de Verificación de Segmentación de Red
# Valida la arquitectura de 3 capas: Externa, DMZ, Interna
#############################################

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${BOLD}${CYAN}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║     Verificación de Segmentación de Red - 3 Capas        ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# ========================================
# 1. Verificar Redes Docker
# ========================================
echo -e "${BOLD}${CYAN}1️⃣  Verificación de Redes Docker${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Red Externa (acceso a internet - red por defecto de Docker)
echo -e "${CYAN}a) Red Externa (bridge - acceso a internet):${NC}"
EXTERNAL_NET=$(docker network ls --format '{{.Name}}' | grep -E '^bridge$')
if [ -n "$EXTERNAL_NET" ]; then
    echo -e "  ${GREEN}✓${NC} Red 'bridge' presente (red externa por defecto de Docker)"
    docker network inspect bridge --format '  Subnet: {{range .IPAM.Config}}{{.Subnet}}{{end}}'
else
    echo -e "  ${RED}✗${NC} Red bridge no encontrada"
fi
echo ""

# Red DMZ
echo -e "${CYAN}b) Red DMZ (dmz_net):${NC}"
DMZ_NET=$(docker network ls --format '{{.Name}}' | grep dmz_net)
if [ -n "$DMZ_NET" ]; then
    echo -e "  ${GREEN}✓${NC} Red DMZ presente: proyecto-sd_dmz_net"
    docker network inspect proyecto-sd_dmz_net --format '  Subnet: {{range .IPAM.Config}}{{.Subnet}}{{end}}'
    docker network inspect proyecto-sd_dmz_net --format '  Bridge: {{.Options.com.docker.network.bridge.name}}'
    docker network inspect proyecto-sd_dmz_net --format '  Internal: {{.Internal}}'
else
    echo -e "  ${RED}✗${NC} Red DMZ no encontrada"
fi
echo ""

# Red Interna
echo -e "${CYAN}c) Red Interna (internal_net):${NC}"
INTERNAL_NET=$(docker network ls --format '{{.Name}}' | grep internal_net)
if [ -n "$INTERNAL_NET" ]; then
    echo -e "  ${GREEN}✓${NC} Red Interna presente: proyecto-sd_internal_net"
    docker network inspect proyecto-sd_internal_net --format '  Subnet: {{range .IPAM.Config}}{{.Subnet}}{{end}}'
    docker network inspect proyecto-sd_internal_net --format '  Bridge: {{.Options.com.docker.network.bridge.name}}'
    INTERNAL=$(docker network inspect proyecto-sd_internal_net --format '{{.Internal}}')
    if [ "$INTERNAL" = "true" ]; then
        echo -e "  ${GREEN}✓${NC} Red marcada como INTERNAL (sin acceso a internet)"
    else
        echo -e "  ${RED}✗${NC} Red NO está marcada como internal"
    fi
else
    echo -e "  ${RED}✗${NC} Red Interna no encontrada"
fi
echo ""

# ========================================
# 2. Verificar Contenedores por Red
# ========================================
echo -e "${BOLD}${CYAN}2️⃣  Contenedores en cada Red${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${CYAN}Red DMZ (172.20.0.0/16):${NC}"
docker network inspect proyecto-sd_dmz_net --format '{{range $id, $container := .Containers}}  {{$container.Name}} - {{$container.IPv4Address}}
{{end}}' | sort
echo ""

echo -e "${CYAN}Red Interna (172.30.0.0/16):${NC}"
docker network inspect proyecto-sd_internal_net --format '{{range $id, $container := .Containers}}  {{$container.Name}} - {{$container.IPv4Address}}
{{end}}' | sort
echo ""

# ========================================
# 3. Verificar Conectividad Dual (Dual-NIC)
# ========================================
echo -e "${BOLD}${CYAN}3️⃣  Verificación de Conectividad Dual (Dual-NIC)${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${CYAN}Contenedores con interfaces en AMBAS redes:${NC}"
echo ""

# Backends
for backend in spree-backend-1 spree-backend-2 spree-backend-3; do
    if docker ps --format '{{.Names}}' | grep -q "^${backend}$"; then
        DMZ_IP=$(docker inspect $backend --format '{{.NetworkSettings.Networks.proyecto-sd_dmz_net.IPAddress}}')
        INTERNAL_IP=$(docker inspect $backend --format '{{.NetworkSettings.Networks.proyecto-sd_internal_net.IPAddress}}')

        if [ -n "$DMZ_IP" ] && [ -n "$INTERNAL_IP" ]; then
            echo -e "  ${GREEN}✓${NC} ${BOLD}${backend}${NC}"
            echo -e "      DMZ:      ${DMZ_IP}"
            echo -e "      Internal: ${INTERNAL_IP}"
        else
            echo -e "  ${RED}✗${NC} ${backend} - No tiene dual-NIC"
        fi
    fi
done
echo ""

# Load Balancer DB
if docker ps --format '{{.Names}}' | grep -q "^lb-db$"; then
    DMZ_IP=$(docker inspect lb-db --format '{{.NetworkSettings.Networks.proyecto-sd_dmz_net.IPAddress}}')
    INTERNAL_IP=$(docker inspect lb-db --format '{{.NetworkSettings.Networks.proyecto-sd_internal_net.IPAddress}}')

    if [ -n "$DMZ_IP" ] && [ -n "$INTERNAL_IP" ]; then
        echo -e "  ${GREEN}✓${NC} ${BOLD}lb-db${NC}"
        echo -e "      DMZ:      ${DMZ_IP}"
        echo -e "      Internal: ${INTERNAL_IP}"
    else
        echo -e "  ${RED}✗${NC} lb-db - No tiene dual-NIC"
    fi
fi
echo ""

# ========================================
# 4. Pruebas de Conectividad
# ========================================
echo -e "${BOLD}${CYAN}4️⃣  Pruebas de Conectividad entre Redes${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Test 1: Frontend → Backend (DMZ → DMZ) - DEBE FUNCIONAR
echo -e "${CYAN}a) Frontend → Backend (DMZ → DMZ):${NC}"
if docker exec frontend-1 curl -s -f -m 3 http://lb-backend:3000/ > /dev/null 2>&1; then
    echo -e "  ${GREEN}✓${NC} Frontend puede conectarse a Backend ${GREEN}(PERMITIDO)${NC}"
else
    echo -e "  ${RED}✗${NC} Frontend NO puede conectarse a Backend ${RED}(ERROR)${NC}"
fi
echo ""

# Test 2: Backend → Database (Internal → Internal via lb-db) - DEBE FUNCIONAR
echo -e "${CYAN}b) Backend → Database (DMZ → Internal vía lb-db):${NC}"
if docker exec spree-backend-1 nc -zv -w 3 lb-db 5432 > /dev/null 2>&1; then
    echo -e "  ${GREEN}✓${NC} Backend puede conectarse a Database ${GREEN}(PERMITIDO)${NC}"
else
    echo -e "  ${RED}✗${NC} Backend NO puede conectarse a Database ${RED}(ERROR)${NC}"
fi
echo ""

# Test 3: Frontend → Database (DMZ → Internal) - DEBE FALLAR
echo -e "${CYAN}c) Frontend → Database directa (DMZ → Internal):${NC}"
if timeout 3 docker exec frontend-1 nc -zv db-1 5432 > /dev/null 2>&1; then
    echo -e "  ${RED}✗${NC} Frontend PUEDE conectarse a Database ${RED}(INSEGURO - NO DEBERÍA)${NC}"
else
    echo -e "  ${GREEN}✓${NC} Frontend NO puede conectarse a Database ${GREEN}(BLOQUEADO - CORRECTO)${NC}"
fi
echo ""

# Test 4: Database → Internet (Internal → Externa) - DEBE FALLAR
echo -e "${CYAN}d) Database → Internet (Internal → Externa):${NC}"
if timeout 3 docker exec db-1 ping -c 1 8.8.8.8 > /dev/null 2>&1; then
    echo -e "  ${RED}✗${NC} Database PUEDE acceder a internet ${RED}(INSEGURO - NO DEBERÍA)${NC}"
else
    echo -e "  ${GREEN}✓${NC} Database NO puede acceder a internet ${GREEN}(AISLADA - CORRECTO)${NC}"
fi
echo ""

# Test 5: Database → Backend (Internal → DMZ nuevas conexiones) - DEBE FALLAR
echo -e "${CYAN}e) Database → Backend (Internal → DMZ):${NC}"
if timeout 3 docker exec db-1 nc -zv spree-backend-1 3000 > /dev/null 2>&1; then
    echo -e "  ${RED}✗${NC} Database PUEDE iniciar conexiones a Backend ${RED}(INSEGURO)${NC}"
else
    echo -e "  ${GREEN}✓${NC} Database NO puede iniciar conexiones a Backend ${GREEN}(BLOQUEADO - CORRECTO)${NC}"
fi
echo ""

# Test 6: Backend → Internet - DEBE FUNCIONAR (tienen acceso vía DMZ)
echo -e "${CYAN}f) Backend → Internet (DMZ → Externa):${NC}"
if timeout 3 docker exec spree-backend-1 ping -c 1 8.8.8.8 > /dev/null 2>&1; then
    echo -e "  ${GREEN}✓${NC} Backend puede acceder a internet ${GREEN}(PERMITIDO vía DMZ)${NC}"
else
    echo -e "  ${YELLOW}⚠${NC}  Backend NO puede acceder a internet ${YELLOW}(puede ser firewall del host)${NC}"
fi
echo ""

# ========================================
# 5. Resumen de Arquitectura
# ========================================
echo -e "${BOLD}${CYAN}5️⃣  Resumen de Arquitectura de 3 Capas${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

cat << "EOF"
┌─────────────────────────────────────────────────────────┐
│              RED EXTERNA (Internet)                      │
│              - Red bridge de Docker                      │
│              - Acceso a internet                         │
└──────────────────────┬──────────────────────────────────┘
                       │
                       │ (Firewall del host)
                       │
┌──────────────────────▼──────────────────────────────────┐
│              RED DMZ (172.20.0.0/16)                     │
│              - Frontend (3 nodos)                        │
│              - Backend (3 nodos) ◄─┐                     │
│              - Load Balancers      │ (Dual-NIC)          │
│              - Redis               │                     │
└──────────────────────┬──────────────┼──────────────────┘
                       │              │
                       │              │
┌──────────────────────▼──────────────▼──────────────────┐
│         RED INTERNA (172.30.0.0/16)                     │
│         - Database Master                               │
│         - Database Replicas (3)                         │
│         - AISLADA (internal: true)                      │
│         - SIN acceso a internet                         │
└─────────────────────────────────────────────────────────┘

Reglas de Conectividad:
  ✓ Frontend → Backend (DMZ → DMZ)
  ✓ Backend → Database (DMZ → Internal via dual-NIC)
  ✗ Frontend → Database (BLOQUEADO)
  ✗ Database → Internet (BLOQUEADO)
  ✗ Database → DMZ nuevas conexiones (BLOQUEADO)
EOF

echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}${BOLD}✓ Verificación de Segmentación de Red Completada${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${CYAN}Comandos útiles:${NC}"
echo -e "  ${YELLOW}# Inspeccionar red DMZ${NC}"
echo -e "  docker network inspect proyecto-sd_dmz_net"
echo ""
echo -e "  ${YELLOW}# Inspeccionar red Interna${NC}"
echo -e "  docker network inspect proyecto-sd_internal_net"
echo ""
echo -e "  ${YELLOW}# Ver todas las IPs de un contenedor${NC}"
echo -e "  docker inspect <contenedor> | grep IPAddress"
echo ""
