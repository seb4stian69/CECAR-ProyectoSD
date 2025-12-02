#!/bin/bash

#############################################
# High Availability Restore Script
# Restarts stopped containers after HA tests
#############################################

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

COMPONENT=$1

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

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

usage() {
    echo "Usage: $0 <component>"
    echo ""
    echo "Available components:"
    echo "  frontend  - Restore Angular frontend containers"
    echo "  backend   - Restore Spree Rails backend containers"
    echo "  db        - Restore PostgreSQL database containers"
    echo "  all       - Restore all containers"
    echo ""
    echo "Example: $0 frontend"
    exit 1
}

get_stopped_containers() {
    local prefix=$1
    docker ps -a --filter "name=${prefix}-" --filter "status=exited" --format "{{.Names}}"
}

get_all_stopped_containers() {
    docker ps -a --filter "status=exited" --format "{{.Names}}" | grep -E "^(frontend|spree-backend|db)-[0-9]+$"
}

start_container() {
    local container=$1
    print_info "Starting container: $container"
    docker start "$container" > /dev/null 2>&1
    if [ $? -eq 0 ]; then
        print_success "$container started successfully"
    else
        print_error "Failed to start $container"
    fi
}

wait_for_healthy() {
    local container=$1
    print_info "Waiting for $container to become healthy..."

    local max_wait=30
    local waited=0

    while [ $waited -lt $max_wait ]; do
        local health=$(docker inspect --format='{{.State.Health.Status}}' "$container" 2>/dev/null)

        if [ "$health" = "healthy" ]; then
            print_success "$container is healthy"
            return 0
        fi

        sleep 1
        waited=$((waited + 1))
        echo -n "."
    done

    echo ""
    print_error "$container did not become healthy within ${max_wait}s"
    return 1
}

#############################################
# Main Script
#############################################

# Validate arguments
if [ -z "$COMPONENT" ]; then
    print_error "No component specified"
    usage
fi

print_header "High Availability Restore - $COMPONENT"
echo ""

# Handle "all" component
if [ "$COMPONENT" = "all" ]; then
    print_info "Restoring all stopped containers..."
    echo ""

    CONTAINERS=($(get_all_stopped_containers))

    if [ ${#CONTAINERS[@]} -eq 0 ]; then
        print_success "No stopped containers found"
        exit 0
    fi

    print_info "Found ${#CONTAINERS[@]} stopped container(s): ${CONTAINERS[*]}"
    echo ""

    for container in "${CONTAINERS[@]}"; do
        start_container "$container"
    done

    echo ""
    print_header "Waiting for containers to become healthy..."
    echo ""

    for container in "${CONTAINERS[@]}"; do
        wait_for_healthy "$container"
    done

    echo ""
    print_success "All containers restored successfully"
    exit 0
fi

# Validate component
if [ -z "${COMPONENT_PREFIX[$COMPONENT]}" ]; then
    print_error "Invalid component: $COMPONENT"
    usage
fi

PREFIX=${COMPONENT_PREFIX[$COMPONENT]}

# Get stopped containers for this component
CONTAINERS=($(get_stopped_containers "$PREFIX"))

if [ ${#CONTAINERS[@]} -eq 0 ]; then
    print_success "No stopped containers found for component: $COMPONENT"
    exit 0
fi

print_info "Found ${#CONTAINERS[@]} stopped container(s): ${CONTAINERS[*]}"
echo ""

# Start all stopped containers
for container in "${CONTAINERS[@]}"; do
    start_container "$container"
done

echo ""
print_header "Waiting for containers to become healthy..."
echo ""

# Wait for containers to become healthy
for container in "${CONTAINERS[@]}"; do
    wait_for_healthy "$container"
done

echo ""
print_success "All $COMPONENT containers restored successfully"
echo ""
