#!/bin/bash

#############################################
# HAProxy Live Logs - Ver Round-Robin en tiempo real
# Muestra los logs de HAProxy con colores para cada backend
#############################################

COMPONENT=$1

declare -A CONTAINER_NAME=(
    ["frontend"]="lb-frontend"
    ["backend"]="lb-backend"
    ["db"]="lb-db"
)

declare -A COMPONENT_TITLE=(
    ["frontend"]="Frontend (Angular)"
    ["backend"]="Backend (Spree Rails)"
    ["db"]="Database (PostgreSQL)"
)

declare -A GENERATE_TRAFFIC=(
    ["frontend"]="curl -s http://localhost:8080 > /dev/null"
    ["backend"]="curl -s http://localhost:3000/ > /dev/null"
    ["db"]="psql -h localhost -U postgres -d spree_starter_development -c 'SELECT 1' 2>/dev/null"
)

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m'

show_menu() {
    clear
    echo -e "${BOLD}${MAGENTA}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║         HAProxy Live Logs - Component Selector           ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"

    echo -e "${CYAN}Select a component to monitor:${NC}"
    echo ""
    echo -e "  ${GREEN}1)${NC} ${BOLD}Frontend${NC}  - Angular application logs"
    echo -e "  ${BLUE}2)${NC} ${BOLD}Backend${NC}   - Spree Rails API logs"
    echo -e "  ${YELLOW}3)${NC} ${BOLD}Database${NC}  - PostgreSQL connection logs"
    echo ""
    echo -e "  ${RED}q)${NC} Quit"
    echo ""
    echo -n -e "${CYAN}Enter your choice [1-3 or q]:${NC} "
}

usage() {
    echo "Usage: $0 [component]"
    echo ""
    echo "Components:"
    echo "  frontend  - Watch frontend HAProxy logs"
    echo "  backend   - Watch backend HAProxy logs"
    echo "  db        - Watch database HAProxy logs"
    echo ""
    echo "If no component is specified, an interactive menu will be shown."
    echo ""
    echo "Examples:"
    echo "  $0 backend     # Direct access to backend logs"
    echo "  $0             # Show interactive menu"
    exit 1
}

watch_logs() {
    local component=$1
    local container=${CONTAINER_NAME[$component]}
    local title=${COMPONENT_TITLE[$component]}

    clear
    echo -e "${BOLD}${MAGENTA}"
    echo "╔═══════════════════════════════════════════════════════════╗"
    printf "║  %-57s║\n" "HAProxy Live Logs - $title"
    echo "╚═══════════════════════════════════════════════════════════╝"
    echo -e "${NC}"

    echo -e "${CYAN}Container:${NC} ${BOLD}$container${NC}"
    echo -e "${CYAN}Component:${NC} ${BOLD}$component${NC}"
    echo ""
    echo -e "${BOLD}Legend:${NC}"
    echo -e "  ${GREEN}● Node 1${NC}  ${BLUE}● Node 2${NC}  ${YELLOW}● Node 3${NC}  ${RED}● Errors/DOWN${NC}"
    echo ""
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${YELLOW}Tip: Generate traffic in another terminal:${NC}"
    echo -e "${CYAN}  ${GENERATE_TRAFFIC[$component]}${NC}"
    echo ""
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}Watching logs... (Ctrl+C to stop)${NC}"
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo ""

    # Tail logs with colorization based on component
    docker logs -f "$container" 2>&1 | while read line; do
        # Colorize based on server node
        case $component in
            "backend")
                if echo "$line" | grep -q "backend-1"; then
                    echo -e "${GREEN}[Node 1]${NC} $line"
                elif echo "$line" | grep -q "backend-2"; then
                    echo -e "${BLUE}[Node 2]${NC} $line"
                elif echo "$line" | grep -q "backend-3"; then
                    echo -e "${YELLOW}[Node 3]${NC} $line"
                elif echo "$line" | grep -q "DOWN\|ERROR\|error\|CRITICAL"; then
                    echo -e "${RED}[ERROR]${NC} $line"
                elif echo "$line" | grep -q "UP"; then
                    echo -e "${GREEN}[STATUS]${NC} $line"
                else
                    echo "$line"
                fi
                ;;
            "frontend")
                if echo "$line" | grep -q "frontend-1"; then
                    echo -e "${GREEN}[Node 1]${NC} $line"
                elif echo "$line" | grep -q "frontend-2"; then
                    echo -e "${BLUE}[Node 2]${NC} $line"
                elif echo "$line" | grep -q "frontend-3"; then
                    echo -e "${YELLOW}[Node 3]${NC} $line"
                elif echo "$line" | grep -q "DOWN\|ERROR\|error\|CRITICAL"; then
                    echo -e "${RED}[ERROR]${NC} $line"
                elif echo "$line" | grep -q "UP"; then
                    echo -e "${GREEN}[STATUS]${NC} $line"
                else
                    echo "$line"
                fi
                ;;
            "db")
                if echo "$line" | grep -q "db-1"; then
                    echo -e "${GREEN}[Node 1]${NC} $line"
                elif echo "$line" | grep -q "db-2"; then
                    echo -e "${BLUE}[Node 2]${NC} $line"
                elif echo "$line" | grep -q "db-3"; then
                    echo -e "${YELLOW}[Node 3]${NC} $line"
                elif echo "$line" | grep -q "DOWN\|ERROR\|error\|CRITICAL"; then
                    echo -e "${RED}[ERROR]${NC} $line"
                elif echo "$line" | grep -q "UP"; then
                    echo -e "${GREEN}[STATUS]${NC} $line"
                else
                    echo "$line"
                fi
                ;;
        esac
    done
}

# Main script logic
if [ -n "$COMPONENT" ]; then
    # Direct component specified
    if [ "$COMPONENT" = "-h" ] || [ "$COMPONENT" = "--help" ]; then
        usage
    fi

    if [ -z "${CONTAINER_NAME[$COMPONENT]}" ]; then
        echo -e "${RED}Error: Invalid component: $COMPONENT${NC}"
        echo ""
        usage
    fi

    watch_logs "$COMPONENT"
else
    # Interactive menu
    while true; do
        show_menu
        read -r choice

        case $choice in
            1)
                watch_logs "frontend"
                break
                ;;
            2)
                watch_logs "backend"
                break
                ;;
            3)
                watch_logs "db"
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
