#!/bin/bash

#############################################
# Script de Verificación de Replicación PostgreSQL
# Verifica que maestro-esclavo esté configurado correctamente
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
║     PostgreSQL Master-Slave Replication Verification     ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

echo -e "${CYAN}Checking replication status...${NC}"
echo ""

# ========================================
# 1. Verificar estado del maestro
# ========================================
echo -e "${BOLD}${CYAN}1️⃣  Master Status (db-1)${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"

# Verificar si es maestro (no en recovery)
is_master=$(docker exec db-1 psql -U postgres -t -c "SELECT NOT pg_is_in_recovery();" 2>/dev/null | tr -d '[:space:]')

if [ "$is_master" = "t" ]; then
    echo -e "  ${GREEN}✓${NC} db-1 is running as ${BOLD}MASTER${NC} (not in recovery mode)"
else
    echo -e "  ${RED}✗${NC} db-1 is NOT master (in recovery mode)"
    exit 1
fi

# Verificar réplicas conectadas
echo ""
echo -e "${CYAN}Connected replicas:${NC}"
docker exec db-1 psql -U postgres -c "SELECT application_name, client_addr, state, sync_state FROM pg_stat_replication;" 2>/dev/null | head -20

replica_count=$(docker exec db-1 psql -U postgres -t -c "SELECT count(*) FROM pg_stat_replication;" 2>/dev/null | tr -d '[:space:]')

if [ "$replica_count" -eq 3 ]; then
    echo -e "  ${GREEN}✓${NC} ${BOLD}3 replicas${NC} connected to master"
elif [ "$replica_count" -eq 2 ]; then
    echo -e "  ${YELLOW}⚠${NC} Only ${BOLD}2 replicas${NC} connected (expected 3)"
elif [ "$replica_count" -eq 1 ]; then
    echo -e "  ${YELLOW}⚠${NC} Only ${BOLD}1 replica${NC} connected (expected 3)"
else
    echo -e "  ${RED}✗${NC} ${BOLD}No replicas${NC} connected to master"
fi

echo ""

# ========================================
# 2. Verificar estado de las réplicas
# ========================================
echo -e "${BOLD}${CYAN}2️⃣  Replica Status${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"

for replica in db-2 db-3 db-4; do
    echo -e "${CYAN}Checking $replica...${NC}"

    # Verificar si está en recovery (modo réplica)
    is_replica=$(docker exec $replica psql -U postgres -t -c "SELECT pg_is_in_recovery();" 2>/dev/null | tr -d '[:space:]')

    if [ "$is_replica" = "t" ]; then
        echo -e "  ${GREEN}✓${NC} $replica is running in ${BOLD}STANDBY${NC} mode (recovery)"

        # Obtener lag de replicación
        lag=$(docker exec $replica psql -U postgres -t -c "SELECT COALESCE(EXTRACT(EPOCH FROM (now() - pg_last_xact_replay_timestamp())), 0)::int;" 2>/dev/null | tr -d '[:space:]')

        if [ "$lag" -lt 5 ]; then
            echo -e "  ${GREEN}✓${NC} Replication lag: ${BOLD}${lag}s${NC} (good)"
        elif [ "$lag" -lt 30 ]; then
            echo -e "  ${YELLOW}⚠${NC} Replication lag: ${BOLD}${lag}s${NC} (acceptable)"
        else
            echo -e "  ${RED}⚠${NC} Replication lag: ${BOLD}${lag}s${NC} (high!)"
        fi
    else
        echo -e "  ${RED}✗${NC} $replica is NOT in standby mode"
    fi
    echo ""
done

# ========================================
# 3. Test de replicación real
# ========================================
echo -e "${BOLD}${CYAN}3️⃣  Replication Test${NC}"
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"

echo -e "${CYAN}Testing data replication...${NC}"

# Crear tabla de prueba en el maestro
docker exec db-1 psql -U postgres -d spree_starter_development -c "DROP TABLE IF EXISTS replication_test;" 2>/dev/null > /dev/null
docker exec db-1 psql -U postgres -d spree_starter_development -c "CREATE TABLE replication_test (id INT, value TEXT, created_at TIMESTAMP DEFAULT now());" 2>/dev/null > /dev/null
echo -e "  ${GREEN}✓${NC} Created test table on ${BOLD}master${NC}"

# Insertar dato en el maestro
test_value="test_$(date +%s)"
docker exec db-1 psql -U postgres -d spree_starter_development -c "INSERT INTO replication_test (id, value) VALUES (1, '$test_value');" 2>/dev/null > /dev/null
echo -e "  ${GREEN}✓${NC} Inserted test data: ${BOLD}$test_value${NC}"

# Esperar un poco para que se replique
echo -e "  ${YELLOW}⏳${NC} Waiting 3 seconds for replication..."
sleep 3

# Verificar en las réplicas
echo ""
for replica in db-2 db-3 db-4; do
    value=$(docker exec $replica psql -U postgres -d spree_starter_development -t -c "SELECT value FROM replication_test WHERE id=1;" 2>/dev/null | tr -d '[:space:]')

    if [ "$value" = "$test_value" ]; then
        echo -e "  ${GREEN}✓${NC} $replica: Data replicated successfully! (${BOLD}$value${NC})"
    else
        echo -e "  ${RED}✗${NC} $replica: Data NOT replicated (expected: $test_value, got: $value)"
    fi
done

# Limpiar
docker exec db-1 psql -U postgres -d spree_starter_development -c "DROP TABLE replication_test;" 2>/dev/null > /dev/null

echo ""

# ========================================
# 4. Resumen final
# ========================================
echo -e "${MAGENTA}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${MAGENTA}║                    Verification Summary                  ║${NC}"
echo -e "${MAGENTA}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

if [ "$is_master" = "t" ] && [ "$replica_count" -ge 1 ]; then
    echo -e "${GREEN}${BOLD}✓ Master-Slave replication is WORKING!${NC}"
    echo ""
    echo -e "Architecture:"
    echo -e "  ${GREEN}●${NC} ${BOLD}db-1${NC} (Master) - Accepts WRITES and READS"
    echo -e "  ${BLUE}●${NC} ${BOLD}db-2${NC} (Replica) - Accepts READS only"
    echo -e "  ${BLUE}●${NC} ${BOLD}db-3${NC} (Replica) - Accepts READS only"
    echo -e "  ${BLUE}●${NC} ${BOLD}db-4${NC} (Replica) - Accepts READS only"
    echo ""
else
    echo -e "${RED}${BOLD}✗ Replication is NOT working properly${NC}"
    echo ""
    echo -e "${YELLOW}Troubleshooting tips:${NC}"
    echo -e "  1. Check logs: ${CYAN}docker logs db-1${NC}"
    echo -e "  2. Check logs: ${CYAN}docker logs db-2${NC}"
    echo -e "  3. Restart DBs: ${CYAN}docker-compose -f docker-compose.ha.yml restart db-1 db-2 db-3${NC}"
    echo ""
fi

echo -e "${CYAN}To view detailed replication stats:${NC}"
echo -e "  ${YELLOW}docker exec db-1 psql -U postgres -x -c 'SELECT * FROM pg_stat_replication;'${NC}"
echo ""
