# Servidor DNS para Proyecto SD

Este servidor DNS permite acceder al sistema usando nombres de dominio amigables en lugar de IPs y puertos.

## Arquitectura

```
Cliente Windows (192.168.1.10)
        ↓
    DNS Query: www.proyectosd.com
        ↓
Servidor DNS (192.168.1.5:53)
        ↓
    Respuesta: 192.168.1.5
        ↓
Cliente conecta a http://www.proyectosd.com:8080
```

## Dominios Disponibles

| Dominio | Resuelve a | Descripción |
|---------|-----------|-------------|
| `www.proyectosd.com` | 192.168.1.5 | Frontend (puerto 80) |
| `proyectosd.com` | 192.168.1.5 | Frontend (puerto 80) |

### Aliases (CNAME)

- `ecommerce.proyectosd.com` → `www.proyectosd.com`
- `tienda.proyectosd.com` → `www.proyectosd.com`

**Acceso:** `http://www.proyectosd.com` (sin especificar puerto)

**Nota:**
- El DNS resuelve `www.proyectosd.com` a `192.168.1.5`
- El firewall redirige el puerto 80 al puerto 8080 (frontend)
- El backend, base de datos y HAProxy Stats se comunican internamente en Docker

## Instalación y Configuración

### 1. En el Servidor Linux (192.168.1.5)

```bash
# Navega al directorio DNS
cd /home/jose/Descargas/proyecto-sd/dnsconf

# Inicia el servidor DNS
docker-compose up -d

# Verifica que esté corriendo
docker ps | grep dns

# Ver logs
docker logs proyectosd-dns
```

### 2. En el Cliente Windows (192.168.1.10)

**Opción A: Configurar DNS del Sistema (Recomendado)**

1. Abre "Panel de Control" → "Centro de redes y recursos compartidos"
2. Haz clic en tu conexión de red activa
3. Clic en "Propiedades"
4. Selecciona "Protocolo de Internet versión 4 (TCP/IPv4)"
5. Clic en "Propiedades"
6. Selecciona "Usar las siguientes direcciones de servidor DNS:"
   - **Servidor DNS preferido:** `192.168.1.5`
   - **Servidor DNS alternativo:** `8.8.8.8`
7. Clic en "Aceptar"

**Opción B: Editar archivo hosts (Alternativa simple)**

Si no quieres cambiar la configuración DNS del sistema:

1. Abre el Bloc de notas como Administrador
2. Abre el archivo: `C:\Windows\System32\drivers\etc\hosts`
3. Agrega esta línea al final:
   ```
   192.168.1.5    www.proyectosd.com proyectosd.com
   ```
4. Guarda el archivo

### 3. Verificación

**En Windows (Cliente):**

```cmd
# Limpia la caché DNS
ipconfig /flushdns

# Verifica la resolución DNS
nslookup www.proyectosd.com 192.168.1.5

# Debe mostrar:
# Server:  192.168.1.5
# Address: 192.168.1.5
#
# Name:    www.proyectosd.com
# Address: 192.168.1.5

# Prueba con ping
ping www.proyectosd.com

# Prueba en el navegador
# http://www.proyectosd.com:8080
```

**En Linux (Servidor):**

```bash
# Verifica que el DNS esté escuchando
netstat -nlup | grep :53

# Prueba resolución local
dig @localhost www.proyectosd.com

# Prueba desde la red
dig @192.168.1.5 www.proyectosd.com
```

## Configuración del Puerto 80

**IMPORTANTE:** Para que `http://www.proyectosd.com` funcione sin especificar puerto, necesitas abrir el puerto 80 en el firewall.

```bash
# En el servidor Linux
sudo /home/jose/Descargas/proyecto-sd/open-port-80.sh
```

Esto configura el firewall para:
- Aceptar conexiones en el puerto 80
- Redirigir automáticamente del puerto 80 al puerto 8080 (frontend)

