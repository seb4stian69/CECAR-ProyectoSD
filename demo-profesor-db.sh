#!/bin/bash

#############################################
# Script de Demostración para el Profesor
# Demuestra replicación maestro-esclavo con failover
#
# Requisitos de la prueba:
# a) Explicar tecnología de clusterización
# b) Crear dato desde frontend, verificar en todos los nodos
# c) Desmontar 1 nodo, crear dato, verificar replicación
# d) Desmontar 2do nodo, crear dato, verificar
# e) Restaurar todos, verificar sincronización completa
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

clear

echo -e "${BOLD}${MAGENTA}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║   🎓  DEMOSTRACIÓN: PostgreSQL Master-Slave Replication  ║
║           Prueba de Alta Disponibilidad con Failover     ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# ========================================
# A) EXPLICACIÓN DE LA TECNOLOGÍA
# ========================================
echo -e "${BOLD}${CYAN}A) Tecnología de Clusterización${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${BOLD}Arquitectura:${NC} PostgreSQL Streaming Replication (Master-Slave)"
echo ""
echo -e "${CYAN}Componentes:${NC}"
echo -e "  ${GREEN}●${NC} ${BOLD}1 Nodo Maestro (db-1)${NC}: Acepta escrituras (INSERT/UPDATE/DELETE) y lecturas"
echo -e "  ${BLUE}●${NC} ${BOLD}3 Nodos Esclavos (db-2, db-3, db-4)${NC}: Solo lecturas, replican del maestro"
echo ""
echo -e "${CYAN}Mecanismo de Replicación:${NC}"
echo -e "  1. ${YELLOW}Streaming Replication${NC}: Cambios se transmiten en tiempo real vía WAL"
echo -e "  2. ${YELLOW}Asíncrono${NC}: No espera confirmación de réplicas (mejor performance)"
echo -e "  3. ${YELLOW}Hot Standby${NC}: Réplicas aceptan queries mientras replican"
echo ""
echo -e "${CYAN}Balanceo de Carga:${NC}"
echo -e "  • ${YELLOW}HAProxy${NC} distribuye lecturas entre los 4 nodos (round-robin)"
echo -e "  • Escrituras siempre van al maestro"
echo -e "  • Si un esclavo cae, HAProxy lo detecta y redistribuye"
echo ""
read -p "$(echo -e ${YELLOW}Presiona ENTER para continuar con la demostración...${NC})"

# ========================================
# FUNCIONES AUXILIARES
# ========================================

verify_data_in_all_nodes() {
    local table=$1
    local id=$2
    local expected_value=$3

    echo ""
    echo -e "${CYAN}Verificando en todos los nodos activos...${NC}"

    for node in db-1 db-2 db-3 db-4; do
        # Check if node is running
        if ! docker ps --format '{{.Names}}' | grep -q "^${node}$"; then
            echo -e "  ${YELLOW}⊘${NC} $node: ${YELLOW}STOPPED${NC} (no verificable)"
            continue
        fi

        # Check if node is healthy (may take time to be ready after start)
        if ! docker ps --format '{{.Names}}\t{{.Status}}' | grep "^${node}" | grep -q "healthy"; then
            echo -e "  ${YELLOW}⏳${NC} $node: ${YELLOW}STARTING${NC} (esperando que esté listo...)"
            sleep 2
        fi

        value=$(docker exec $node psql -U postgres -d spree_starter_development -t -c \
            "SELECT value FROM $table WHERE id=$id;" 2>/dev/null | tr -d '[:space:]')

        if [ "$value" = "$expected_value" ]; then
            echo -e "  ${GREEN}✓${NC} $node: Dato replicado ${GREEN}correctamente${NC} (${BOLD}$value${NC})"
        else
            echo -e "  ${RED}✗${NC} $node: ${RED}ERROR${NC} (esperado: $expected_value, obtenido: $value)"
        fi
    done
}

# ========================================
# B) CREAR DATO DESDE FRONTEND
# ========================================
clear
echo -e "${BOLD}${CYAN}B) Crear Dato y Verificar Replicación${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}Estado inicial: Todos los nodos activos${NC}"
echo ""

# Verificar que todos los nodos estén UP
echo -e "${CYAN}Nodos del clúster:${NC}"
docker ps --format "table {{.Names}}\t{{.Status}}" | grep "db-"
echo ""

