#!/bin/bash

# Script para iniciar el servidor DNS

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "============================================"
echo "   Iniciando Servidor DNS - Proyecto SD"
echo "============================================"
echo ""

# Navegar al directorio DNS
cd "$SCRIPT_DIR"

# Verificar que Docker esté corriendo
if ! docker info > /dev/null 2>&1; then
    echo "❌ Error: Docker no está corriendo"
    echo "   Por favor inicia Docker primero"
    exit 1
fi

# Detener contenedor anterior si existe
if docker ps -a | grep -q proyectosd-dns; then
    echo "📦 Deteniendo contenedor DNS anterior..."
    docker-compose down
    echo ""
fi

# Iniciar el servidor DNS
echo "🚀 Iniciando servidor DNS..."
docker-compose up -d

# Esperar a que el contenedor esté listo
echo ""
echo "⏳ Esperando a que el servidor DNS esté listo..."
sleep 3

# Verificar estado
if docker ps | grep -q proyectosd-dns; then
    echo ""
    echo "✅ Servidor DNS iniciado correctamente"
    echo ""
    echo "============================================"
    echo "   Información del Servidor DNS"
    echo "============================================"
    echo ""
    echo "📍 IP del Servidor DNS: 192.168.1.5"
    echo "🔌 Puerto: 53 (TCP/UDP)"
    echo "🌐 Zona: proyectosd.com"
    echo ""
    echo "Dominios disponibles:"
    echo "  • www.proyectosd.com        → 192.168.1.5 (Frontend)"
    echo "  • ecommerce.proyectosd.com  → www.proyectosd.com (alias)"
    echo "  • tienda.proyectosd.com     → www.proyectosd.com (alias)"
    echo ""
    echo "⚠️  IMPORTANTE: Para acceder sin puerto, ejecuta:"
    echo "    sudo /home/jose/Descargas/proyecto-sd/open-port-80.sh"
    echo ""
    echo "Luego podrás acceder con: http://www.proyectosd.com"
    echo ""
    echo "============================================"
    echo "   Configuración en Cliente Windows"
    echo "============================================"
    echo ""
    echo "1. Cambiar DNS del sistema a: 192.168.1.5"
    echo "   O"
    echo "2. Editar archivo hosts: C:\\Windows\\System32\\drivers\\etc\\hosts"
    echo "   Agregar: 192.168.1.5    www.proyectosd.com"
    echo ""
    echo "Luego ejecutar en CMD:"
    echo "  ipconfig /flushdns"
    echo "  nslookup www.proyectosd.com 192.168.1.5"
    echo ""
    echo "============================================"
    echo "   Pasos Finales"
    echo "============================================"
    echo ""
    echo "1. Configurar DNS en Windows (ver arriba)"
    echo ""
    echo "2. Abrir puerto 80 en el firewall:"
    echo "   sudo /home/jose/Descargas/proyecto-sd/open-port-80.sh"
    echo ""
    echo "3. Recargar firewall:"
    echo "   sudo nft -f /home/jose/Descargas/proyecto-sd/nftables.conf"
    echo ""
    echo "4. Acceder desde el navegador:"
    echo "   http://www.proyectosd.com"
    echo ""
    echo "Ver logs DNS:"
    echo "  docker logs -f proyectosd-dns"
    echo ""
else
    echo ""
    echo "❌ Error: El servidor DNS no pudo iniciar"
    echo ""
    echo "Ver logs para más detalles:"
    echo "  docker logs proyectosd-dns"
    echo ""
    exit 1
fi
