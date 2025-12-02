#!/bin/bash

#############################################
# High Availability Testing Script
# Tests distributed architecture resilience
#############################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Component configuration
declare -A COMPONENT_PREFIX=(
    ["frontend"]="frontend"
    ["backend"]="spree-backend"
    ["db"]="db"
)

declare -A HEALTHCHECK_URL=(
    ["frontend"]="http://localhost:8080"
    ["backend"]="http://localhost:3000/"
    ["db"]="postgres"
)

declare -A HAPROXY_STATS=(
    ["frontend"]="http://localhost:8406"
    ["backend"]="http://localhost:8405"
    ["db"]="http://localhost:8404"
)

COMPONENT=$1
STOPPED_CONTAINERS=()

#############################################
# Functions
#############################################

print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

usage() {
    echo "Usage: $0 <component>"
    echo ""
    echo "Available components:"
    echo "  frontend  - Test Angular frontend HA"
    echo "  backend   - Test Spree Rails backend HA"
    echo "  db        - Test PostgreSQL database HA"
    echo ""
    echo "Example: $0 frontend"
    exit 1
}

get_containers() {
    local prefix=$1
    docker ps --filter "name=${prefix}-" --format "{{.Names}}" | sort -r
}

count_running_containers() {
    local prefix=$1
    docker ps --filter "name=${prefix}-" --filter "status=running" --format "{{.Names}}" | wc -l
}

check_service_health() {
    local component=$1
    local url=${HEALTHCHECK_URL[$component]}

    if [ "$component" = "db" ]; then
        # Database health check using psql
        docker exec db-1 pg_isready -U spree -d spree_production 2>/dev/null
        return $?
    else
        # HTTP health check
        curl -s -f -m 5 "$url" > /dev/null 2>&1
        return $?
    fi
}

get_haproxy_active_servers() {
    local component=$1
    local stats_url=${HAPROXY_STATS[$component]}

    # Parse HAProxy stats page to count UP servers (only backend servers, not frontends)
    # Format: backend_name,server_name,status,...
    # We count lines that have "UP" in the status field and are server lines (not FRONTEND/BACKEND summary)
    curl -s "$stats_url/;csv" 2>/dev/null | \
        grep -v "^#" | \
        grep -v ",FRONTEND," | \
        grep -v ",BACKEND," | \
        grep ",UP," | \
        wc -l || echo "0"
}

wait_for_healthcheck() {
    echo -n "Waiting for HAProxy to detect changes"
    for i in {1..5}; do
        sleep 1
        echo -n "."
    done
    echo ""
}

stop_container() {
    local container=$1
    print_info "Stopping container: $container"
    docker stop "$container" > /dev/null 2>&1
    STOPPED_CONTAINERS+=("$container")
    wait_for_healthcheck
}

test_component_availability() {
    local component=$1
    local running_count=$(count_running_containers "${COMPONENT_PREFIX[$component]}")

    echo ""
    print_header "Testing with $running_count node(s) active"

    # Show HAProxy status
    local active_servers=$(get_haproxy_active_servers "$component")
    print_info "HAProxy reports $active_servers active server(s)"

    # Test service health
    if [ $running_count -gt 0 ]; then
        if check_service_health "$component"; then
            print_success "Service is responding correctly with $running_count node(s)"
            return 0
        else
            print_error "Service is NOT responding (expected to work with $running_count node(s))"
            return 1
        fi
    else
        if check_service_health "$component"; then
            print_error "Service is responding (expected to fail with 0 nodes)"
            return 1
        else
            print_success "Service is NOT responding (expected with 0 nodes)"
            return 0
        fi
    fi
}

#############################################
# Main Script
#############################################

# Validate arguments
if [ -z "$COMPONENT" ]; then
    print_error "No component specified"
    usage
fi

if [ -z "${COMPONENT_PREFIX[$COMPONENT]}" ]; then
    print_error "Invalid component: $COMPONENT"
    usage
fi

PREFIX=${COMPONENT_PREFIX[$COMPONENT]}

print_header "High Availability Test - $COMPONENT"
echo ""

# Get all containers for this component
CONTAINERS=($(get_containers "$PREFIX"))

if [ ${#CONTAINERS[@]} -eq 0 ]; then
    print_error "No containers found for component: $COMPONENT"
    exit 1
fi

print_info "Found ${#CONTAINERS[@]} container(s): ${CONTAINERS[*]}"
echo ""

# Initial state - all nodes running
print_header "Initial State: All Nodes Running"
test_component_availability "$COMPONENT" || exit 1

# Test by stopping containers one by one with individual confirmation
for container in "${CONTAINERS[@]}"; do
    echo ""
    echo -n -e "${YELLOW}¿Quieres eliminar $container? (y/n): ${NC}"
    read -r confirmation

    if [[ ! "$confirmation" =~ ^[Yy]$ ]]; then
        print_info "Skipping $container - test stopped by user"
        break
    fi

    stop_container "$container"
    test_component_availability "$COMPONENT" || exit 1
done

# Final summary
echo ""
print_header "Test Summary"
print_success "All high availability tests passed for: $COMPONENT"
echo ""
print_warning "The following containers were stopped during testing:"
for container in "${STOPPED_CONTAINERS[@]}"; do
    echo "  - $container"
done
echo ""
print_info "To restart stopped containers, run:"
echo -e "${YELLOW}  ./ha-restore.sh $COMPONENT${NC}"
echo ""
