#!/bin/bash

#############################################
# Script para Deshabilitar por Completo nftables
# Proyecto SD - Arquitectura de Seguridad
#############################################

# Colores
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${BOLD}${MAGENTA}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║         🔓  DESHABILITANDO FIREWALL DE SEGURIDAD         ║
║               Proyecto SD - nftables                     ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# ================================
# 1. Verificar permisos de root
# ================================
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}✗ Error: Este script debe ejecutarse como root${NC}"
    echo -e "${YELLOW}  Usa: sudo ./disable-firewall.sh${NC}"
    exit 1
fi

echo -e "${CYAN}Desactivando firewall...${NC}"

# ================================
# 2. Vaciar reglas activas
# ================================
echo -e "  ${YELLOW}• Limpiando reglas activas...${NC}"
nft flush ruleset
echo -e "  ${GREEN}✓ Reglas eliminadas${NC}"

# ================================
# 3. Detener y deshabilitar nftables
# ================================
echo -e "  ${YELLOW}• Deteniendo servicio nftables...${NC}"
systemctl stop nftables 2>/dev/null

echo -e "  ${YELLOW}• Deshabilitando arranque automático...${NC}"
systemctl disable nftables 2>/dev/null

echo -e "  ${GREEN}✓ nftables detenido y deshabilitado${NC}"

# ================================
# 4. Borrar configuración
# ================================
if [ -f "/etc/nftables.conf" ]; then
    echo -e "  ${YELLOW}• Eliminando /etc/nftables.conf...${NC}"
    rm -f /etc/nftables.conf
    echo -e "  ${GREEN}✓ Archivo eliminado${NC}"
else
    echo -e "  ${CYAN}• No existe archivo /etc/nftables.conf, nada que borrar${NC}"
fi

# ================================
# 5. Mostrar estado final
# ================================
echo ""
echo -e "${BOLD}${CYAN}Estado final:${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"

echo -e "${YELLOW}Servicio nftables:${NC}"
systemctl is-enabled nftables &>/dev/null && \
    echo -e "  ${RED}✗ Aún habilitado${NC}" || \
    echo -e "  ${GREEN}✓ Deshabilitado${NC}"

systemctl is-active nftables &>/dev/null && \
    echo -e "  ${RED}✗ Aún activo${NC}" || \
    echo -e "  ${GREEN}✓ Detenido${NC}"

echo ""
echo -e "${YELLOW}Reglas activas:${NC}"
if nft list ruleset 2>/dev/null | grep -q "table"; then
    echo -e "  ${RED}✗ Todavía hay reglas${NC}"
else
    echo -e "  ${GREEN}✓ No hay reglas cargadas${NC}"
fi

echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}${BOLD}✓ FIREWALL COMPLETAMENTE DESHABILITADO${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""