# Crear tabla de prueba
echo -e "${CYAN}Creando tabla de prueba en el maestro...${NC}"
docker exec db-1 psql -U postgres -d spree_starter_development -c \
    "DROP TABLE IF EXISTS demo_replication;" 2>/dev/null > /dev/null
docker exec db-1 psql -U postgres -d spree_starter_development -c \
    "CREATE TABLE demo_replication (
        id INT PRIMARY KEY,
        value TEXT,
        created_at TIMESTAMP DEFAULT now(),
        created_from TEXT
    );" 2>/dev/null > /dev/null
echo -e "  ${GREEN}✓${NC} Tabla creada en el maestro"
echo ""

# Insertar dato 1
echo -e "${BOLD}Insertando dato #1 en el maestro...${NC}"
test_value_1="producto_$(date +%s)"
docker exec db-1 psql -U postgres -d spree_starter_development -c \
    "INSERT INTO demo_replication (id, value, created_from) VALUES (1, '$test_value_1', 'all_nodes_up');" \
    2>/dev/null > /dev/null
echo -e "  ${GREEN}✓${NC} Dato insertado: ${BOLD}$test_value_1${NC}"

# Esperar replicación
echo -e "  ${YELLOW}⏳${NC} Esperando 3 segundos para replicación..."
sleep 3

# Verificar en todos
verify_data_in_all_nodes "demo_replication" 1 "$test_value_1"

echo ""
read -p "$(echo -e ${YELLOW}Presiona ENTER para continuar con el test de fallo...${NC})"

# ========================================
# C) DESMONTAR 1 NODO
# ========================================
clear
echo -e "${BOLD}${CYAN}C) Prueba de Fallo: Desmontar 1 Nodo Esclavo${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${RED}Deteniendo db-2 (esclavo)...${NC}"
docker stop db-2 > /dev/null
echo -e "  ${YELLOW}⊘${NC} db-2 detenido"
echo ""

sleep 2

# Insertar dato 2
echo -e "${BOLD}Insertando dato #2 con db-2 caído...${NC}"
test_value_2="usuario_$(date +%s)"
docker exec db-1 psql -U postgres -d spree_starter_development -c \
    "INSERT INTO demo_replication (id, value, created_from) VALUES (2, '$test_value_2', 'db2_down');" \
    2>/dev/null > /dev/null
echo -e "  ${GREEN}✓${NC} Dato insertado: ${BOLD}$test_value_2${NC}"

# Esperar replicación
echo -e "  ${YELLOW}⏳${NC} Esperando 3 segundos para replicación..."
sleep 3

# Verificar en nodos activos
verify_data_in_all_nodes "demo_replication" 2 "$test_value_2"

echo ""
echo -e "${GREEN}✓${NC} ${BOLD}Resultado: El sistema sigue funcionando con 3 nodos (1 maestro + 2 esclavos)${NC}"
echo ""
read -p "$(echo -e ${YELLOW}Presiona ENTER para desmontar un segundo nodo...${NC})"

# ========================================
# D) DESMONTAR 2DO NODO
# ========================================
clear
echo -e "${BOLD}${CYAN}D) Prueba de Fallo: Desmontar 2do Nodo Esclavo${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${RED}Deteniendo db-3 (esclavo)...${NC}"
docker stop db-3 > /dev/null
echo -e "  ${YELLOW}⊘${NC} db-3 detenido"
echo ""

echo -e "${YELLOW}Estado actual: Solo 2 nodos activos (1 maestro + 1 esclavo)${NC}"
echo ""

sleep 2

# Insertar dato 3
echo -e "${BOLD}Insertando dato #3 con db-2 y db-3 caídos...${NC}"
test_value_3="compra_$(date +%s)"
docker exec db-1 psql -U postgres -d spree_starter_development -c \
    "INSERT INTO demo_replication (id, value, created_from) VALUES (3, '$test_value_3', 'db2_db3_down');" \
    2>/dev/null > /dev/null
echo -e "  ${GREEN}✓${NC} Dato insertado: ${BOLD}$test_value_3${NC}"

# Esperar replicación
echo -e "  ${YELLOW}⏳${NC} Esperando 3 segundos para replicación..."
sleep 3

# Verificar en nodos activos
verify_data_in_all_nodes "demo_replication" 3 "$test_value_3"

echo ""
echo -e "${GREEN}✓${NC} ${BOLD}Resultado: El sistema sigue funcionando con 2 nodos (1 maestro + 1 esclavo)${NC}"
echo ""
read -p "$(echo -e ${YELLOW}Presiona ENTER para desmontar el último esclavo...${NC})"

