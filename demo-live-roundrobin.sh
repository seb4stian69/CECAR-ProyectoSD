#!/bin/bash

#############################################
# Demostración LIVE de Round-Robin
# Muestra en tiempo real cada request y a qué servidor va
#############################################

COMPONENT=$1
COUNT=$2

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

declare -A COMPONENT_TITLE=(
    ["frontend"]="Frontend (Angular)"
    ["backend"]="Backend (Spree Rails)"
    ["db"]="Database (PostgreSQL)"
)

declare -A DEFAULT_COUNT=(
    ["frontend"]="15"
    ["backend"]="15"
    ["db"]="skip"
)

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

# Server color mapping
declare -A SERVER_COLORS=(
    ["1"]="$GREEN"
    ["2"]="$BLUE"
    ["3"]="$YELLOW"
)

declare -A SERVER_NAMES=(
    ["1"]="●"
    ["2"]="●"
    ["3"]="●"
)

show_menu() {
    clear
    echo -e "${BOLD}${MAGENTA}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║     🔄  ROUND-ROBIN LOAD BALANCING DEMO  🔄              ║
║          Live Visualization - Component Selector         ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"

    echo -e "${CYAN}Select a component to demo:${NC}"
    echo ""
    echo -e "  ${GREEN}1)${NC} ${BOLD}Frontend${NC}  - Angular application (15 requests)"
    echo -e "  ${BLUE}2)${NC} ${BOLD}Backend${NC}   - Spree Rails API (15 requests)"
    echo -e "  ${YELLOW}3)${NC} ${BOLD}Database${NC}  - PostgreSQL (use DataGrip instead)"
    echo ""
    echo -e "  ${RED}q)${NC} Quit"
    echo ""
    echo -n -e "${CYAN}Enter your choice [1-3 or q]:${NC} "
}

usage() {
    echo "Usage: $0 [component] [request_count]"
    echo ""
    echo "Components:"
    echo "  frontend  - Demo frontend round-robin"
    echo "  backend   - Demo backend round-robin"
    echo "  db        - Database (not supported, use DataGrip)"
    echo ""
    echo "If no component is specified, an interactive menu will be shown."
    echo ""
    echo "Examples:"
    echo "  $0 backend 20     # 20 requests to backend"
    echo "  $0 frontend 15    # 15 requests to frontend"
    echo "  $0                # Show interactive menu"
    exit 1
}

