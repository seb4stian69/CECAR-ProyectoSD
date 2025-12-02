#!/bin/bash
set -e

# Script de inicialización del maestro PostgreSQL
# Crea el usuario de replicación

echo "Initializing PostgreSQL Master..."

# Esperar a que PostgreSQL esté listo
until pg_isready -U postgres; do
  echo "Waiting for PostgreSQL to be ready..."
  sleep 2
done

echo "PostgreSQL is ready. Creating replication user..."

# Crear usuario de replicación si no existe
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
    DO \$\$
    BEGIN
        IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'replicator') THEN
            CREATE ROLE replicator WITH REPLICATION PASSWORD 'replicator_password' LOGIN;
            RAISE NOTICE 'Replication user "replicator" created successfully';
        ELSE
            RAISE NOTICE 'Replication user "replicator" already exists';
        END IF;
    END
    \$\$;
EOSQL

echo "Master initialization complete!"
