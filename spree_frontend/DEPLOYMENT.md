# 🚀 Guía de Despliegue - Spree Frontend

Esta guía te ayudará a desplegar la aplicación Spree Frontend usando Docker y Kubernetes (Minikube).

## 📋 Requisitos Previos

### Software Necesario

1. **Docker** (v20.10+)
   ```bash
   docker --version
   ```

2. **Minikube** (v1.28+)
   ```bash
   minikube version
   ```

3. **kubectl** (v1.28+)
   ```bash
   kubectl version --client
   ```

### Instalación de Requisitos

#### Docker
```bash
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install docker.io

# Verificar instalación
docker --version
```

#### Minikube
```bash
# Linux
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Verificar instalación
minikube version
```

#### kubectl
```bash
# Linux
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Verificar instalación
kubectl version --client
```

---

## 🐳 Opción 1: Despliegue con Docker

### Construcción de la Imagen

```bash
# Construir la imagen
./scripts/build-docker.sh

# O manualmente
docker build -t spree-frontend:latest .
```

### Ejecutar con Docker Compose

```bash
# Iniciar el contenedor
docker-compose up -d

# Ver logs
docker-compose logs -f

# Detener el contenedor
docker-compose down
```

### Ejecutar con Docker directamente

```bash
# Ejecutar el contenedor
docker run -d \
  --name spree-frontend \
  -p 8080:80 \
  spree-frontend:latest

# Ver logs
docker logs -f spree-frontend

# Detener y eliminar
docker stop spree-frontend
docker rm spree-frontend
```

### Acceder a la Aplicación

Abre tu navegador en: **http://localhost:8080**

---

## ☸️ Opción 2: Despliegue con Kubernetes (Minikube)

### Paso 1: Configurar Minikube

```bash
# Configurar cluster con 1 master + 3 workers
./scripts/setup-minikube.sh
```

Este script:
- ✅ Crea un cluster con 4 nodos (1 master + 3 workers)
- ✅ Configura 2 CPUs y 2GB RAM por nodo
- ✅ Etiqueta los nodos worker apropiadamente

### Paso 2: Construir y Cargar la Imagen

```bash
# Construir y cargar imagen a Minikube
./scripts/load-image-minikube.sh
```

### Paso 3: Habilitar Metrics Server (Opcional pero Recomendado)

```bash
# Habilitar métricas para HPA
./scripts/enable-metrics.sh
```

### Paso 4: Desplegar la Aplicación

```bash
# Desplegar todos los recursos de Kubernetes
./scripts/deploy-k8s.sh
```

Este script despliega:
- ✅ **Deployment** con 3 réplicas
- ✅ **Service** tipo NodePort (puerto 30080)
- ✅ **HPA** (Horizontal Pod Autoscaler)

### Paso 5: Verificar el Despliegue

```bash
# Ver el estado completo
./scripts/status.sh

# O verificar manualmente
kubectl get all
kubectl get pods -o wide
kubectl get nodes
```

### Paso 6: Acceder a la Aplicación

```bash
# Opción 1: Obtener la URL
minikube service spree-frontend

# Opción 2: Usar NodePort manualmente
# URL: http://<MINIKUBE_IP>:30080
minikube ip
# Luego abre: http://<IP>:30080 en tu navegador
```

---

## 📊 Arquitectura del Cluster Kubernetes

```
┌─────────────────────────────────────────────────────────┐
│                    Minikube Cluster                     │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ┌─────────────┐                                        │
│  │   Master    │                                        │
│  │   (m01)     │  Control Plane                         │
│  └─────────────┘                                        │
│                                                         │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐    │
│  │  Worker 1   │  │  Worker 2   │  │  Worker 3   │    │
│  │   (m02)     │  │   (m03)     │  │   (m04)     │    │
│  │             │  │             │  │             │    │
│  │ ┌─────────┐ │  │ ┌─────────┐ │  │ ┌─────────┐ │    │
│  │ │  Pod 1  │ │  │ │  Pod 2  │ │  │ │  Pod 3  │ │    │
│  │ └─────────┘ │  │ └─────────┘ │  │ └─────────┘ │    │
│  └─────────────┘  └─────────────┘  └─────────────┘    │
│                                                         │
│               ┌──────────────────┐                      │
│               │  NodePort        │                      │
│               │  Service         │                      │
│               │  Port: 30080     │                      │
│               └──────────────────┘                      │
└─────────────────────────────────────────────────────────┘
```

