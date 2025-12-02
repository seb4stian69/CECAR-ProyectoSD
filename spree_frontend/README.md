# Spree Frontend

Sistema de autenticación y gestión de productos para Spree Commerce desarrollado en Angular 21.

## 🚀 Características

- ✅ Sistema de autenticación con OAuth2
- ✅ Listado de productos con información detallada
- ✅ Creación de nuevos productos
- ✅ Interfaz moderna y responsive
- ✅ Standalone Components de Angular
- ✅ Signals para manejo de estado reactivo
- ✅ Protección de rutas con Guards
- ✅ Validación de formularios
- ✅ Listo para Docker y Kubernetes

## 📋 Requisitos

- Node.js 20+
- npm 11+
- Angular CLI 21+

## 🔧 Desarrollo Local

### Instalación

```bash
# Instalar dependencias
npm install

# Iniciar servidor de desarrollo
npm start
```

La aplicación estará disponible en `http://localhost:4200`

### Credenciales por Defecto

- **Email**: `spree@example.com`
- **Password**: `spree123`

### Scripts Disponibles

```bash
npm start          # Servidor de desarrollo
npm run build      # Build de producción
npm run watch      # Build en modo watch
npm test           # Ejecutar tests
```

## 🐳 Despliegue con Docker

```bash
# Opción 1: Docker Compose
docker-compose up -d

# Opción 2: Docker manual
docker build -t spree-frontend:latest .
docker run -p 8080:80 spree-frontend:latest
```

Accede en: `http://localhost:8080`

## ☸️ Despliegue con Kubernetes (Minikube)

### Quick Start

```bash
# 1. Configurar cluster (1 master + 3 workers)
./scripts/setup-minikube.sh

# 2. Habilitar métricas
./scripts/enable-metrics.sh

# 3. Cargar imagen
./scripts/load-image-minikube.sh

# 4. Desplegar
./scripts/deploy-k8s.sh

# 5. Acceder
minikube service spree-frontend
```

Ver la [Guía de Despliegue Completa](DEPLOYMENT.md) para más detalles.

## 📁 Estructura del Proyecto

```
src/app/
├── components/
│   ├── login/              # Componente de login
│   ├── products-list/      # Lista de productos
│   └── create-product/     # Crear productos
├── services/
│   ├── auth.service.ts     # Autenticación
│   └── products.service.ts # Gestión de productos
├── guards/
│   └── auth.guard.ts       # Protección de rutas
└── app.routes.ts           # Configuración de rutas
```

## 🌐 Rutas

- `/login` - Página de inicio de sesión
- `/products` - Lista de productos (protegida)
- `/products/create` - Crear producto (protegida)

## 🔌 API Endpoints

La aplicación se conecta a estos endpoints de Spree Commerce:

- **POST** `/spree_oauth/token` - Autenticación
- **GET** `/api/v2/platform/products` - Listar productos
- **POST** `/api/v2/platform/products` - Crear producto

Por defecto, la API está en `http://localhost:3000`

## 🏗️ Arquitectura Kubernetes

```
Minikube Cluster
├── Master Node (m01)
└── Worker Nodes (m02, m03, m04)
    ├── Deployment (3 réplicas)
    ├── Service (NodePort 30080)
    └── HPA (Auto-scaling 3-10 pods)
```

## 📚 Documentación

- [Documentación del Proyecto](PROYECTO.md) - Detalles técnicos de la aplicación
- [Guía de Despliegue](DEPLOYMENT.md) - Instrucciones completas de Docker y Kubernetes

## 🛠️ Tecnologías

- **Frontend**: Angular 21
- **Estilos**: SCSS
- **Server**: Nginx
- **Containerización**: Docker
- **Orquestación**: Kubernetes
- **CI/CD Ready**: Docker multi-stage builds

## 📊 Recursos Kubernetes

- **CPU Request**: 100m por pod
- **CPU Limit**: 200m por pod
- **Memory Request**: 128Mi por pod
- **Memory Limit**: 256Mi por pod
- **Auto-scaling**: Basado en CPU (70%) y Memoria (80%)

## 🔍 Comandos Útiles

### Ver estado del cluster

```bash
./scripts/status.sh
```

### Ver logs de la aplicación

```bash
# Docker
docker-compose logs -f

# Kubernetes
kubectl logs -f <pod-name>
```

### Escalar manualmente

```bash
kubectl scale deployment spree-frontend --replicas=5
```

## 🧹 Limpieza

```bash
# Docker
docker-compose down

# Kubernetes
./scripts/cleanup-k8s.sh

# Minikube
minikube delete
```

## 📝 Licencia

Este proyecto es parte del sistema Spree Commerce.

## 🤝 Contribuir

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📧 Contacto

Para preguntas o soporte, contacta al equipo de desarrollo.

---

Desarrollado con ❤️ usando Angular 21