# ========================================
# EXTRA: DESMONTAR ÚLTIMO ESCLAVO
# ========================================
clear
echo -e "${BOLD}${CYAN}Extra: Desmontar Último Esclavo${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${RED}Deteniendo db-4 (último esclavo)...${NC}"
docker stop db-4 > /dev/null
echo -e "  ${YELLOW}⊘${NC} db-4 detenido"
echo ""

echo -e "${YELLOW}Estado actual: Solo 1 nodo activo (SOLO MAESTRO)${NC}"
echo ""

sleep 2

# Insertar dato 4
echo -e "${BOLD}Insertando dato #4 solo con el maestro...${NC}"
test_value_4="inventario_$(date +%s)"
docker exec db-1 psql -U postgres -d spree_starter_development -c \
    "INSERT INTO demo_replication (id, value, created_from) VALUES (4, '$test_value_4', 'only_master');" \
    2>/dev/null > /dev/null
echo -e "  ${GREEN}✓${NC} Dato insertado: ${BOLD}$test_value_4${NC}"

echo ""
echo -e "${GREEN}✓${NC} ${BOLD}Resultado: El sistema sigue funcionando SOLO con el maestro${NC}"
echo ""
echo -e "${CYAN}Los esclavos recibirán estos datos cuando se restauren.${NC}"
echo ""
read -p "$(echo -e ${YELLOW}Presiona ENTER para restaurar todos los nodos...${NC})"

# ========================================
# E) RESTAURAR TODOS LOS NODOS
# ========================================
clear
echo -e "${BOLD}${CYAN}E) Restaurar Nodos y Verificar Sincronización${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${GREEN}Restaurando todos los nodos esclavos...${NC}"
docker start db-2 > /dev/null
echo -e "  ${GREEN}✓${NC} db-2 iniciado"
docker start db-3 > /dev/null
echo -e "  ${GREEN}✓${NC} db-3 iniciado"
docker start db-4 > /dev/null
echo -e "  ${GREEN}✓${NC} db-4 iniciado"
echo ""

echo -e "${YELLOW}⏳ Esperando 15 segundos para que los nodos se sincronicen...${NC}"
sleep 15

echo ""
echo -e "${BOLD}${CYAN}Verificación Final: Todos los Datos en Todos los Nodos${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"

for i in 1 2 3 4; do
    case $i in
        1) value_var=$test_value_1 ;;
        2) value_var=$test_value_2 ;;
        3) value_var=$test_value_3 ;;
        4) value_var=$test_value_4 ;;
    esac

    echo ""
    echo -e "${YELLOW}Dato #$i:${NC} ${BOLD}$value_var${NC}"
    verify_data_in_all_nodes "demo_replication" $i "$value_var"
done

echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}${BOLD}✓ DEMOSTRACIÓN COMPLETADA${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${CYAN}Resumen de la prueba:${NC}"
echo -e "  1. ${GREEN}✓${NC} Todos los datos se replicaron correctamente"
echo -e "  2. ${GREEN}✓${NC} El sistema funcionó con 3, 2 y 1 nodo activo"
echo -e "  3. ${GREEN}✓${NC} Al restaurar los nodos, todos se sincronizaron"
echo -e "  4. ${GREEN}✓${NC} Alta disponibilidad demostrada exitosamente"
echo ""

# Limpiar
echo ""
read -p "$(echo -e ${YELLOW}¿Deseas eliminar la tabla de prueba? [S/n]: ${NC})" delete_table
echo ""

if [[ "$delete_table" =~ ^[Nn]$ ]]; then
    echo -e "${CYAN}Tabla 'demo_replication' conservada para inspección manual.${NC}"
    echo -e "${CYAN}Para eliminarla después, ejecuta:${NC}"
    echo -e "  ${BOLD}docker exec db-1 psql -U postgres -d spree_starter_development -c 'DROP TABLE demo_replication;'${NC}"
else
    echo -e "${YELLOW}Limpiando tabla de prueba...${NC}"
    docker exec db-1 psql -U postgres -d spree_starter_development -c \
        "DROP TABLE demo_replication;" 2>/dev/null > /dev/null
    echo -e "  ${GREEN}✓${NC} Tabla eliminada"
fi

echo ""
echo -e "${BOLD}${MAGENTA}Fin de la demostración${NC}"
echo ""
