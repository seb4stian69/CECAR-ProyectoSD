# Sistema E-Commerce de Alta Disponibilidad

>  Un sistema distribuido listo para producción con replicación PostgreSQL, segmentación de red, balanceo de carga y características de seguridad completas.

[![Docker](https://img.shields.io/badge/Docker-20.10+-blue.svg)](https://www.docker.com/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15-blue.svg)](https://www.postgresql.org/)
[![HAProxy](https://img.shields.io/badge/HAProxy-2.9-red.svg)](https://www.haproxy.org/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

---

## Tabla de Contenidos

- [Descripción General](#descripción-general)
- [Arquitectura](#arquitectura)
- [Características Principales](#características-principales)
- [Inicio Rápido](#inicio-rápido)
- [Seguridad de Red](#seguridad-de-red)
- [Replicación de Base de Datos](#replicación-de-base-de-datos)
- [Balanceo de Carga](#balanceo-de-carga)
- [Scripts de Gestión](#scripts-de-gestión)
- [Monitoreo y Pruebas](#monitoreo-y-pruebas)
- [Solución de Problemas](#solución-de-problemas)
- [Configuración Avanzada](#configuración-avanzada)

---

## Descripción General

Este proyecto implementa una plataforma de e-commerce de alta disponibilidad usando **Spree Commerce** (Rails) con:

- **Arquitectura de 3 capas** con segmentación de red
- **Replicación en streaming de PostgreSQL** (1 maestro + 3 réplicas)
- **Balanceadores de carga HAProxy** para todas las capas
- **Seguridad de red** con DMZ y red interna aislada
- **Protección de firewall** usando nftables
- **Verificaciones de salud automatizadas** y capacidades de failover

**Infraestructura Total:** 14 contenedores
- 4 nodos de base de datos (1 maestro + 3 réplicas)
- 3 nodos de backend (Rails/Spree)
- 3 nodos de frontend (Angular)
- 3 balanceadores de carga (HAProxy)
- 1 caché Redis

---

## Arquitectura

### Visión General del Sistema

```
                         INTERNET
                            |
                    [HOST FIREWALL]
                      (nftables)
                            |
        ┌───────────────────┼───────────────────┐
        |                   |                   |
     :8080              :3000              :5432
  lb-frontend        lb-backend            lb-db
        |                   |                   |
┌───────▼─────────────────────────────────────────────┐
│              DMZ NETWORK (172.20.0.0/16)            │
│                                                      │
│  Frontend (3)    Backend (3)        Redis           │
│  172.20.0.51-53  172.20.0.31-33  172.20.0.70       │
│                       |                              │
└───────────────────────┼──────────────────────────────┘
                        |
              [FIREWALL RULES]
              DMZ → Internal: PERMITIDO
              Internal → DMZ: BLOQUEADO
                        |
┌───────────────────────▼──────────────────────────────┐
│         INTERNAL NETWORK (172.30.0.0/16)             │
│              (AISLADA - Sin Internet)                │
│                                                      │
│  db-1 (Master)    db-2 (Replica)    db-3 (Replica) │
│  172.30.0.11      172.30.0.12       172.30.0.13     │
│                   db-4 (Replica)                    │
│                   172.30.0.14                        │
└──────────────────────────────────────────────────────┘
```

### Segmentación de Red

| Red | Subred | Propósito | Acceso a Internet |
|---------|--------|---------|-----------------|
| **DMZ** | 172.20.0.0/16 | Frontend, Backend, Balanceadores de Carga, Redis | Sí (vía NAT) |
| **Internal** | 172.30.0.0/16 | Clúster de base de datos (aislado) | No (internal: true) |

**Componentes con Doble NIC:**
- **Nodos Backend**: Conectados tanto a DMZ como a Internal (actúan como proxy seguro)
- **lb-db**: Conecta las redes DMZ e Internal

---

## Características Principales

### Alta Disponibilidad

- **Tolerancia a fallo N-1** - El sistema continúa operando siempre que al menos 1 nodo por capa esté activo
- **Verificaciones de salud automáticas** - Verificación dual con Docker y HAProxy
- **Distribución de carga Round-Robin** - Distribución uniforme de tráfico entre todos los nodos
- **Degradación elegante** - Retorna 503 solo cuando todos los nodos están caídos

### Replicación de Base de Datos

- **PostgreSQL Streaming Replication** - Arquitectura Master-Slave (1+3)
- **Hot Standby** - Las réplicas aceptan consultas de lectura durante la replicación
- **Replicación asíncrona** - Mejor rendimiento con un lag aceptable (<5s)
- **Sincronización automática** - Las réplicas se recuperan automáticamente después de una caída
- **WAL streaming** - Transmisión continua de Write-Ahead Log

### Seguridad de Red

- **Defensa en Profundidad** - Múltiples capas de seguridad
- **Aislamiento DMZ** - Servicios públicos en red separada
- **Aislamiento de base de datos** - Sin acceso a internet para la capa de base de datos
- **Protección de firewall** - nftables con lista blanca de IPs
- **Mínimo privilegio** - Puerto 80 cerrado por defecto
- **Filtrado con estado** - Seguimiento y validación de conexiones

### Balanceo de Carga

- **HAProxy** - Balanceador de carga estándar de la industria
- **Verificaciones de salud** - Cada 2-5 segundos por capa
- **Algoritmo Round-Robin** - Distribución justa
- **Failover automático** - Redirige tráfico de nodos fallidos
- **Dashboard de estadísticas** - Monitoreo en tiempo real

---

## Inicio Rápido

### Requisitos Previos

- Docker 20.10+
- Docker Compose 3.9+
- 8GB RAM mínimo
- 4 núcleos de CPU mínimo
- Linux kernel 5.0+ (para nftables)

### Instalación

```bash
# 1. Clona el repositorio
cd /home/sebastian/devspace/proyecto-sd

# 2. Inicia todo el stack
./ha-deploy.sh

# Espera ~2-3 minutos para que todos los servicios estén listos
```

### Verificación

```bash
# Verifica el estado de todos los servicios
./check-health.sh

# Verifica la replicación de la base de datos
./verify-replication.sh

# Verifica la segmentación de red
./verify-network-segmentation.sh
```

### Puntos de Acceso

| Servicio | URL | Credenciales |
|---------|-----|-------------|
| **Frontend** | http://localhost:8080 | - |
| **Backend API** | http://localhost:3000 | - |
| **Panel Admin** | http://localhost:8080/admin | spree@example.com / spree123 |
| **Base de Datos** | localhost:5432 | postgres / postgres |
| **Frontend Stats** | http://localhost:8406 | - |
| **Backend Stats** | http://localhost:8405 | - |
| **Database Stats** | http://localhost:8404 | - |

---

## Seguridad de Red

### Configuración del Firewall

**Habilitar firewall (requiere root):**
```bash
sudo ./enable-firewall.sh
```

**Administrar puerto 80:**
```bash
# Abrir puerto 80 (redirección HTTP a 8080)
sudo ./open-port-80.sh

# Cerrar puerto 80
sudo ./close-port-80.sh
```

### Reglas del Firewall

#### Cadena INPUT (Tráfico hacia el host)

**Política por Defecto:** DROP (denegar todo)

**Permitido:**
- SSH (puerto 22) - Desde cualquier IP
- Puertos DMZ (8080, 3000, 5432, 8404-8406) - Solo desde 192.168.1.10
- Tráfico interno de Docker (172.20.0.0/16, 172.30.0.0/16)
- Interfaz loopback
- Conexiones establecidas/relacionadas

#### Cadena FORWARD (Tráfico entre redes)

**Política por Defecto:** DROP (denegar todo)

**Permitido:**
- DMZ → Internal (el backend puede acceder a la base de datos)
- Internal → DMZ (solo respuestas establecidas/relacionadas)

**Bloqueado:**
- Internal → DMZ (nuevas conexiones - previene exfiltración de datos)

### Validación de Seguridad

```bash
# Verifica que la red Internal está aislada
docker exec db-1 ping -c 3 8.8.8.8
# Esperado: Network is unreachable

# Verifica que Backend puede acceder a la Base de Datos
docker exec spree-backend-1 nc -zv lb-db 5432
# Esperado: Connection succeeded

# Verifica que Frontend no puede acceder directamente a la Base de Datos
timeout 3 docker exec frontend-1 nc -zv db-1 5432
# Esperado: Connection timeout (CORRECTO - bloqueado por aislamiento de red)
```

### Puertos Expuestos

| Puerto | Servicio | Acceso Desde | Propósito |
|------|---------|-------------|---------|
| 22 | SSH | Cualquier IP | Gestión del servidor |
| 80 | HTTP (cerrado) | 192.168.1.10 | HTTP de producción (opcional) |
| 8080 | Frontend | 192.168.1.10 | Aplicación web |
| 3000 | Backend | 192.168.1.10 | Acceso API |
| 5432 | PostgreSQL | 192.168.1.10 | Acceso base de datos |
| 8404 | HAProxy Stats | 192.168.1.10 | Estadísticas LB de base de datos |
| 8405 | HAProxy Stats | 192.168.1.10 | Estadísticas LB de backend |
| 8406 | HAProxy Stats | 192.168.1.10 | Estadísticas LB de frontend |

---

## Replicación de Base de Datos

### Arquitectura

```
                  ┌──────────────┐
                  │   HAProxy    │
                  │   (lb-db)    │
                  └──────┬───────┘
                         │
       ┌─────────────────┼─────────────────┬───────────┐
       │ (ESCRITURAS)    │ (LECTURAS)      │ (LECTURAS)│ (LECTURAS)
       ▼                 ▼                 ▼           ▼
    ┌──────┐          ┌──────┐          ┌──────┐   ┌──────┐
    │ db-1 │─stream──►│ db-2 │          │ db-3 │   │ db-4 │
    │      │          │      │          │      │   │      │
    │MASTER│◄feedback─│SLAVE │          │SLAVE │   │SLAVE │
    │ (RW) │          │ (RO) │          │ (RO) │   │ (RO) │
    └──┬───┘          └──────┘          └──────┘   └──────┘
       │                                    ▲           ▲
       └────────────streaming replication──┴───────────┘
```

### Nodo Maestro (db-1)

- **IP:** 172.30.0.11
- **Rol:** Lectura-Escritura
- **Capacidades:**
  - Acepta todas las operaciones SQL (SELECT, INSERT, UPDATE, DELETE, CREATE, DROP)
  - Transmite WAL (Write-Ahead Log) a las réplicas
  - Gestiona credenciales de usuario de replicación

### Nodos Réplica (db-2, db-3, db-4)

- **IPs:** 172.30.0.12, 172.30.0.13, 172.30.0.14
- **Rol:** Solo Lectura (Hot Standby)
- **Capacidades:**
  - Aceptan solo consultas SELECT
  - Reciben el flujo WAL del maestro
  - Pueden ser promovidas a maestro si es necesario
  - Recuperación automática después de una caída

### Configuración de Replicación

| Parámetro | Valor | Descripción |
|-----------|-------|-------------|
| Tipo | Streaming Replication | Transmisión WAL sobre TCP |
| Modo | Asíncrono | Mejor rendimiento, lag aceptable |
| Hot Standby | Habilitado | Las réplicas sirven consultas de lectura |
| WAL Level | replica | Suficiente para replicación |
| WAL Senders | 8 | Soporta 3 réplicas + 3 pg_basebackup |
| WAL Keep Size | 160MB | Retención mínima de WAL |

### Pruebas de Replicación

**Verificación automatizada:**
```bash
./verify-replication.sh
```

**Salida esperada:**
```
✓ db-1 is running as MASTER
✓ 3 replicas connected to master
✓ db-2 is running in STANDBY mode (lag: <3s)
✓ db-3 is running in STANDBY mode (lag: <3s)
✓ db-4 is running in STANDBY mode (lag: <3s)
✓ Data replicated successfully!
```

**Prueba manual:**
```bash
# Conecta al shell de base de datos
./db-shell.sh

# Selecciona: 1 (maestro)
# En psql:
CREATE TABLE test_replication (id INT, data TEXT);
INSERT INTO test_replication VALUES (1, 'Hello from master');

# En otra terminal:
echo "2" | ./db-shell.sh  # Conecta a la réplica db-2

# En psql:
SELECT * FROM test_replication;
# Debería mostrar: 1 | Hello from master
```

### Script de Demo de Base de Datos

**Demo automatizada para presentaciones:**
```bash
./demo-profesor-db.sh
```

**Lo que demuestra:**
1. Explica la tecnología de replicación en streaming de PostgreSQL
2. Crea datos de prueba en el maestro
3. Verifica la replicación en todas las réplicas
4. Detiene las réplicas una por una (el sistema continúa funcionando)
5. Restaura las réplicas y verifica la sincronización automática
6. Confirma que todos los datos históricos están presentes en todos los nodos

---

## Balanceo de Carga

### Configuración de HAProxy

Las tres capas (Frontend, Backend, Base de Datos) usan **HAProxy** con el algoritmo **round-robin**.

### Algoritmo Round-Robin

**Distribución:** Cada solicitud va al siguiente servidor en secuencia.

**Ejemplo con 9 solicitudes:**
```
Solicitud 1 → Servidor 1
Solicitud 2 → Servidor 2
Solicitud 3 → Servidor 3
Solicitud 4 → Servidor 1  (el ciclo se repite)
Solicitud 5 → Servidor 2
Solicitud 6 → Servidor 3
Solicitud 7 → Servidor 1
Solicitud 8 → Servidor 2
Solicitud 9 → Servidor 3

Resultado: 33% - 33% - 33% (distribución perfecta)
```

### Configuración de Verificación de Salud

| Capa | Tipo de Verificación | Intervalo | Timeout | Reintentos |
|------|-----------|----------|---------|---------|
| **Frontend** | HTTP GET / | 2s | 2s | 3 |
| **Backend** | HTTP GET / | 3s | 3s | 3 |
| **Database** | TCP check | 3s | 3s | 3 |

### Pruebas de Balanceo de Carga

**Demo visual (recomendada para presentaciones):**
```bash
./demo-live-roundrobin.sh backend 15
```

**Prueba de estrés con estadísticas:**
```bash
./stress-test-roundrobin.sh backend 30
```

**Salida esperada:**
```
╔══════════════════════════════════════════════════════╗
║              DISTRIBUTION ANALYSIS                   ║
╚══════════════════════════════════════════════════════╝

  backend-1        10 requests (33%) [████████████████]
  backend-2        10 requests (33%) [████████████████]
  backend-3        10 requests (34%) [████████████████]

Expected distribution with round-robin: ~33% per server
✓ Round-robin is working correctly!
```

### Monitoreo de Distribución de Carga

**Logs en tiempo real con códigos de color:**
```bash
# Terminal 1: Observa los logs de HAProxy
./tail-haproxy-logs.sh backend

# Terminal 2: Genera tráfico
for i in {1..10}; do curl -s http://localhost:3000/ > /dev/null; sleep 0.5; done
```

**Dashboard web:**
- Estadísticas de Frontend: http://localhost:8406
- Estadísticas de Backend: http://localhost:8405
- Estadísticas de Database: http://localhost:8404

---

## Scripts de Gestión

### Despliegue y Gestión del Sistema

| Script | Descripción |
|--------|-------------|
| `./ha-deploy.sh` | Inicia todo el stack HA (14 contenedores) |
| `./ha-restore.sh` | Restaura todos los nodos detenidos |
| `./check-health.sh` | Verificación de salud completa de todos los servicios |
| `./cleanMyDock.sh` | Limpia todos los contenedores y volúmenes (DESTRUCTIVO) |
| `./cleanMyDockNoImg.sh` | Limpia contenedores/volúmenes pero mantiene imágenes |

### Pruebas de Alta Disponibilidad

| Script | Descripción |
|--------|-------------|
| `./ha-test.sh backend` | Prueba HA automatizada para backend (detiene nodos 1 por 1) |
| `./ha-test.sh frontend` | Prueba HA automatizada para frontend |
| `./ha-test.sh db` | Prueba HA automatizada para base de datos |

### Gestión de Base de Datos

| Script | Descripción |
|--------|-------------|
| `./verify-replication.sh` | Verifica el estado de replicación de PostgreSQL |
| `./demo-profesor-db.sh` | Demo automatizada de replicación de base de datos |
| `./db-shell.sh` | Shell interactivo para conectar a cualquier nodo DB |
| `./test-db-roundrobin.sh` | Prueba la distribución round-robin para base de datos |

### Red y Seguridad

| Script | Descripción |
|--------|-------------|
| `./enable-firewall.sh` | Habilita el firewall nftables (requiere sudo) |
| `./disable-firewall.sh` | Deshabilita el firewall nftables (requiere sudo) |
| `./open-port-80.sh` | Abre el puerto HTTP 80 con NAT a 8080 (requiere sudo) |
| `./close-port-80.sh` | Cierra el puerto HTTP 80 (requiere sudo) |
| `./verify-network-segmentation.sh` | Valida la arquitectura de red de 3 capas |

### Monitoreo de Balanceo de Carga

| Script | Descripción |
|--------|-------------|
| `./demo-live-roundrobin.sh [tier] [count]` | Demo visual con salida codificada por colores |
| `./stress-test-roundrobin.sh [tier] [count]` | Prueba de estrés con estadísticas |
| `./watch-round-robin.sh [tier] [count]` | Monitoreo progresivo |
| `./tail-haproxy-logs.sh [tier]` | Logs de HAProxy en tiempo real con colores |

### Depuración

| Script | Descripción |
|--------|-------------|
| `./debug-backends.sh` | Diagnóstico detallado de backend |

---

## Monitoreo y Pruebas

### Verificaciones de Salud

**Healthchecks nativos de Docker:**
- **Backends:** HTTP GET http://localhost:3000/ cada 10s
- **Frontends:** HTTP GET http://localhost:80/ cada 10s
- **Database:** pg_isready cada 5s
- **Redis:** redis-cli ping cada 5s

**Healthchecks de HAProxy:**
- **Backends:** Verificación HTTP cada 3s
- **Frontends:** Verificación HTTP cada 2s
- **Database:** Verificación TCP cada 3s

### Estado del Sistema

```bash
# Verificación de salud completa
./check-health.sh

# Estado de contenedores Docker
docker ps --format "table {{.Names}}\t{{.Status}}"

# Ver solo contenedores no saludables
docker ps --filter "health=unhealthy"

# Ver estadísticas de HAProxy
curl -s http://localhost:8405/;csv | grep backend
```

### Pruebas de Alta Disponibilidad

**Prueba HA paso a paso:**

```bash
# 1. Verifica el estado inicial (todos los nodos UP)
./check-health.sh

# 2. Abre las estadísticas de HAProxy en el navegador
open http://localhost:8405

# 3. Ejecuta la prueba HA automatizada
./ha-test.sh backend

# 4. Observa:
# - El sistema continúa funcionando con 2 nodos
# - El sistema continúa funcionando con 1 nodo
# - El sistema falla solo cuando los 3 nodos están caídos (503)
# - Los nodos se restauran uno por uno
# - La distribución round-robin vuelve a 33-33-33
```

**Prueba manual de failover:**

```bash
# Terminal 1: Monitorea logs
./tail-haproxy-logs.sh backend

# Terminal 2: Detén un nodo
docker stop spree-backend-1

# Terminal 3: Envía solicitudes
./stress-test-roundrobin.sh backend 10

# Esperado: Tráfico redistribuido a backend-2 y backend-3 (50-50)

# Restaura el nodo
docker start spree-backend-1
sleep 10

# Verifica la recuperación
./stress-test-roundrobin.sh backend 15
# Esperado: De vuelta a distribución 33-33-33
```

### Pruebas de Replicación de Base de Datos

**Prueba automatizada:**
```bash
./verify-replication.sh
```

**Prueba de escritura:**
```bash
# Conecta al maestro
echo "1" | ./db-shell.sh

# Inserta datos de prueba (en psql)
CREATE TABLE ha_test (id INT, node TEXT, timestamp TIMESTAMP DEFAULT NOW());
INSERT INTO ha_test VALUES (1, 'master', NOW());

# Conecta a la réplica
echo "2" | ./db-shell.sh

# Verifica la replicación (en psql)
SELECT * FROM ha_test;
# Debería mostrar los datos del maestro

# Intenta escribir en la réplica (debería fallar)
INSERT INTO ha_test VALUES (2, 'replica', NOW());
# Esperado: ERROR: cannot execute INSERT in a read-only transaction
```

---

## Solución de Problemas

### Problemas Comunes

#### Frontend No Carga

**Síntomas:** El navegador muestra error de conexión o timeout

**Diagnóstico:**
```bash
# Verifica el estado de los contenedores
docker ps | grep frontend

# Verifica los healthchecks
docker ps --filter "name=frontend" --format "table {{.Names}}\t{{.Status}}"

# Ver logs
docker logs frontend-1
docker logs lb-frontend

# Prueba el endpoint directamente
curl -I http://localhost:8080
```

**Soluciones:**
```bash
# Reinicia los nodos de frontend
docker-compose -f docker-compose.ha.yml restart frontend-1 frontend-2 frontend-3

# Reinicia el balanceador de carga
docker restart lb-frontend

# Verifica las estadísticas de HAProxy
open http://localhost:8406
```

#### Backend Retorna 503

**Síntomas:** La API retorna "503 Service Unavailable"

**Diagnóstico:**
```bash
# Verifica el estado del backend
./check-health.sh

# Ver logs del backend
docker logs spree-backend-1

# Verifica la conectividad de la base de datos desde el backend
docker exec spree-backend-1 nc -zv lb-db 5432

# Ver estadísticas de backend de HAProxy
curl -s http://localhost:8405/;csv | grep backend
```

**Soluciones:**
```bash
# Verifica si los backends están marcados como DOWN en HAProxy
open http://localhost:8405

# Reinicia los backends
docker-compose -f docker-compose.ha.yml restart spree-backend-1 spree-backend-2 spree-backend-3

# Verifica la conexión a la base de datos
docker exec spree-backend-1 psql -h lb-db -U postgres -d spree_starter_development -c "SELECT 1;"

# Ver logs de inicio
docker logs spree-backend-1 --tail 100
```

#### Base de Datos No Acepta Conexiones

**Síntomas:** El backend no puede conectarse a la base de datos

**Diagnóstico:**
```bash
# Verifica los contenedores de PostgreSQL
docker ps | grep db-

# Prueba la preparación de PostgreSQL
docker exec db-1 pg_isready -U postgres

# Verifica el estado de replicación
./verify-replication.sh

# Ver logs de base de datos
docker logs db-1 --tail 50
```

**Soluciones:**
```bash
# Reinicia el clúster de base de datos
docker-compose -f docker-compose.ha.yml restart db-1 db-2 db-3 db-4

# Reinicia el balanceador de carga de base de datos
docker restart lb-db

# Recrea la base de datos (DESTRUCTIVO - pierde datos)
docker-compose -f docker-compose.ha.yml down
docker volume rm proyecto-sd_postgres-data-1 proyecto-sd_postgres-data-2 proyecto-sd_postgres-data-3 proyecto-sd_postgres-data-4
docker-compose -f docker-compose.ha.yml up -d
```

#### Replicación No Funciona

**Síntomas:** Los datos del maestro no aparecen en las réplicas

**Diagnóstico:**
```bash
# Verifica el estado de replicación
./verify-replication.sh

# Verifica las réplicas conectadas en el maestro
docker exec db-1 psql -U postgres -c "SELECT * FROM pg_stat_replication;"

# Verifica el estado de la réplica
docker exec db-2 psql -U postgres -c "SELECT pg_is_in_recovery();"
# Debería retornar 't' para réplicas

# Verifica el lag de replicación
docker exec db-2 psql -U postgres -c "SELECT now() - pg_last_xact_replay_timestamp() AS lag;"
```

**Soluciones:**
```bash
# Reinicia la réplica
docker restart db-2

# Reconstruye la réplica desde cero (si hay corrupción)
docker stop db-2
docker volume rm proyecto-sd_postgres-data-2
docker start db-2

# Ver logs de la réplica para errores
docker logs db-2 --tail 100
```

#### Firewall Bloqueando Conexiones

**Síntomas:** No se puede acceder a los servicios desde IP externa

**Diagnóstico:**
```bash
# Verifica si el firewall está habilitado
sudo systemctl status nftables

# Ver reglas actuales
sudo nft list ruleset

# Verifica si el puerto está abierto
sudo nft list table inet filter | grep 8080
```

**Soluciones:**
```bash
# Deshabilita temporalmente el firewall (para pruebas)
sudo ./disable-firewall.sh

# Agrega tu IP a la lista blanca
# Edita nftables.conf y agrega:
# ip saddr YOUR_IP_HERE accept

# Recarga el firewall
sudo nft -f /etc/nftables.conf

# Abre el puerto 80 si es necesario
sudo ./open-port-80.sh
```

#### Problemas de Aislamiento de Red

**Síntomas:** La base de datos puede acceder a internet (problema de seguridad)

**Diagnóstico:**
```bash
# Verifica que la red interna está aislada
docker network inspect proyecto-sd_internal_net --format '{{.Internal}}'
# Debería retornar: true

# Prueba desde la base de datos (debería fallar)
docker exec db-1 ping -c 3 8.8.8.8
# Esperado: Network is unreachable
```

**Soluciones:**
```bash
# Recrea las redes con la configuración correcta
docker-compose -f docker-compose.ha.yml down
docker network rm proyecto-sd_internal_net
docker-compose -f docker-compose.ha.yml up -d
```

### Problemas de Rendimiento

#### Alto Lag de Replicación

**Síntomas:** Las réplicas están más de 10s detrás del maestro

**Diagnóstico:**
```bash
# Verifica el lag en cada réplica
docker exec db-2 psql -U postgres -c "SELECT now() - pg_last_xact_replay_timestamp() AS lag;"
docker exec db-3 psql -U postgres -c "SELECT now() - pg_last_xact_replay_timestamp() AS lag;"
docker exec db-4 psql -U postgres -c "SELECT now() - pg_last_xact_replay_timestamp() AS lag;"

# Verifica las estadísticas del emisor WAL
docker exec db-1 psql -U postgres -c "SELECT * FROM pg_stat_replication;"
```

**Soluciones:**
- Incrementa los recursos del sistema (CPU, RAM)
- Verifica la latencia de red entre contenedores
- Considera cambiar a replicación síncrona para datos críticos
- Ajusta `max_wal_senders` y `wal_keep_size` en postgresql.conf

#### Tiempos de Respuesta Lentos

**Síntomas:** Las solicitudes tardan varios segundos

**Diagnóstico:**
```bash
# Verifica el uso de recursos de los contenedores
docker stats

# Ver tiempos de respuesta de HAProxy
curl -s http://localhost:8405/;csv | awk -F',' '{print $2, $6}'

# Verifica logs del backend para consultas lentas
docker logs spree-backend-1 | grep "Completed"
```

**Soluciones:**
- Escala horizontalmente (agrega más nodos)
- Optimiza las consultas de base de datos
- Incrementa los límites de recursos de los contenedores
- Agrega connection pooling de base de datos (PgBouncer)

### Logs

**Ver logs de servicios:**
```bash
# Todos los servicios
docker-compose -f docker-compose.ha.yml logs

# Servicio específico
docker logs -f spree-backend-1

# Últimas N líneas
docker logs --tail 100 db-1

# Con marcas de tiempo
docker logs -t frontend-1
```

**Logs de HAProxy con códigos de color:**
```bash
# Menú interactivo
./tail-haproxy-logs.sh

# Acceso directo
./tail-haproxy-logs.sh backend   # Capa Backend
./tail-haproxy-logs.sh frontend  # Capa Frontend
./tail-haproxy-logs.sh db        # Capa Database
```

---

## Configuración Avanzada

### Escalado

**Agregar un cuarto nodo de backend:**

1. Edita `docker-compose.ha.yml`:
```yaml
spree-backend-4:
  build:
    context: ./spree_starter
    dockerfile: Dockerfile
  container_name: spree-backend-4
  environment:
    DATABASE_URL: postgresql://postgres:postgres@lb-db:5432/spree_starter_development
    REDIS_URL: redis://redis:6379/0
    RAILS_ENV: development
  networks:
    dmz_net:
      ipv4_address: 172.20.0.34
    internal_net:
      ipv4_address: 172.30.0.34
  depends_on:
    lb-db:
      condition: service_started
    redis:
      condition: service_healthy
  command: bundle exec rails server -b 0.0.0.0 -p 3000
```

2. Edita `ha-config/backend/haproxy.cfg`:
```haproxy
backend be-backend
    balance roundrobin
    option httpchk GET /
    server backend-1 spree-backend-1:3000 check inter 3s fall 3 rise 2
    server backend-2 spree-backend-2:3000 check inter 3s fall 3 rise 2
    server backend-3 spree-backend-3:3000 check inter 3s fall 3 rise 2
    server backend-4 spree-backend-4:3000 check inter 3s fall 3 rise 2
```

3. Reinicia:
```bash
docker-compose -f docker-compose.ha.yml up -d
```

### Reglas Personalizadas de Firewall

**Edita `/home/sebastian/devspace/proyecto-sd/nftables.conf`:**

```nftables
# Agrega IP personalizada a la lista blanca
tcp dport { 8080, 3000, 5432, 8404, 8405, 8406 } ip saddr { 192.168.1.10, YOUR_IP_HERE } accept

# Agrega puerto personalizado
tcp dport 8888 ip saddr 192.168.1.10 accept
```

**Aplica los cambios:**
```bash
sudo nft -f /etc/nftables.conf
```

### Variables de Entorno

**Configuración de backend (docker-compose.ha.yml):**

```yaml
environment:
  DATABASE_URL: postgresql://postgres:postgres@lb-db:5432/spree_starter_development
  REDIS_URL: redis://redis:6379/0
  RAILS_ENV: development  # Cambia a 'production' para producción
  SECRET_KEY_BASE: your-secret-key-here
  OAUTH_CLIENT_ID: your-oauth-client-id
```

### Ajuste de PostgreSQL

**Configuración del maestro (`db-config/master/postgresql.conf`):**

```ini
# Replicación
wal_level = replica
max_wal_senders = 8              # Incrementa para más réplicas
wal_keep_size = 160MB            # Incrementa para mayor retención

# Rendimiento
shared_buffers = 256MB           # 25% de RAM
effective_cache_size = 1GB       # 50-75% de RAM
max_connections = 100
work_mem = 4MB
maintenance_work_mem = 64MB

# Replicación síncrona (para cero pérdida de datos)
synchronous_commit = on          # Cambia a 'on' para modo síncrono
synchronous_standby_names = '*'  # Descomenta para modo síncrono
```

### Ajuste de HAProxy

**Edita `ha-config/backend/haproxy.cfg`:**

```haproxy
backend be-backend
    balance roundrobin           # Algoritmo: roundrobin, leastconn, source
    option httpchk GET /         # Endpoint de verificación de salud

    # Límites de conexión
    maxconn 1000                 # Conexiones simultáneas máximas

    # Timeouts
    timeout connect 5s
    timeout server 30s
    timeout queue 30s

    # Sesiones persistentes (si es necesario)
    # cookie SERVERID insert indirect nocache

    # Definiciones de servidor
    server backend-1 spree-backend-1:3000 check inter 3s fall 3 rise 2
    server backend-2 spree-backend-2:3000 check inter 3s fall 3 rise 2
    server backend-3 spree-backend-3:3000 check inter 3s fall 3 rise 2
```

### Configuración SSL/TLS

**Para habilitar HTTPS (recomendado para producción):**

1. Genera certificados:
```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/haproxy.key \
  -out /etc/ssl/certs/haproxy.crt

cat /etc/ssl/certs/haproxy.crt /etc/ssl/private/haproxy.key > /etc/ssl/haproxy.pem
```

2. Edita la configuración de HAProxy:
```haproxy
frontend fe-frontend
    bind *:443 ssl crt /etc/ssl/haproxy.pem
    bind *:80
    http-request redirect scheme https unless { ssl_fc }
```

---

## Estructura del Proyecto

```
proyecto-sd/
├── docker-compose.ha.yml          # Archivo compose principal con arquitectura HA
│
├── ha-config/                     # Configuraciones de HAProxy
│   ├── frontend/
│   │   ├── haproxy.cfg           # Configuración del balanceador de carga de frontend
│   │   └── 503.http              # Página de error 503 personalizada
│   ├── backend/
│   │   ├── haproxy.cfg           # Configuración del balanceador de carga de backend
│   │   └── 503.http              # Página de error 503 personalizada
│   └── database/
│       └── haproxy.cfg            # Configuración del balanceador de carga de base de datos
│
├── db-config/                     # Configuraciones de PostgreSQL
│   ├── master/
│   │   ├── postgresql.conf       # Configuración PostgreSQL del maestro
│   │   ├── pg_hba.conf           # Configuración de autenticación
│   │   └── init-master.sh        # Script de inicialización del maestro
│   └── replica/
│       ├── postgresql.conf       # Configuración PostgreSQL de réplica
│       ├── init-replica.sh       # Script de inicialización de réplica
│       └── entrypoint-replica.sh # Entrypoint de réplica
│
├── spree_starter/                 # Aplicación Rails de backend
│   ├── Dockerfile
│   └── ...
│
├── spree_frontend/                # Aplicación Angular de frontend
│   ├── Dockerfile
│   └── ...
│
├── nftables.conf                  # Configuración de firewall
│
├── Scripts - Despliegue
│   ├── ha-deploy.sh              # Despliega todo el stack HA
│   ├── ha-restore.sh             # Restaura todos los nodos
│   ├── cleanMyDock.sh            # Limpia todo
│   └── cleanMyDockNoImg.sh       # Limpia pero mantiene imágenes
│
├── Scripts - Base de Datos
│   ├── verify-replication.sh     # Verifica replicación de DB
│   ├── demo-profesor-db.sh       # Demo automatizada de DB
│   ├── db-shell.sh               # Shell interactivo de DB
│   └── test-db-roundrobin.sh     # Prueba balanceo de carga de DB
│
├── Scripts - Red y Seguridad
│   ├── enable-firewall.sh        # Habilita firewall nftables
│   ├── disable-firewall.sh       # Deshabilita firewall
│   ├── open-port-80.sh           # Abre puerto HTTP 80
│   ├── close-port-80.sh          # Cierra puerto HTTP 80
│   └── verify-network-segmentation.sh  # Valida redes
│
├── Scripts - Monitoreo y Pruebas
│   ├── check-health.sh           # Verificación de salud completa
│   ├── ha-test.sh                # Pruebas HA automatizadas
│   ├── debug-backends.sh         # Diagnóstico de backend
│   ├── demo-live-roundrobin.sh   # Demo visual de balanceo de carga
│   ├── stress-test-roundrobin.sh # Prueba de estrés de balanceo de carga
│   ├── watch-round-robin.sh      # Monitoreo progresivo
│   └── tail-haproxy-logs.sh      # Logs de HAProxy en tiempo real
│
└── Documentación
    ├── README.md                  # Este archivo
    ├── RESUMEN-FINAL.md          # Resumen final (Español)
    ├── README-HA.md              # Guía de arquitectura HA
    ├── SEGURIDAD-RED.md          # Seguridad de red (Español)
    ├── VALIDACION-3-REDES.md     # Validación de red (Español)
    ├── IMPLEMENTACION-SEGURIDAD.md  # Implementación de seguridad
    ├── DATABASE-REPLICATION.md   # Guía de replicación de base de datos
    ├── GUIA-DEMO-PROFESOR.md     # Guía de demo para profesor (Español)
    ├── GUIA-DB-SHELL.md          # Guía de shell de base de datos (Español)
    ├── HEALTHCHECKS.md           # Documentación de verificaciones de salud
    ├── QUICK-REFERENCE.md        # Guía de referencia rápida
    ├── DEMO-ROUND-ROBIN.md       # Guía de demo de round-robin
    ├── CHEAT-SHEET.txt           # Hoja de trucos de comandos rápidos
    └── CHANGELOG-healthchecks.md # Registro de cambios de healthchecks
```

---

## Documentación

### Documentación en Español

- **RESUMEN-FINAL.md** - Resumen completo del sistema
- **SEGURIDAD-RED.md** - Guía técnica de seguridad de red
- **VALIDACION-3-REDES.md** - Validación de red de 3 capas
- **IMPLEMENTACION-SEGURIDAD.md** - Guía rápida de implementación de seguridad
- **GUIA-DEMO-PROFESOR.md** - Guía de demostración para profesor
- **GUIA-DB-SHELL.md** - Guía de uso del shell de base de datos

### Documentación en Inglés

- **README-HA.md** - Arquitectura de alta disponibilidad
- **DATABASE-REPLICATION.md** - Replicación de PostgreSQL
- **HEALTHCHECKS.md** - Verificaciones de salud y monitoreo
- **QUICK-REFERENCE.md** - Referencia rápida de scripts
- **DEMO-ROUND-ROBIN.md** - Demostración de balanceo de carga
- **CHANGELOG-healthchecks.md** - Registro de cambios de healthchecks

---

## Requisitos del Sistema

### Mínimo

- **CPU:** 4 núcleos
- **RAM:** 8GB
- **Disco:** 20GB de espacio libre
- **SO:** Linux (Ubuntu 20.04+, Arch Linux, CentOS 8+)
- **Docker:** 20.10+
- **Docker Compose:** 3.9+

### Recomendado

- **CPU:** 8 núcleos
- **RAM:** 16GB
- **Disco:** 50GB SSD
- **SO:** Linux kernel 5.0+ (para nftables)
- **Red:** Red interna de 1Gbps

### Para Producción

- **CPU:** 16+ núcleos
- **RAM:** 32GB+
- **Disco:** 100GB+ SSD con RAID
- **Backup:** Respaldos automatizados diarios
- **Monitoreo:** Prometheus + Grafana
- **SSL/TLS:** Certificados válidos
- **Firewall:** Firewall de hardware + nftables

---

## Mejores Prácticas de Seguridad

1. **Cambia las contraseñas por defecto** en producción
2. **Usa variables de entorno** para secretos (no codificados)
3. **Habilita SSL/TLS** para todas las conexiones externas
4. **Limita el acceso por IP** vía lista blanca de firewall
5. **Respaldos regulares** de volúmenes de base de datos
6. **Monitorea los logs** para actividad sospechosa
7. **Mantén las imágenes actualizadas** (parches de seguridad)
8. **Usa Docker secrets** en producción
9. **Habilita el registro de auditoría** para la base de datos
10. **Implementa limitación de tasa** en HAProxy

---

## Optimización de Rendimiento

### Base de Datos

- Incrementa `shared_buffers` al 25% de RAM
- Usa connection pooling (PgBouncer)
- Habilita el caché de consultas
- Agrega índices de base de datos para consultas frecuentes
- Particiona tablas grandes

### Backend

- Usa modo de producción (`RAILS_ENV=production`)
- Habilita la precompilación de assets
- Usa CDN para assets estáticos
- Implementa caché (Redis)
- Optimiza las consultas de base de datos

### Balanceador de Carga

- Incrementa `maxconn` para mayor tráfico
- Habilita compresión
- Usa conexiones keepalive
- Implementa limitación de tasa
- Agrega caché de sesión SSL

---

## Respaldo y Recuperación

### Respaldo de Base de Datos

**Respaldo manual:**
```bash
# Respalda la base de datos maestra
docker exec db-1 pg_dump -U postgres spree_starter_development > backup.sql

# Restaura
docker exec -i db-1 psql -U postgres spree_starter_development < backup.sql
```

**Respaldo automatizado (cron):**
```bash
# Agrega a crontab
0 2 * * * docker exec db-1 pg_dump -U postgres spree_starter_development | gzip > /backups/db_$(date +\%Y\%m\%d).sql.gz
```

### Respaldo de Volumen

```bash
# Respalda volumen de base de datos
docker run --rm \
  -v proyecto-sd_postgres-data-1:/data \
  -v $(pwd)/backups:/backup \
  alpine tar czf /backup/db1-backup.tar.gz -C /data .

# Restaura
docker run --rm \
  -v proyecto-sd_postgres-data-1:/data \
  -v $(pwd)/backups:/backup \
  alpine tar xzf /backup/db1-backup.tar.gz -C /data
```

### Recuperación ante Desastres

**Restauración completa del sistema:**
```bash
# 1. Detén todos los servicios
docker-compose -f docker-compose.ha.yml down

# 2. Restaura volúmenes
# (Usa los comandos de respaldo de volumen de arriba)

# 3. Reinicia el sistema
docker-compose -f docker-compose.ha.yml up -d

# 4. Verifica
./check-health.sh
./verify-replication.sh
```

---

## Contribuciones

¡Las contribuciones son bienvenidas! Por favor sigue estas pautas:

1. Haz fork del repositorio
2. Crea una rama de característica (`git checkout -b feature/caracteristica-increible`)
3. Haz commit de tus cambios (`git commit -m 'Agrega característica increíble'`)
4. Haz push a la rama (`git push origin feature/caracteristica-increible`)
5. Abre un Pull Request

---

## Licencia

Este proyecto está licenciado bajo la Licencia MIT.

---

## Soporte

Para problemas, preguntas o sugerencias:

1. Consulta la sección de [Solución de Problemas](#solución-de-problemas)
2. Revisa los archivos de documentación relevantes
3. Verifica los dashboards de estadísticas de HAProxy
4. Revisa los logs de contenedores
5. Abre un issue en GitHub

---

## Agradecimientos

- **PostgreSQL** - La base de datos de código abierto más avanzada del mundo
- **HAProxy** - El balanceador de carga confiable y de alto rendimiento
- **Docker** - Plataforma de contenedores
- **Spree Commerce** - Framework de e-commerce de código abierto
- **nftables** - Framework de firewall de Linux

---

## Registro de Cambios

Consulta los archivos de documentación individuales para registros de cambios detallados:
- [CHANGELOG-healthchecks.md](CHANGELOG-healthchecks.md) - Implementación de healthchecks

---
