#!/bin/bash

#############################################
# Script para Cerrar Puerto 80
# Elimina la redirección 80 → 8080
#############################################

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${BOLD}${RED}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║           🔒  CERRANDO PUERTO 80                         ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# ========================================
# 1. Verificar permisos de root
# ========================================
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}✗ Error: Este script debe ejecutarse con permisos de root${NC}"
    echo -e "${YELLOW}  Usa: sudo ./close-port-80.sh${NC}"
    exit 1
fi

# ========================================
# 2. Verificar que nftables tenga reglas cargadas
# ========================================
if ! nft list tables 2>/dev/null | grep -q "table"; then
    echo -e "${RED}✗ Error: nftables no tiene reglas cargadas${NC}"
    exit 1
fi

# ========================================
# 3. Verificar si la regla existe
# ========================================
if ! nft list table ip nat | grep -q "tcp dport 80 dnat to :8080"; then
    echo -e "${YELLOW}⚠${NC}  El puerto 80 ya está cerrado"
    echo ""
    echo -e "${CYAN}Estado actual:${NC}"
    echo -e "  ${RED}✗${NC} Puerto 80 no redirigido"
    echo ""
    exit 0
fi

# ========================================
# 4. Obtener handle de la regla NAT
# ========================================
echo -e "${CYAN}Buscando regla de redirección...${NC}"

# Obtener el handle de la regla de NAT
HANDLE=$(nft -a list chain ip nat prerouting | grep "tcp dport 80 dnat to :8080" | grep -o "handle [0-9]*" | awk '{print $2}')

if [ -z "$HANDLE" ]; then
    echo -e "${RED}✗ No se pudo encontrar la regla${NC}"
    exit 1
fi

echo -e "  ${GREEN}✓${NC} Regla encontrada (handle: $HANDLE)"

# ========================================
# 5. Eliminar regla de NAT
# ========================================
echo -e "${CYAN}Eliminando regla de redirección...${NC}"

nft delete rule ip nat prerouting handle $HANDLE

if [ $? -eq 0 ]; then
    echo -e "  ${GREEN}✓${NC} Regla de redirección eliminada"
else
    echo -e "  ${RED}✗${NC} Error al eliminar regla de redirección"
    exit 1
fi

# ========================================
# 6. Eliminar regla de INPUT (si existe)
# ========================================
echo -e "${CYAN}Eliminando regla de INPUT...${NC}"

# Obtener handle de la regla de INPUT para puerto 80
INPUT_HANDLE=$(nft -a list chain inet filter input | grep "tcp dport 80 accept" | grep -o "handle [0-9]*" | awk '{print $2}')

if [ -n "$INPUT_HANDLE" ]; then
    nft delete rule inet filter input handle $INPUT_HANDLE
    if [ $? -eq 0 ]; then
        echo -e "  ${GREEN}✓${NC} Regla de INPUT eliminada"
    else
        echo -e "  ${YELLOW}⚠${NC}  No se pudo eliminar regla de INPUT (puede no existir)"
    fi
else
    echo -e "  ${YELLOW}⚠${NC}  No se encontró regla de INPUT para puerto 80"
fi

# ========================================
# 7. Verificar
# ========================================
echo ""
echo -e "${BOLD}${CYAN}Verificación:${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"

# Verificar que no existe la regla
if nft list table ip nat | grep -q "tcp dport 80"; then
    echo -e "  ${RED}✗${NC} La regla todavía existe"
else
    echo -e "  ${GREEN}✓${NC} Regla de redirección eliminada correctamente"
fi

echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}${BOLD}✓ PUERTO 80 CERRADO CORRECTAMENTE${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${CYAN}Estado actual:${NC}"
echo -e "  ${RED}✗${NC} Puerto 80 cerrado"
echo -e "  ${GREEN}✓${NC} Acceso solo a través de puerto 8080"
echo ""

echo -e "${CYAN}Para abrir el puerto 80 nuevamente:${NC}"
echo -e "  ${YELLOW}sudo ./open-port-80.sh${NC}"
echo ""
