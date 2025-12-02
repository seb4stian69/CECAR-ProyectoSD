#!/bin/bash
set -e

# Script de inicialización de réplica PostgreSQL
# Crea la réplica desde el maestro usando pg_basebackup
# Este script es llamado por el entrypoint de PostgreSQL

MASTER_HOST=${MASTER_HOST:-db-1}
MASTER_PORT=${MASTER_PORT:-5432}
REPLICATION_USER=${REPLICATION_USER:-replicator}
REPLICATION_PASSWORD=${REPLICATION_PASSWORD:-replicator_password}

echo "================================================"
echo "Initializing PostgreSQL Replica"
echo "Master: $MASTER_HOST:$MASTER_PORT"
echo "================================================"

# Verificar si ya está configurado como réplica
if [ -f "$PGDATA/standby.signal" ]; then
    echo "Already configured as replica. Skipping initialization."
    exit 0
fi

# Si el directorio ya tiene datos pero no está configurado como réplica,
# limpiarlo para hacer el basebackup
if [ -s "$PGDATA/PG_VERSION" ]; then
    echo "Data directory exists but is not configured as replica."
    echo "Cleaning directory to setup replication..."
    rm -rf $PGDATA/*
fi

echo "Setting up replica from master..."

# Esperar a que el maestro esté disponible
echo "Waiting for master database to be ready..."
until PGPASSWORD=$REPLICATION_PASSWORD psql -h $MASTER_HOST -U $REPLICATION_USER -p $MASTER_PORT -d postgres -c '\q' 2>/dev/null; do
  echo "Master not ready yet. Waiting..."
  sleep 3
done

echo "Master is ready! Starting pg_basebackup..."

# Crear backup base desde el maestro
PGPASSWORD=$REPLICATION_PASSWORD pg_basebackup \
    -h $MASTER_HOST \
    -p $MASTER_PORT \
    -U $REPLICATION_USER \
    -D $PGDATA \
    -Fp \
    -Xs \
    -P \
    -R

echo "Base backup completed successfully!"

# Crear archivo standby.signal (PostgreSQL 12+)
touch $PGDATA/standby.signal

echo "Replica setup complete!"
echo "The PostgreSQL entrypoint will now start the database..."
