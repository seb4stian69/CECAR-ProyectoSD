#!/bin/bash
set -e

MASTER_HOST=${MASTER_HOST:-db-1}
MASTER_PORT=${MASTER_PORT:-5432}
REPLICATION_USER=${REPLICATION_USER:-replicator}
REPLICATION_PASSWORD=${REPLICATION_PASSWORD:-replicator_password}

echo "================================================"
echo "PostgreSQL Replica Entrypoint"
echo "Master: $MASTER_HOST:$MASTER_PORT"
echo "================================================"

# Si ya está configurado como réplica, iniciar normalmente
if [ -f "$PGDATA/standby.signal" ]; then
    echo "Already configured as replica. Starting PostgreSQL..."
    exec docker-entrypoint.sh postgres -c config_file=/etc/postgresql/postgresql.conf
fi

# Si el directorio tiene datos pero no es réplica, limpiar
if [ -d "$PGDATA" ] && [ "$(ls -A $PGDATA 2>/dev/null)" ]; then
    echo "Data directory exists. Cleaning for replication setup..."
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

echo "Base backup completed!"

# El flag -R ya crea standby.signal, pero lo creamos por seguridad
touch $PGDATA/standby.signal

echo "Replica setup complete! Starting PostgreSQL..."

# Iniciar PostgreSQL con el entrypoint normal
exec docker-entrypoint.sh postgres -c config_file=/etc/postgresql/postgresql.conf
