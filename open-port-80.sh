#!/bin/bash

#############################################
# Script para Abrir Puerto 80
# Redirige puerto 80 → 8080 (frontend)
#############################################

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${BOLD}${CYAN}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║           🔓  ABRIENDO PUERTO 80 → 8080                  ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# ========================================
# 1. Verificar permisos de root
# ========================================
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}✗ Error: Este script debe ejecutarse con permisos de root${NC}"
    echo -e "${YELLOW}  Usa: sudo ./open-port-80.sh${NC}"
    exit 1
fi

# ========================================
# 2. Verificar que nftables tenga reglas cargadas
# ========================================
if ! nft list tables 2>/dev/null | grep -q "table"; then
    echo -e "${RED}✗ Error: nftables no tiene reglas cargadas${NC}"
    echo -e "${YELLOW}  Ejecuta primero: sudo ./enable-firewall.sh${NC}"
    exit 1
fi

# ========================================
# 3. Verificar si la regla ya existe
# ========================================
if nft list table ip nat | grep -q "tcp dport 80 dnat to :8080"; then
    echo -e "${YELLOW}⚠${NC}  El puerto 80 ya está abierto"
    echo ""
    echo -e "${CYAN}Estado actual:${NC}"
    echo -e "  ${GREEN}✓${NC} Puerto 80 → 8080 (frontend) habilitado"
    echo ""
    exit 0
fi

# ========================================
# 4. Agregar regla de DNAT
# ========================================
echo -e "${CYAN}Agregando regla de redirección...${NC}"

nft add rule ip nat prerouting tcp dport 80 dnat to :8080

if [ $? -eq 0 ]; then
    echo -e "  ${GREEN}✓${NC} Regla agregada correctamente"
else
    echo -e "  ${RED}✗${NC} Error al agregar regla"
    exit 1
fi

# ========================================
# 5. Agregar regla en INPUT para permitir puerto 80
# ========================================
echo -e "${CYAN}Permitiendo puerto 80 en INPUT...${NC}"

# Verificar si la IP está en el conjunto allowed_ips
nft add rule inet filter input ip saddr @allowed_ips tcp dport 80 accept

if [ $? -eq 0 ]; then
    echo -e "  ${GREEN}✓${NC} Puerto 80 permitido en INPUT"
else
    echo -e "  ${RED}✗${NC} Error al permitir puerto 80"
    exit 1
fi

# ========================================
# 6. Verificar configuración
# ========================================
echo ""
echo -e "${BOLD}${CYAN}Verificación:${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"

# Mostrar regla de NAT
echo ""
echo -e "${YELLOW}Regla de redirección (NAT):${NC}"
nft list chain ip nat prerouting | grep "tcp dport 80"

# Mostrar regla de INPUT
echo ""
echo -e "${YELLOW}Regla de entrada (INPUT):${NC}"
nft list chain inet filter input | grep "tcp dport 80"

echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}${BOLD}✓ PUERTO 80 ABIERTO CORRECTAMENTE${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${CYAN}Acceso al frontend:${NC}"
echo -e "  Desde IP autorizada (192.168.1.10):"
echo -e "    ${YELLOW}http://<servidor-ip>:80${NC} → redirige a frontend en puerto 8080"
echo ""

echo -e "${CYAN}Para cerrar el puerto 80:${NC}"
echo -e "  ${YELLOW}sudo ./close-port-80.sh${NC}"
echo ""
