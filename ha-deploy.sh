#!/bin/bash

set -e

echo "🚀 Desplegando Arquitectura de Alta Disponibilidad"
echo "==================================================="
echo ""

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_step() {
    echo -e "${GREEN}➜${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Verificar que los archivos de configuración existan
if [ ! -f "docker-compose.ha.yml" ]; then
    echo "❌ Error: docker-compose.ha.yml no encontrado"
    exit 1
fi

# Construir imágenes
print_step "Construyendo imágenes Docker..."
docker-compose -f docker-compose.ha.yml build

# Levantar servicios
print_step "Iniciando servicios..."
docker-compose -f docker-compose.ha.yml up -d

# Esperar a que los servicios estén listos
print_step "Esperando que los servicios estén listos..."
sleep 10

# Verificar estado
print_step "Estado de los contenedores:"
docker-compose -f docker-compose.ha.yml ps

echo ""
echo "==================================================="
print_step "✅ Despliegue completado!"
echo "==================================================="
echo ""

print_info "ARQUITECTURA DESPLEGADA:"
echo ""
echo "  📊 Base de Datos (PostgreSQL)"
echo "     - db-1, db-2, db-3"
echo "     - Load Balancer: lb-db"
echo "     - Puerto: 5432"
echo "     - Stats: http://localhost:8404"
echo ""
echo "  ⚙️  Backend (Spree Rails API)"
echo "     - spree-backend-1, spree-backend-2, spree-backend-3"
echo "     - Load Balancer: lb-backend"
echo "     - Puerto: 3000"
echo "     - Stats: http://localhost:8405"
echo ""
echo "  🎨 Frontend (Angular)"
echo "     - frontend-1, frontend-2, frontend-3"
echo "     - Load Balancer: lb-frontend"
echo "     - Puerto: 8080"
echo "     - Stats: http://localhost:8406"
echo ""

print_info "ACCESO A LA APLICACIÓN:"
echo "  🌐 Frontend: http://localhost:8080"
echo "  🔌 Backend API: http://localhost:3000"
echo "  💾 Database: localhost:5432"
echo ""

print_info "ESTADÍSTICAS HAProxy:"
echo "  📈 DB Stats: http://localhost:8404"
echo "  📈 Backend Stats: http://localhost:8405"
echo "  📈 Frontend Stats: http://localhost:8406"
echo ""

print_info "COMANDOS ÚTILES:"
echo "  Ver logs: docker-compose -f docker-compose.ha.yml logs -f [servicio]"
echo "  Detener todo: docker-compose -f docker-compose.ha.yml down"
echo "  Reiniciar: docker-compose -f docker-compose.ha.yml restart [servicio]"
echo "  Probar HA: ./ha-test.sh"
echo ""

print_info "CREDENCIALES:"
echo "  Email: spree@example.com"
echo "  Password: spree123"
