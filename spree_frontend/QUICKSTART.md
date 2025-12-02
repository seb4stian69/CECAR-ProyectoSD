# 🚀 Quick Start Guide

## Para Desarrollo Local (Más Rápido)

```bash
npm install
npm start
```

Abre: http://localhost:4200

**Credenciales**:
- Email: `spree@example.com`
- Password: `spree123`

---

## Para Docker (Producción Local)

```bash
docker-compose up -d
```

Abre: http://localhost:8080

---

## Para Kubernetes/Minikube (Producción Cluster)

```bash
# 1. Setup cluster (1 master + 3 workers)
./scripts/setup-minikube.sh

# 2. Habilitar métricas (opcional)
./scripts/enable-metrics.sh

# 3. Build y load imagen
./scripts/load-image-minikube.sh

# 4. Deploy
./scripts/deploy-k8s.sh

# 5. Acceder
minikube service spree-frontend
```

**URL**: http://<MINIKUBE_IP>:30080

---

## Verificar Estado

```bash
# Ver todo el estado del cluster
./scripts/status.sh
```

---

## Limpiar

```bash
# Docker
docker-compose down

# Kubernetes
./scripts/cleanup-k8s.sh

# Minikube completo
minikube delete
```

---

Ver [README.md](README.md) para más detalles o [DEPLOYMENT.md](DEPLOYMENT.md) para guía completa.
