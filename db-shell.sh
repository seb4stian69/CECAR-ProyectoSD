#!/bin/bash

#############################################
# Script Interactivo de Acceso a Base de Datos
# Permite conectarse a cualquier nodo de DB y realizar queries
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
║     PostgreSQL Interactive Shell - DB Selector           ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# ========================================
# Mostrar opciones de bases de datos
# ========================================
echo -e "${CYAN}Bases de datos disponibles:${NC}"
echo ""
echo -e "  ${GREEN}1)${NC} db-1 ${YELLOW}(MASTER)${NC}   - ${BOLD}Escritura y Lectura${NC}"
echo -e "  ${BLUE}2)${NC} db-2 ${CYAN}(REPLICA)${NC}  - ${BOLD}Solo Lectura${NC}"
echo -e "  ${BLUE}3)${NC} db-3 ${CYAN}(REPLICA)${NC}  - ${BOLD}Solo Lectura${NC}"
echo -e "  ${BLUE}4)${NC} db-4 ${CYAN}(REPLICA)${NC}  - ${BOLD}Solo Lectura${NC}"
echo ""
echo -e "  ${MAGENTA}5)${NC} Ver estado de replicación"
echo -e "  ${MAGENTA}6)${NC} Test de escritura/lectura en todos los nodos"
echo -e "  ${RED}0)${NC} Salir"
echo ""

# ========================================
# Leer opción del usuario
# ========================================
read -p "$(echo -e ${CYAN}Selecciona una opción [1-6]:${NC} )" choice

case $choice in
    1)
        DB="db-1"
        ROLE="${YELLOW}MASTER${NC}"
        CAN_WRITE="✅ SÍ"
        ;;
    2)
        DB="db-2"
        ROLE="${CYAN}REPLICA${NC}"
        CAN_WRITE="❌ NO (solo lectura)"
        ;;
    3)
        DB="db-3"
        ROLE="${CYAN}REPLICA${NC}"
        CAN_WRITE="❌ NO (solo lectura)"
        ;;
    4)
        DB="db-4"
        ROLE="${CYAN}REPLICA${NC}"
        CAN_WRITE="❌ NO (solo lectura)"
        ;;
    5)
        # Mostrar estado de replicación
        echo ""
        echo -e "${BOLD}${CYAN}Estado de Replicación:${NC}"
        echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
        echo ""

        echo -e "${YELLOW}Master (db-1):${NC}"
        docker exec db-1 psql -U postgres -c "SELECT application_name, client_addr, state, sync_state FROM pg_stat_replication;" 2>/dev/null
        echo ""

        echo -e "${CYAN}Replicas:${NC}"
        for replica in db-2 db-3 db-4; do
            echo -e "${BOLD}$replica:${NC}"
            RECOVERY=$(docker exec $replica psql -U postgres -t -c "SELECT pg_is_in_recovery();" 2>/dev/null | xargs)
            if [ "$RECOVERY" = "t" ]; then
                echo -e "  Estado: ${GREEN}✓${NC} En modo STANDBY (réplica)"
                LAG=$(docker exec $replica psql -U postgres -t -c "SELECT COALESCE(EXTRACT(EPOCH FROM (now() - pg_last_xact_replay_timestamp()))::INT, 0);" 2>/dev/null | xargs)
                echo -e "  Lag: ${LAG}s"
            else
                echo -e "  Estado: ${RED}✗${NC} NO es réplica"
            fi
            echo ""
        done
        exit 0
        ;;
    6)
        # Test de escritura/lectura
        echo ""
        echo -e "${BOLD}${CYAN}Test de Escritura/Lectura en todos los nodos:${NC}"
        echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
        echo ""

        # Crear tabla de test en master
        TABLE_NAME="test_write_$(date +%s)"
        echo -e "${YELLOW}1. Intentando escribir en MASTER (db-1):${NC}"
        WRITE_RESULT=$(docker exec db-1 psql -U postgres -c "CREATE TABLE $TABLE_NAME (id SERIAL, data TEXT, created_at TIMESTAMP DEFAULT NOW());" 2>&1)
        if echo "$WRITE_RESULT" | grep -q "CREATE TABLE"; then
            echo -e "  ${GREEN}✓${NC} Escritura exitosa en MASTER"

            # Insertar datos
            docker exec db-1 psql -U postgres -c "INSERT INTO $TABLE_NAME (data) VALUES ('Test desde master');" > /dev/null 2>&1
            echo -e "  ${GREEN}✓${NC} Datos insertados: 'Test desde master'"
        else
            echo -e "  ${RED}✗${NC} Error al escribir en MASTER"
            echo "$WRITE_RESULT"
        fi
        echo ""

        # Intentar escribir en réplicas (debe fallar)
        for replica in db-2 db-3 db-4; do
            echo -e "${CYAN}2. Intentando escribir en REPLICA ($replica):${NC}"
            WRITE_RESULT=$(docker exec $replica psql -U postgres -c "INSERT INTO $TABLE_NAME (data) VALUES ('Test desde replica');" 2>&1)
            if echo "$WRITE_RESULT" | grep -q "read-only"; then
                echo -e "  ${GREEN}✓${NC} Escritura bloqueada correctamente (read-only)"
            elif echo "$WRITE_RESULT" | grep -q "INSERT"; then
                echo -e "  ${RED}✗${NC} ERROR: Replica permitió escritura (INSEGURO)"
            else
                echo -e "  ${YELLOW}⚠${NC}  Otro error: $WRITE_RESULT"
            fi
            echo ""
        done

        # Leer desde réplicas
        echo -e "${CYAN}3. Esperando replicación (3 segundos)...${NC}"
        sleep 3
        echo ""

        for replica in db-2 db-3 db-4; do
            echo -e "${CYAN}4. Leyendo desde REPLICA ($replica):${NC}"
            READ_RESULT=$(docker exec $replica psql -U postgres -t -c "SELECT COUNT(*) FROM $TABLE_NAME;" 2>&1 | xargs)
            if [ "$READ_RESULT" = "1" ]; then
                echo -e "  ${GREEN}✓${NC} Lectura exitosa - Datos replicados correctamente"
                DATA=$(docker exec $replica psql -U postgres -t -c "SELECT data FROM $TABLE_NAME LIMIT 1;" 2>&1 | xargs)
                echo -e "  ${GREEN}✓${NC} Dato: '$DATA'"
            else
                echo -e "  ${RED}✗${NC} Error al leer o datos no replicados"
            fi
            echo ""
        done

        # Limpiar tabla de test
        echo -e "${YELLOW}5. Limpiando tabla de test...${NC}"
        docker exec db-1 psql -U postgres -c "DROP TABLE $TABLE_NAME;" > /dev/null 2>&1
        echo -e "  ${GREEN}✓${NC} Tabla eliminada"
        echo ""

        echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
        echo -e "${GREEN}${BOLD}✓ Test completado${NC}"
        echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
        exit 0
        ;;
    0)
        echo -e "${YELLOW}Saliendo...${NC}"
        exit 0
        ;;
    *)
        echo -e "${RED}✗ Opción inválida${NC}"
        exit 1
        ;;