---

## 🔧 Recursos de Kubernetes

### Deployment ([k8s/deployment.yaml](k8s/deployment.yaml))

- **Réplicas**: 3 pods iniciales
- **Estrategia**: RollingUpdate (máximo 1 surge, 0 unavailable)
- **Anti-afinidad**: Pods distribuidos en diferentes nodos
- **Recursos**:
  - Request: 100m CPU, 128Mi RAM
  - Limit: 200m CPU, 256Mi RAM
- **Health Checks**:
  - Liveness Probe: `/health` cada 10s
  - Readiness Probe: `/health` cada 5s

### Service ([k8s/service.yaml](k8s/service.yaml))

- **Tipo**: NodePort
- **Puerto**: 80 (interno) → 30080 (NodePort)
- **Session Affinity**: ClientIP (3 horas)

### HPA ([k8s/hpa.yaml](k8s/hpa.yaml))

- **Réplicas**: Min 3, Max 10
- **Métricas**:
  - CPU: 70% de utilización
  - Memoria: 80% de utilización
- **Scale Down**: Estabilización de 5 minutos
- **Scale Up**: Inmediato (hasta 100% o 2 pods por ciclo)

---

## 🛠️ Scripts Disponibles

### `scripts/setup-minikube.sh`
Configura el cluster de Minikube con 1 master + 3 workers.

### `scripts/build-docker.sh`
Construye la imagen Docker de la aplicación.

### `scripts/load-image-minikube.sh`
Construye y carga la imagen en Minikube.

### `scripts/enable-metrics.sh`
Habilita el metrics-server para HPA.

### `scripts/deploy-k8s.sh`
Despliega la aplicación en Kubernetes.

### `scripts/status.sh`
Muestra el estado completo del despliegue.

### `scripts/cleanup-k8s.sh`
Elimina todos los recursos de Kubernetes.

---

## 📝 Comandos Útiles

### Docker

```bash
# Ver imágenes
docker images | grep spree-frontend

# Ver contenedores en ejecución
docker ps

# Ver logs
docker logs -f spree-frontend

# Entrar al contenedor
docker exec -it spree-frontend sh

# Limpiar
docker-compose down
docker rmi spree-frontend:latest
```

### Kubernetes

```bash
# Ver todos los recursos
kubectl get all

# Ver pods detallados
kubectl get pods -o wide

# Ver logs de un pod
kubectl logs <pod-name>

# Describir un pod
kubectl describe pod <pod-name>

# Escalar manualmente
kubectl scale deployment spree-frontend --replicas=5

# Ver HPA
kubectl get hpa
kubectl describe hpa spree-frontend-hpa

# Ver métricas
kubectl top nodes
kubectl top pods

# Acceder a un pod
kubectl exec -it <pod-name> -- sh

# Ver eventos
kubectl get events --sort-by='.lastTimestamp'
```

### Minikube

```bash
# Ver estado
minikube status

# Ver IP
minikube ip

# Acceder al dashboard
minikube dashboard

# Ver servicios
minikube service list

# Abrir servicio en navegador
minikube service spree-frontend

# SSH a un nodo
minikube ssh -n minikube-m02

# Detener cluster
minikube stop

# Eliminar cluster
minikube delete
```

---

## 🔍 Troubleshooting

### Pods en estado Pending

```bash
# Verificar eventos
kubectl describe pod <pod-name>

# Verificar recursos de nodos
kubectl top nodes
kubectl describe nodes
```

### Imagen no encontrada

