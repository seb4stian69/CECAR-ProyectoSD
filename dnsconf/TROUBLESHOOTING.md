# Troubleshooting DNS - proyectosd.com

## Problema: "Site can't be reached" en Windows

### Paso 1: Verificar que el DNS esté corriendo

En el PC Windows, abre PowerShell y ejecuta:

```powershell
docker ps
```

Deberías ver el contenedor `proyectosd-dns` en estado "Up". Si no está corriendo:

```powershell
cd ruta\a\dnsconf
docker-compose up -d
```

### Paso 2: Verificar que el DNS responda

En PowerShell del PC Windows:

```powershell
# Probar consulta DNS directa al servidor
nslookup www.proyectosd.com 192.168.1.10
```

**Resultado esperado:**
```
Server:  ns1.proyectosd.com
Address:  192.168.1.10

Name:    www.proyectosd.com
Address:  192.168.1.5
```

Si esto NO funciona, el problema está en el contenedor DNS.

### Paso 3: Configurar Windows para usar el DNS

Debes configurar el adaptador de red de Windows para usar 192.168.1.10 como DNS:

1. Abre **Panel de Control** → **Centro de redes y recursos compartidos**
2. Click en tu conexión de red activa
3. Click en **Propiedades**
4. Selecciona **Protocolo de Internet versión 4 (TCP/IPv4)**
5. Click en **Propiedades**
6. Selecciona **Usar las siguientes direcciones de servidor DNS:**
   - **Servidor DNS preferido:** `192.168.1.10`
   - **Servidor DNS alternativo:** `8.8.8.8`
7. Click en **Aceptar**

### Paso 4: Limpiar caché DNS de Windows

Después de configurar el DNS, limpia la caché:

```powershell
ipconfig /flushdns
```

### Paso 5: Probar la resolución

```powershell
# Ver qué DNS está usando Windows
ipconfig /all

# Probar resolución
nslookup www.proyectosd.com

# Probar en navegador
# http://www.proyectosd.com
```

### Paso 6: Verificar conectividad básica

```powershell
# Ping al servidor Linux
ping 192.168.1.5

# Acceder por IP directamente
# http://192.168.1.5
```

## Diagnóstico de problemas comunes

### El contenedor DNS no inicia

Revisa los logs:
```powershell
docker logs proyectosd-dns
```

### El DNS responde pero el navegador no resuelve

1. Verifica que Windows esté usando 192.168.1.10 como DNS:
   ```powershell
   ipconfig /all
   ```
   Busca "Servidores DNS" en tu adaptador activo.

2. Limpia caché del navegador o usa modo incógnito

### Funciona con nslookup pero no en navegador

Algunos navegadores (Chrome/Edge) usan DNS over HTTPS. Desactívalo:
- Chrome: `chrome://settings/security` → Desactiva "Usar DNS seguro"
- Edge: `edge://settings/privacy` → Desactiva "Usar DNS seguro"

### Puerto 53 ocupado en Windows

Si el puerto 53 está ocupado, detén el servicio DNS de Windows:
```powershell
# Como Administrador
Stop-Service -Name "Dnscache"
```

## Configuración actual

- **DNS Server:** 192.168.1.10 (Windows PC)
- **Web Server:** 192.168.1.5 (Linux server)
- **Dominio:** proyectosd.com
- **Subdominio:** www.proyectosd.com → 192.168.1.5