esac

# ========================================
# Conectar a la base de datos seleccionada
# ========================================
echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}Conectando a: ${GREEN}${DB}${NC} ${ROLE}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Verificar si el contenedor está corriendo
if ! docker ps --format '{{.Names}}' | grep -q "^${DB}$"; then
    echo -e "${RED}✗ Error: Contenedor ${DB} no está corriendo${NC}"
    exit 1
fi

# Mostrar información del nodo
echo -e "${CYAN}Información del nodo:${NC}"
echo -e "  Contenedor: ${BOLD}${DB}${NC}"
echo -e "  Rol: ${ROLE}"
echo -e "  Puede escribir: ${CAN_WRITE}"

# Verificar si es master o replica
IS_RECOVERY=$(docker exec $DB psql -U postgres -t -c "SELECT pg_is_in_recovery();" 2>/dev/null | xargs)
if [ "$IS_RECOVERY" = "t" ]; then
    echo -e "  Estado: ${CYAN}STANDBY${NC} (réplica en modo recuperación)"
else
    echo -e "  Estado: ${YELLOW}PRIMARY${NC} (maestro activo)"
fi

echo ""
echo -e "${CYAN}Comandos SQL útiles:${NC}"
echo -e "  ${YELLOW}Listar tablas:${NC}         \\dt"
echo -e "  ${YELLOW}Describir tabla:${NC}       \\d nombre_tabla"
echo -e "  ${YELLOW}Listar bases de datos:${NC} \\l"
echo -e "  ${YELLOW}Salir:${NC}                 \\q o Ctrl+D"
echo ""

if [ "$DB" = "db-1" ]; then
    echo -e "${GREEN}${BOLD}Modo ESCRITURA habilitado${NC}"
    echo -e "  Puedes ejecutar: SELECT, INSERT, UPDATE, DELETE, CREATE, etc."
else
    echo -e "${CYAN}${BOLD}Modo SOLO LECTURA${NC}"
    echo -e "  Puedes ejecutar: SELECT"
    echo -e "  ${RED}Intentar escribir generará error: 'cannot execute ... in a read-only transaction'${NC}"
fi

echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}Iniciando shell de PostgreSQL...${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Conectar al PostgreSQL interactivo
docker exec -it $DB psql -U postgres

echo ""
echo -e "${GREEN}✓ Sesión finalizada${NC}"