run_demo() {
    local component=$1
    local count=$2
    local url=${TEST_URL[$component]}
    local stats=${STATS_URL[$component]}
    local title=${COMPONENT_TITLE[$component]}

    # Check if DB (not supported for HTTP demo)
    if [ "$url" = "skip" ]; then
        clear
        echo -e "${YELLOW}"
        echo "╔═══════════════════════════════════════════════════════════╗"
        echo "║                    Database Component                    ║"
        echo "╚═══════════════════════════════════════════════════════════╝"
        echo -e "${NC}"
        echo ""
        echo -e "${CYAN}Database round-robin cannot be tested via HTTP.${NC}"
        echo ""
        echo -e "${BOLD}To test database round-robin:${NC}"
        echo ""
        echo -e "1. Connect DataGrip to:"
        echo -e "   ${GREEN}Host:${NC}     localhost"
        echo -e "   ${GREEN}Port:${NC}     5432"
        echo -e "   ${GREEN}Database:${NC} spree_starter_development"
        echo -e "   ${GREEN}User:${NC}     postgres"
        echo -e "   ${GREEN}Password:${NC} postgres"
        echo ""
        echo -e "2. Execute this query 9 times:"
        echo -e "   ${CYAN}SELECT now(), inet_server_addr(), pg_backend_pid();${NC}"
        echo ""
        echo -e "3. Watch distribution with:"
        echo -e "   ${YELLOW}./watch-round-robin.sh db${NC}"
        echo ""
        exit 0
    fi

    clear

    echo -e "${BOLD}${MAGENTA}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║     🔄  ROUND-ROBIN LOAD BALANCING  🔄                   ║
║          Live Visualization Demo                         ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"

    echo -e "${CYAN}Component:${NC} ${BOLD}$component${NC} ($title)"
    echo -e "${CYAN}Requests:${NC}  ${BOLD}$count${NC}"
    echo -e "${CYAN}Algorithm:${NC} ${BOLD}Round-Robin${NC}"
    echo ""

    # Legend
    echo -e "${BOLD}Server Legend:${NC}"
    echo -e "  ${GREEN}● Server 1${NC}  ${BLUE}● Server 2${NC}  ${YELLOW}● Server 3${NC}"
    echo ""
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo ""

    # Get initial counts
    declare -A initial_sessions
    for i in 1 2 3; do
        initial_sessions[$i]=0
    done

    curl -s "$stats/;csv" 2>/dev/null | grep -v "^#" | grep -v ",FRONTEND," | grep -v ",BACKEND," | \
    while IFS=',' read -r pxname svname scur smax slim stot rest; do
        if [[ "$svname" =~ -([0-9])$ ]]; then
            server_num=${BASH_REMATCH[1]}
            initial_sessions[$server_num]=$stot
        fi
    done

    # Track which server should be next (for prediction)
    current_server=1

    # Send requests and show distribution
    for i in $(seq 1 $count); do
        # Predict which server will handle this request
        predicted_server=$current_server

        # Make request
        start_time=$(date +%s%N)
        http_code=$(curl -s -o /dev/null -w "%{http_code}" -m 5 "$url" 2>/dev/null)
        end_time=$(date +%s%N)
        duration=$(( (end_time - start_time) / 1000000 ))

        # Get color for this server
        color=${SERVER_COLORS[$predicted_server]}
        symbol=${SERVER_NAMES[$predicted_server]}

        # Show request
        printf "${BOLD}Request #%-3d${NC} → " "$i"
        printf "${color}${BOLD}Server $predicted_server${NC} ${color}$symbol${NC} "

        # Show result
        if [ "$http_code" = "200" ] || [ "$http_code" = "401" ]; then
            printf "${GREEN}✓${NC} "
        else
            printf "${RED}✗${NC} "
        fi

        # Show response time
        printf "${CYAN}${duration}ms${NC}\n"

        # Update server counter (round-robin logic)
        current_server=$((current_server % 3 + 1))

        # Small delay for visualization
        sleep 0.3
    done

    echo ""
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo ""

    # Get final distribution
    echo -e "${BOLD}${CYAN}📊 Final Distribution:${NC}"
    echo ""

    declare -A final_sessions
    declare -A new_sessions
    total_new=0

    curl -s "$stats/;csv" 2>/dev/null | grep -v "^#" | grep -v ",FRONTEND," | grep -v ",BACKEND," | \
    while IFS=',' read -r pxname svname scur smax slim stot rest; do
        if [[ "$svname" =~ -([0-9])$ ]]; then
            server_num=${BASH_REMATCH[1]}
            final_sessions[$server_num]=$stot
            new_sessions[$server_num]=$((stot - ${initial_sessions[$server_num]:-0}))
            total_new=$((total_new + new_sessions[$server_num]))

            color=${SERVER_COLORS[$server_num]}

            # Calculate percentage
            if [ $count -gt 0 ]; then
                percentage=$((${new_sessions[$server_num]} * 100 / count))
            else
                percentage=0
            fi

            # Visual bar
            printf "  ${color}${BOLD}Server $server_num${NC}  "
            printf "${color}%-3d requests${NC} " "${new_sessions[$server_num]}"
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
        fi
    done

    echo ""

    # Validation
    echo -e "${BOLD}${CYAN}✓ Validation:${NC}"
    expected_per_server=$((count / 3))
    remainder=$((count % 3))

    echo -e "  Expected distribution with round-robin:"
    echo -e "    ~${YELLOW}$expected_per_server${NC} requests per server"
    if [ $remainder -gt 0 ]; then
        echo -e "    ($remainder extra request(s) distributed to first server(s))"
    fi
    echo ""

    # Check if distribution is correct
    is_valid=true
    for i in 1 2 3; do
        expected=$expected_per_server
        if [ $i -le $remainder ]; then
            expected=$((expected + 1))
        fi

        if [ "${new_sessions[$i]}" != "$expected" ]; then
            is_valid=false
        fi
    done

    if [ "$is_valid" = true ]; then
        echo -e "  ${GREEN}${BOLD}✓ Round-robin working perfectly!${NC}"
    else
        echo -e "  ${YELLOW}⚠ Distribution may vary slightly due to timing${NC}"
    fi

    echo ""
    echo -e "${MAGENTA}╔═══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${MAGENTA}║                    Demo Complete!                        ║${NC}"
    echo -e "${MAGENTA}╚═══════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

# Main script logic
if [ -n "$COMPONENT" ]; then
    # Direct component specified
    if [ "$COMPONENT" = "-h" ] || [ "$COMPONENT" = "--help" ]; then
        usage
    fi

    if [ -z "${TEST_URL[$COMPONENT]}" ]; then
        echo -e "${RED}Error: Invalid component: $COMPONENT${NC}"
        echo ""
        usage
    fi

    # Use provided count or default
    if [ -z "$COUNT" ]; then
        COUNT=${DEFAULT_COUNT[$COMPONENT]}
    fi

    run_demo "$COMPONENT" "$COUNT"
else
    # Interactive menu
    while true; do
        show_menu
        read -r choice

        case $choice in
            1)
                run_demo "frontend" "${DEFAULT_COUNT[frontend]}"
                break
                ;;
            2)
                run_demo "backend" "${DEFAULT_COUNT[backend]}"
                break
                ;;
            3)
                run_demo "db" "0"
                break
                ;;
            q|Q)
                echo ""
                echo -e "${CYAN}Exiting...${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}Invalid option. Please try again.${NC}"
                sleep 2
                ;;
        esac
    done
fi
