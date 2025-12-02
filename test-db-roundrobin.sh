#!/bin/bash

#############################################
# Test de Round-Robin para PostgreSQL
# Ejecuta queries secuenciales y muestra a qué DB se conecta cada una
#############################################

COUNT=${1:-9}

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
║     🔄  DATABASE ROUND-ROBIN TEST  🔄                    ║
║          PostgreSQL Load Balancing Demo                  ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

echo -e "${CYAN}Testing:${NC}      PostgreSQL Round-Robin"
echo -e "${CYAN}Queries:${NC}      ${BOLD}$COUNT${NC}"
echo -e "${CYAN}Connection:${NC}   localhost:5432 → HAProxy → 3 DB nodes"
echo ""

# Legend
echo -e "${BOLD}Server Legend:${NC}"
echo -e "  ${GREEN}● DB Node 1${NC}  ${BLUE}● DB Node 2${NC}  ${YELLOW}● DB Node 3${NC}"
echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Connection info
DB_HOST="localhost"
DB_PORT="5432"
DB_NAME="spree_starter_development"
DB_USER="postgres"

# Check if psql is available
if ! command -v psql &> /dev/null; then
    echo -e "${RED}Error: psql command not found${NC}"
    echo -e "${YELLOW}Please install PostgreSQL client:${NC}"
    echo -e "  sudo apt-get install postgresql-client"
    echo ""
    exit 1
fi

# Detect actual database IPs dynamically
echo -e "${CYAN}Detecting database node IPs...${NC}"

# Get IPs from running containers
DB1_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db-1 2>/dev/null)
DB2_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db-2 2>/dev/null)
DB3_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db-3 2>/dev/null)

if [ -z "$DB1_IP" ] || [ -z "$DB2_IP" ] || [ -z "$DB3_IP" ]; then
    echo -e "${RED}Error: Could not detect database IPs${NC}"
    echo -e "${YELLOW}Make sure all DB containers are running:${NC}"
    echo -e "  docker ps | grep db-"
    echo ""
    exit 1
fi

echo -e "${GREEN}✓ Detected:${NC}"
echo -e "  db-1: $DB1_IP"
echo -e "  db-2: $DB2_IP"
echo -e "  db-3: $DB3_IP"
echo ""

# Track distribution
declare -A db_count
db_count["$DB1_IP"]=0
db_count["$DB2_IP"]=0
db_count["$DB3_IP"]=0

declare -A db_names
db_names["$DB1_IP"]="db-1"
db_names["$DB2_IP"]="db-2"
db_names["$DB3_IP"]="db-3"

declare -A db_colors
db_colors["$DB1_IP"]="$GREEN"
db_colors["$DB2_IP"]="$BLUE"
db_colors["$DB3_IP"]="$YELLOW"

# Execute queries
for i in $(seq 1 $COUNT); do
    # Execute query and get server IP
    result=$(PGPASSWORD=postgres psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -t -c "SELECT inet_server_addr();" 2>/dev/null)

    # Clean up result (remove whitespace)
    server_ip=$(echo "$result" | tr -d '[:space:]')

    if [ -z "$server_ip" ]; then
        echo -e "${RED}Query #$i: Connection failed${NC}"
        continue
    fi

    # Increment counter
    db_count["$server_ip"]=$((db_count["$server_ip"] + 1))

    # Get color and name
    color=${db_colors["$server_ip"]:-$NC}
    name=${db_names["$server_ip"]:-"unknown"}

    # Display result
    printf "${BOLD}Query #%-3d${NC} → " "$i"
    printf "${color}${BOLD}%-6s${NC} " "$name"
    printf "${color}●${NC} "
    printf "${CYAN}($server_ip)${NC}\n"

    # Small delay to ensure new connection
    sleep 0.3
done

echo ""
echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Display distribution
echo -e "${BOLD}${CYAN}📊 Final Distribution:${NC}"
echo ""

total=0
for ip in "${!db_count[@]}"; do
    total=$((total + db_count["$ip"]))
done

for ip in "$DB1_IP" "$DB2_IP" "$DB3_IP"; do
    count=${db_count["$ip"]}
    name=${db_names["$ip"]}
    color=${db_colors["$ip"]}

    # Calculate percentage
    if [ $total -gt 0 ]; then
        percentage=$((count * 100 / total))
    else
        percentage=0
    fi

    # Visual bar
    printf "  ${color}${BOLD}%-6s${NC}  " "$name"
    printf "${color}%-3d queries${NC} " "$count"
    printf "${YELLOW}(%2d%%)${NC} " "$percentage"

    # Progress bar
    printf "["
    bars=$((percentage / 2))
    for j in $(seq 1 50); do
        if [ $j -le $bars ]; then
            printf "${color}█${NC}"
        else
            printf "░"
        fi
    done
    printf "]\n"
done

echo ""

# Validation
echo -e "${BOLD}${CYAN}✓ Validation:${NC}"
expected_per_db=$((COUNT / 3))
remainder=$((COUNT % 3))

echo -e "  Expected distribution with round-robin:"
echo -e "    ~${YELLOW}$expected_per_db${NC} queries per database"
if [ $remainder -gt 0 ]; then
    echo -e "    ($remainder extra query/queries to first node(s))"
fi
echo ""

# Check if distribution is reasonably uniform
max_deviation=0
for ip in "${!db_count[@]}"; do
    count=${db_count["$ip"]}
    deviation=$((count - expected_per_db))
    if [ $deviation -lt 0 ]; then
        deviation=$((-deviation))
    fi
    if [ $deviation -gt $max_deviation ]; then
        max_deviation=$deviation
    fi
done

if [ $max_deviation -le 1 ]; then
    echo -e "  ${GREEN}${BOLD}✓ Round-robin working perfectly!${NC}"
else
    echo -e "  ${YELLOW}⚠ Distribution has some variance (max deviation: $max_deviation)${NC}"
    echo -e "  ${CYAN}This can happen due to connection pooling or persistent connections${NC}"
fi

echo ""
echo -e "${MAGENTA}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${MAGENTA}║                    Test Complete!                        ║${NC}"
echo -e "${MAGENTA}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

echo -e "${CYAN}Tip: For more uniform distribution, use fresh connections:${NC}"
echo -e "  ${YELLOW}docker restart lb-db && sleep 3 && ./test-db-roundrobin.sh 9${NC}"
echo ""