```bash
# Recargar imagen
./scripts/load-image-minikube.sh

# Verificar imagen en Minikube
minikube image ls | grep spree-frontend
```

### HPA no funciona

```bash
# Habilitar metrics-server
./scripts/enable-metrics.sh

# Verificar metrics-server
kubectl get deployment metrics-server -n kube-system
kubectl top nodes
```

### No puedo acceder a la aplicación

```bash
# Verificar que los pods estén running
kubectl get pods

# Verificar el servicio
kubectl get svc spree-frontend

# Obtener URL correcta
minikube service spree-frontend --url
```

---

## 🔄 Actualización de la Aplicación

```bash
# 1. Hacer cambios en el código

# 2. Reconstruir la imagen
./scripts/build-docker.sh

# 3. Recargar en Minikube
minikube image load spree-frontend:latest

# 4. Forzar actualización de pods
kubectl rollout restart deployment/spree-frontend

# 5. Verificar el rollout
kubectl rollout status deployment/spree-frontend
```

---

## 🧹 Limpieza

### Limpiar Kubernetes

```bash
# Eliminar recursos
./scripts/cleanup-k8s.sh

# O manualmente
kubectl delete -f k8s/
```

### Detener Minikube

```bash
# Detener cluster
minikube stop

# Eliminar cluster completamente
minikube delete
```

### Limpiar Docker

```bash
# Detener contenedores
docker-compose down

# Eliminar imagen
docker rmi spree-frontend:latest

# Limpiar sistema
docker system prune -a
```

---

## 📚 Recursos Adicionales

- [Documentación de Docker](https://docs.docker.com/)
- [Documentación de Kubernetes](https://kubernetes.io/docs/)
- [Documentación de Minikube](https://minikube.sigs.k8s.io/docs/)
- [Nginx Configuration](https://nginx.org/en/docs/)

---

## ✅ Checklist de Despliegue

### Docker
- [ ] Docker instalado y funcionando
- [ ] Imagen construida exitosamente
- [ ] Contenedor ejecutándose
- [ ] Aplicación accesible en http://localhost:8080

### Kubernetes/Minikube
- [ ] Minikube instalado
- [ ] kubectl instalado
- [ ] Cluster creado con 4 nodos (1 master + 3 workers)
- [ ] Metrics-server habilitado
- [ ] Imagen cargada en Minikube
- [ ] Deployment ejecutándose (3 pods)
- [ ] Service creado (NodePort 30080)
- [ ] HPA configurado
- [ ] Aplicación accesible vía NodePort

---

## 🎯 Arquitectura de la Aplicación

```
┌──────────────────────────────────────────────────────┐
│                   Angular App                        │
│              (Built with ng build)                   │
└────────────────────┬─────────────────────────────────┘
                     │
                     ▼
┌──────────────────────────────────────────────────────┐
│                  Nginx Server                        │
│  - Serve static files                                │
│  - Handle Angular routing                            │
│  - Gzip compression                                  │
│  - Health check endpoint (/health)                   │
└────────────────────┬─────────────────────────────────┘
                     │
                     ▼
┌──────────────────────────────────────────────────────┐
│               Docker Container                       │
│  - Multi-stage build                                 │
│  - Optimized size                                    │
│  - Health checks                                     │
└────────────────────┬─────────────────────────────────┘
                     │
                     ▼
┌──────────────────────────────────────────────────────┐
│            Kubernetes Cluster                        │
│  - 3 replicas (distributed across workers)           │
│  - Auto-scaling (HPA)                                │
│  - NodePort service                                  │
│  - Rolling updates                                   │
└──────────────────────────────────────────────────────┘
```

---

## 🚀 Quick Start

```bash
# Configuración completa en un solo flujo
./scripts/setup-minikube.sh
./scripts/enable-metrics.sh
./scripts/load-image-minikube.sh
./scripts/deploy-k8s.sh

# Acceder a la aplicación
minikube service spree-frontend
```

---

¡Listo! Tu aplicación Spree Frontend ahora está desplegada en Kubernetes con Minikube. 🎉
