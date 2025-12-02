#!/bin/bash

#############################################
# Script para Habilitar el Firewall nftables
# Proyecto SD - Arquitectura de Seguridad
#############################################

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${BOLD}${MAGENTA}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║         🔒  HABILITANDO FIREWALL DE SEGURIDAD            ║
║              Proyecto SD - nftables                      ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# ========================================
# 1. Verificar permisos de root
# ========================================
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}✗ Error: Este script debe ejecutarse con permisos de root${NC}"
    echo -e "${YELLOW}  Usa: sudo ./enable-firewall.sh${NC}"
    exit 1
fi

echo -e "${CYAN}Verificando requisitos...${NC}"

# ========================================
# 2. Verificar que nftables esté instalado
# ========================================
if ! command -v nft &> /dev/null; then
    echo -e "${RED}✗ nftables no está instalado${NC}"
    echo -e "${YELLOW}  Instalando nftables...${NC}"
    pacman -S --noconfirm nftables
fi

echo -e "  ${GREEN}✓${NC} nftables instalado"

# ========================================
# 3. Verificar que el archivo de configuración existe
# ========================================
if [ ! -f "./nftables.conf" ]; then
    echo -e "${RED}✗ Error: No se encuentra el archivo nftables.conf${NC}"
    exit 1
fi

echo -e "  ${GREEN}✓${NC} Archivo de configuración encontrado"

# ========================================
# 4. Hacer backup de configuración anterior (si existe)
# ========================================
if systemctl is-active --quiet nftables; then
    echo -e "${YELLOW}Haciendo backup de configuración anterior...${NC}"
    nft list ruleset > /etc/nftables.backup.$(date +%Y%m%d_%H%M%S).conf
    echo -e "  ${GREEN}✓${NC} Backup creado"
fi

# ========================================
# 5. Copiar configuración a /etc/
# ========================================
echo -e "${CYAN}Instalando configuración...${NC}"
cp ./nftables.conf /etc/nftables.conf
chmod 644 /etc/nftables.conf
echo -e "  ${GREEN}✓${NC} Configuración copiada a /etc/nftables.conf"

# ========================================
# 6. Aplicar reglas
# ========================================
echo -e "${CYAN}Aplicando reglas de firewall...${NC}"
nft -f /etc/nftables.conf

if [ $? -eq 0 ]; then
    echo -e "  ${GREEN}✓${NC} Reglas aplicadas correctamente"
else
    echo -e "  ${RED}✗${NC} Error al aplicar reglas"
    exit 1
fi

# ========================================
# 7. Habilitar servicio nftables
# ========================================
echo -e "${CYAN}Habilitando servicio nftables...${NC}"
systemctl enable nftables
systemctl start nftables

if [ $? -eq 0 ]; then
    echo -e "  ${GREEN}✓${NC} Servicio nftables habilitado y en ejecución"
else
    echo -e "  ${RED}✗${NC} Error al habilitar servicio"
    exit 1
fi

# ========================================
# 8. Verificar estado
# ========================================
echo ""
echo -e "${BOLD}${CYAN}Estado del Firewall:${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"

systemctl status nftables --no-pager | head -5

echo ""
echo -e "${BOLD}${CYAN}Reglas Activas:${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Mostrar resumen de reglas
echo -e "${YELLOW}INPUT (tráfico entrante):${NC}"
echo -e "  ${GREEN}✓${NC} Loopback permitido"
echo -e "  ${GREEN}✓${NC} SSH (22) permitido desde cualquier IP"
echo -e "  ${GREEN}✓${NC} Puertos DMZ (8080, 3000, 5432, 8404-8406) permitidos solo desde 192.168.1.10"
echo -e "  ${GREEN}✓${NC} Tráfico de redes Docker internas permitido"
echo -e "  ${RED}✗${NC} Todo lo demás bloqueado"

echo ""
echo -e "${YELLOW}FORWARD (entre redes):${NC}"
echo -e "  ${GREEN}✓${NC} DMZ → Internal permitido (backend → database)"
echo -e "  ${GREEN}✓${NC} Internal → DMZ solo para conexiones establecidas"
echo -e "  ${RED}✗${NC} Internal → DMZ nuevas conexiones bloqueadas"
echo -e "  ${GREEN}✓${NC} Tráfico dentro de la misma red permitido"

echo ""
echo -e "${YELLOW}NAT:${NC}"
echo -e "  ${BLUE}ℹ${NC}  Puerto 80 cerrado por defecto (usar ./open-port-80.sh para abrir)"
echo -e "  ${GREEN}✓${NC} Masquerade habilitado para DMZ"

echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}${BOLD}✓ FIREWALL HABILITADO CORRECTAMENTE${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${CYAN}Comandos útiles:${NC}"
echo -e "  Ver reglas:           ${YELLOW}sudo nft list ruleset${NC}"
echo -e "  Ver estado:           ${YELLOW}sudo systemctl status nftables${NC}"
echo -e "  Deshabilitar:         ${YELLOW}sudo systemctl stop nftables${NC}"
echo -e "  Abrir puerto 80:      ${YELLOW}sudo ./open-port-80.sh${NC}"
echo -e "  Cerrar puerto 80:     ${YELLOW}sudo ./close-port-80.sh${NC}"
echo ""
