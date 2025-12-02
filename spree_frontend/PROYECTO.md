# Spree Frontend - Sistema de Autenticación y Gestión de Productos

Sistema completo de autenticación y gestión de productos para Spree Commerce desarrollado en Angular 21.

## Estructura del Proyecto

```
src/app/
├── components/
│   ├── login/                  # Componente de inicio de sesión
│   ├── products-list/          # Lista de productos
│   └── create-product/         # Formulario de creación de productos
├── services/
│   ├── auth.service.ts         # Servicio de autenticación
│   └── products.service.ts     # Servicio de productos
├── guards/
│   └── auth.guard.ts           # Guardias de rutas (auth y login)
└── app.routes.ts               # Configuración de rutas
```

## Funcionalidades Implementadas

### 1. Autenticación
- ✅ Login con email y contraseña
- ✅ Gestión de tokens de acceso (Bearer token)
- ✅ Almacenamiento seguro en localStorage
- ✅ Guard de autenticación para rutas protegidas
- ✅ Redirección automática según estado de autenticación

### 2. Gestión de Productos
- ✅ Listado de productos con información detallada
- ✅ Creación de nuevos productos
- ✅ Validación de formularios
- ✅ Interfaz moderna y responsive

## Endpoints de la API

### Autenticación
```
POST http://localhost:3000/spree_oauth/token
{
  "grant_type": "password",
  "username": "spree@example.com",
  "password": "spree123",
  "client_id": "I2UFsQ8gX2ilUKSTIDojVRaCDwybGmt5_kgQsipC7dU",
  "scope": "admin"
}
```

### Listar Productos
```
GET http://localhost:3000/api/v2/platform/products
Headers: Authorization: Bearer {token}
```

### Crear Producto
```
POST http://localhost:3000/api/v2/platform/products
Headers: Authorization: Bearer {token}
{
  "product": {
    "name": "Producto",
    "price": "29.99",
    "cost_price": "15.00",
    "available_on": "2024-01-01T00:00:00Z",
    "slug": "producto",
    "meta_description": "Descripción",
    "shipping_category_id": 1
  }
}
```

## Rutas de la Aplicación

- `/login` - Página de inicio de sesión
- `/products` - Lista de productos (protegida)
- `/products/create` - Crear nuevo producto (protegida)

## Credenciales por Defecto

- Email: `spree@example.com`
- Password: `spree123`

## Instalación y Uso

1. Instalar dependencias:
```bash
npm install
```

2. Iniciar el servidor de desarrollo:
```bash
npm start
```

3. La aplicación estará disponible en `http://localhost:4200`

## Características Técnicas

- **Framework**: Angular 21
- **Standalone Components**: Todos los componentes son standalone
- **Signals**: Uso de signals de Angular para manejo de estado reactivo
- **Reactive Forms**: Validación de formularios con ReactiveFormsModule
- **HTTP Client**: Configurado con provideHttpClient
- **Guards**: Protección de rutas con functional guards
- **Estilos**: SCSS con diseño moderno y responsive

## Componentes

### LoginComponent
- Formulario de autenticación
- Validación de email y contraseña
- Manejo de errores
- Loading state

### ProductsListComponent
- Grid responsive de productos
- Información detallada de cada producto
- Estados visuales (draft, in stock, available)
- Botones de acción (crear, logout)

### CreateProductComponent
- Formulario completo para crear productos
- Generación automática de slug
- Validación de campos
- Feedback visual de éxito/error

## Servicios

### AuthService
- Login y logout
- Gestión de tokens
- Estado de autenticación con signals
- Almacenamiento en localStorage

### ProductsService
- Obtener lista de productos
- Crear nuevos productos
- Headers de autorización automáticos