**Después de abrir el puerto 80, podrás acceder con:**
- ✅ `http://www.proyectosd.com` (SIN puerto)
- ✅ `http://proyectosd.com` (SIN puerto)
- ✅ `http://ecommerce.proyectosd.com` (SIN puerto)

**Nota:** El backend y otros servicios NO necesitan DNS porque se comunican internamente dentro de Docker usando nombres de contenedores.

## Gestión del Servidor DNS

```bash
# Iniciar
docker-compose -f /home/jose/Descargas/proyecto-sd/dnsconf/docker-compose.yml up -d

# Detener
docker-compose -f /home/jose/Descargas/proyecto-sd/dnsconf/docker-compose.yml down

# Ver logs
docker logs -f proyectosd-dns

# Reiniciar (después de cambios en configuración)
docker restart proyectosd-dns

# Verificar estado
docker ps | grep dns
```

## Resolución de Problemas

### El DNS no responde

```bash
# Verifica que el contenedor esté corriendo
docker ps | grep dns

# Verifica que el puerto 53 esté abierto
sudo netstat -nlup | grep :53

# Ver logs de errores
docker logs proyectosd-dns
```

### No resuelve el dominio

```bash
# Prueba desde el servidor
dig @localhost www.proyectosd.com

# Si falla, verifica la configuración
docker exec proyectosd-dns named-checkconf
docker exec proyectosd-dns named-checkzone proyectosd.com /etc/bind/zones/db.proyectosd.com
```

### Firewall bloqueando puerto 53

```bash
# Agrega regla al firewall para permitir DNS
sudo nft add rule inet filter input udp dport 53 accept
sudo nft add rule inet filter input tcp dport 53 accept

# O edita nftables.conf y agrega:
# udp dport 53 accept
# tcp dport 53 accept
```

## Configuración Avanzada

### Agregar más dominios

Edita `db.proyectosd.com` y agrega:

```
miapp    IN    A    192.168.1.5
```

Luego reinicia:
```bash
docker restart proyectosd-dns
```

### Cambiar la IP del servidor

Si el servidor cambia de IP (por ejemplo, de 192.168.1.5 a 192.168.1.20):

1. Edita `db.proyectosd.com`
2. Cambia todas las referencias a la nueva IP
3. Incrementa el número Serial
4. Reinicia el DNS: `docker restart proyectosd-dns`

## Seguridad

**Configuración actual:**
- ✅ Permite consultas desde cualquier cliente (`allow-query { any; }`)
- ✅ Recursión habilitada para actuar como resolver
- ✅ Forwarders configurados (Google DNS, Cloudflare)

**Para mayor seguridad:**

Edita `named.conf.options` y restringe el acceso:

```
acl "allowed_clients" {
    192.168.1.0/24;  // Solo red local
};

options {
    allow-query { allowed_clients; };
    allow-recursion { allowed_clients; };
}
```

## Integración con Firewall

El puerto DNS (53) debe estar permitido en `nftables.conf`:

```nftables
# En la sección de puertos permitidos
tcp dport { 53, 8080, 3000, 5432, 8404, 8405, 8406 } ip saddr @allowed_ips accept
udp dport 53 ip saddr @allowed_ips accept
```

## Monitoreo

```bash
# Ver estadísticas de consultas
docker exec proyectosd-dns rndc status

# Ver logs en tiempo real
docker logs -f proyectosd-dns

# Verificar configuración
docker exec proyectosd-dns named-checkconf
```

## Pruebas Completas

```bash
# Test 1: Resolución directa
dig @192.168.1.5 www.proyectosd.com

# Test 2: Resolución inversa
dig @192.168.1.5 -x 192.168.1.5

# Test 3: Alias (CNAME)
dig @192.168.1.5 ecommerce.proyectosd.com

# Test 4: Desde Windows
nslookup www.proyectosd.com 192.168.1.5
```
