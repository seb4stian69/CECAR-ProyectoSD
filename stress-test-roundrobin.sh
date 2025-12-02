#!/bin/bash

#############################################
# Stress Test para ver Round-Robin
# Envía múltiples requests y muestra distribución
#############################################

COMPONENT=${1:-backend}
COUNT=${2:-30}

declare -A TEST_URL=(
    ["frontend"]="http://localhost:8080"
    ["backend"]="http://localhost:3000/"
    ["db"]="skip"
)

declare -A STATS_URL=(
    ["frontend"]="http://localhost:8406"
    ["backend"]="http://localhost:8405"
    ["db"]="http://localhost:8404"
)

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m'

if [ -z "${TEST_URL[$COMPONENT]}" ]; then
    echo "Error: Invalid component: $COMPONENT"
    echo "Usage: $0 [frontend|backend|db] [request_count]"
    exit 1
fi

URL=${TEST_URL[$COMPONENT]}
STATS=${STATS_URL[$COMPONENT]}

echo -e "${MAGENTA}╔══════════════════════════════════════════════════════╗${NC}"
echo -e "${MAGENTA}║         ROUND-ROBIN STRESS TEST - $COMPONENT         ║${NC}"
echo -e "${MAGENTA}╚══════════════════════════════════════════════════════╝${NC}"
echo ""

if [ "$URL" = "skip" ]; then
    echo -e "${YELLOW}Database component doesn't support HTTP testing${NC}"
    echo -e "${CYAN}Use DataGrip to send queries and watch with:${NC}"
    echo -e "  ./watch-round-robin.sh db"
    exit 0
fi

# Get initial state
echo -e "${CYAN}Initial state (before stress test):${NC}"
curl -s "$STATS/;csv" 2>/dev/null | grep -v "^#" | grep -v ",FRONTEND," | grep -v ",BACKEND," | \
while IFS=',' read -r pxname svname scur smax slim stot rest; do
    if [ ! -z "$svname" ] && [ "$svname" != "svname" ]; then
        printf "  %-15s Sessions: %s\n" "$svname" "$stot"
    fi
done
echo ""

# Send requests
echo -e "${GREEN}Sending $COUNT requests...${NC}"
echo ""

# Progress bar
for i in $(seq 1 $COUNT); do
    # Send request
    http_code=$(curl -s -o /dev/null -w "%{http_code}" -m 5 "$URL" 2>/dev/null) &

    # Progress indicator
    printf "\r${CYAN}Progress: [${NC}"
    filled=$((i * 50 / COUNT))
    for j in $(seq 1 50); do
        if [ $j -le $filled ]; then
            printf "${GREEN}█${NC}"
        else
            printf "░"
        fi
    done
    printf "${CYAN}] $i/$COUNT${NC}"

    # Small delay
    sleep 0.1
done

# Wait for all background jobs
wait

echo ""
echo ""

# Get final state
echo -e "${CYAN}Final state (after $COUNT requests):${NC}"
curl -s "$STATS/;csv" 2>/dev/null | grep -v "^#" | grep -v ",FRONTEND," | grep -v ",BACKEND," | \
while IFS=',' read -r pxname svname scur smax slim stot rest; do
    if [ ! -z "$svname" ] && [ "$svname" != "svname" ]; then
        printf "  ${GREEN}%-15s${NC} Sessions: ${YELLOW}%s${NC}\n" "$svname" "$stot"
    fi
done
echo ""

# Calculate distribution
echo -e "${MAGENTA}╔══════════════════════════════════════════════════════╗${NC}"
echo -e "${MAGENTA}║              DISTRIBUTION ANALYSIS                   ║${NC}"
echo -e "${MAGENTA}╚══════════════════════════════════════════════════════╝${NC}"
echo ""

# Get totals and calculate percentages
declare -a sessions
declare -a names
total=0
idx=0

curl -s "$STATS/;csv" 2>/dev/null | grep -v "^#" | grep -v ",FRONTEND," | grep -v ",BACKEND," | \
while IFS=',' read -r pxname svname scur smax slim stot rest; do
    if [ ! -z "$svname" ] && [ "$svname" != "svname" ]; then
        sessions[$idx]=$stot
        names[$idx]=$svname
        total=$((total + stot))
        idx=$((idx + 1))
    fi
done

# Display percentages
for i in 0 1 2; do
    if [ ! -z "${sessions[$i]}" ]; then
        if [ $total -gt 0 ]; then
            percentage=$((${sessions[$i]} * 100 / total))
            printf "  ${GREEN}%-15s${NC} %3d requests (${YELLOW}%2d%%${NC}) " \
                "${names[$i]}" "${sessions[$i]}" "$percentage"

            # Visual bar
            printf "["
            bars=$((percentage / 2))
            for j in $(seq 1 50); do
                if [ $j -le $bars ]; then
                    printf "${GREEN}█${NC}"
                else
                    printf "░"
                fi
            done
            printf "]\n"
        fi
    fi
done

echo ""
echo -e "${CYAN}Expected distribution with round-robin: ~33% per server${NC}"
echo -e "${YELLOW}Tip: Run './watch-round-robin.sh $COMPONENT' for live monitoring${NC}"
echo ""
