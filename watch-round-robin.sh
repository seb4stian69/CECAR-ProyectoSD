#!/bin/bash

#############################################
# Round-Robin Visualization Script
# Muestra en tiempo real el balanceo de HAProxy
#############################################

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
RED='\033[0;31m'
NC='\033[0m' # No Color

COMPONENT=$1
REQUESTS=${2:-10}

declare -A STATS_URL=(
    ["frontend"]="http://localhost:8406"
    ["backend"]="http://localhost:8405"
    ["db"]="http://localhost:8404"
)

declare -A TEST_URL=(
    ["frontend"]="http://localhost:8080"
    ["backend"]="http://localhost:3000/"
    ["db"]="skip"
)

declare -A SERVER_COLORS=(
    ["1"]="$GREEN"
    ["2"]="$BLUE"
    ["3"]="$YELLOW"
)

usage() {
    echo "Usage: $0 <component> [requests]"
    echo ""
    echo "Components:"
    echo "  frontend  - Watch frontend round-robin"
    echo "  backend   - Watch backend round-robin"
    echo "  db        - Watch database round-robin"
    echo ""
    echo "Examples:"
    echo "  $0 backend 20    # Send 20 requests to backend"
    echo "  $0 frontend 10   # Send 10 requests to frontend"
    exit 1
}

get_session_distribution() {
    local component=$1
    local stats_url=${STATS_URL[$component]}

    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}Session Distribution - $component${NC}"
    echo -e "${CYAN}========================================${NC}"

    # Get stats from HAProxy CSV
    local stats=$(curl -s "$stats_url/;csv" 2>/dev/null)

    # Parse and display
    echo "$stats" | grep -v "^#" | grep -v ",FRONTEND," | grep -v ",BACKEND," | \
    while IFS=',' read -r pxname svname scur smax slim stot bin bout dreq dresp ereq econ eresp wretr wredis status weight act bck chkfail chkdown lastchg downtime qlimit pid iid sid throttle lbtot tracked type rate rate_lim rate_max check_status check_code check_duration hrsp_1xx hrsp_2xx hrsp_3xx hrsp_4xx hrsp_5xx hrsp_other hanafail req_rate req_rate_max req_tot cli_abrt srv_abrt comp_in comp_out comp_byp comp_rsp lastsess last_chk last_agt qtime ctime rtime ttime rest; do
        if [ ! -z "$svname" ] && [ "$svname" != "svname" ]; then
            # Extract server number
            local server_num=$(echo "$svname" | grep -o '[0-9]*$')
            local color=${SERVER_COLORS[$server_num]:-$NC}

            # Format output
            printf "${color}%-15s${NC} Sessions: %-8s Status: %-10s LastSession: %s\n" \
                "$svname" "$stot" "$status" "${lastsess}s ago"
        fi
    done
    echo ""
}

watch_backend_distribution() {
    local component=$1

    echo -e "${MAGENTA}"
    echo "╔════════════════════════════════════════════════════════╗"
    echo "║       ROUND-ROBIN LOAD BALANCING VISUALIZATION        ║"
    echo "║                Component: $component                  ║"
    echo "╚════════════════════════════════════════════════════════╝"
    echo -e "${NC}"

    # Initial state
    get_session_distribution "$component"

    # Send requests and watch
    local test_url=${TEST_URL[$component]}

    if [ "$test_url" = "skip" ]; then
        echo -e "${YELLOW}Database monitoring mode - watching connections...${NC}"
        echo "Run queries from DataGrip to see round-robin in action"
        echo ""

        for i in $(seq 1 30); do
            sleep 2
            clear
            echo -e "${MAGENTA}═══════════════════════════════════════════════════════${NC}"
            echo -e "${CYAN}Database Round-Robin Monitor - Iteration $i/30${NC}"
            echo -e "${MAGENTA}═══════════════════════════════════════════════════════${NC}"
            echo ""
            get_session_distribution "$component"
            echo -e "${YELLOW}Tip: Execute queries in DataGrip to see distribution change${NC}"
        done
    else
        echo -e "${CYAN}Sending $REQUESTS requests to see round-robin distribution...${NC}"
        echo ""

        # Send requests
        for i in $(seq 1 $REQUESTS); do
            echo -n -e "${GREEN}Request $i/$REQUESTS${NC} → "

            # Make request and show response code
            http_code=$(curl -s -o /dev/null -w "%{http_code}" -m 5 "$test_url" 2>/dev/null)

            if [ "$http_code" = "200" ] || [ "$http_code" = "401" ]; then
                echo -e "${GREEN}✓ $http_code${NC}"
            else
                echo -e "${RED}✗ $http_code${NC}"
            fi

            # Small delay to see the distribution
            sleep 0.5

            # Update distribution every 3 requests
            if [ $((i % 3)) -eq 0 ]; then
                echo ""
                get_session_distribution "$component"
            fi
        done

        echo ""
        echo -e "${CYAN}========================================${NC}"
        echo -e "${CYAN}Final Distribution${NC}"
        echo -e "${CYAN}========================================${NC}"
        get_session_distribution "$component"
    fi

    # Show totals
    echo -e "${MAGENTA}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${MAGENTA}║                   FINAL STATISTICS                     ║${NC}"
    echo -e "${MAGENTA}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""

    local stats_url=${STATS_URL[$component]}
    curl -s "$stats_url/;csv" 2>/dev/null | grep -v "^#" | grep -v ",FRONTEND," | grep -v ",BACKEND," | \
    while IFS=',' read -r pxname svname scur smax slim stot rest; do
        if [ ! -z "$svname" ] && [ "$svname" != "svname" ]; then
            local server_num=$(echo "$svname" | grep -o '[0-9]*$')
            local color=${SERVER_COLORS[$server_num]:-$NC}

            # Calculate percentage (rough estimate)
            printf "${color}%-15s${NC} Total Sessions: ${GREEN}%-8s${NC}\n" "$svname" "$stot"
        fi
    done

    echo ""
    echo -e "${CYAN}Round-robin is working if sessions are distributed evenly!${NC}"
    echo -e "${YELLOW}Expected: ~33% per server (with 3 servers)${NC}"
    echo ""
}

# Validate component
if [ -z "$COMPONENT" ]; then
    echo "Error: No component specified"
    usage
fi

if [ -z "${STATS_URL[$COMPONENT]}" ]; then
    echo "Error: Invalid component: $COMPONENT"
    usage
fi

# Run visualization
watch_backend_distribution "$COMPONENT"
