# Instrucciones para configurar DNS en Windows

## Problema actual

El sitio `www.proyectosd.com` carga en el navegador, pero cuando Angular intenta hacer peticiones AJAX a `/api`, estas fallan porque **Windows no está usando el DNS correcto** (192.168.1.10).

## Solución paso a paso

### Paso 1: Reiniciar el contenedor DNS (si ya estaba corriendo)

En PowerShell en la carpeta donde está `docker-compose.yml`:

```powershell
cd ruta\a\dnsconf
docker-compose down
docker-compose up -d
```

Verificar que esté corriendo:

```powershell
docker ps
# Debe mostrar el contenedor "proyectosd-dns"
```

### Paso 2: Ejecutar diagnóstico

Copia el archivo `test-windows.ps1` y ejecútalo:

```powershell
.\test-windows.ps1
```

Esto te mostrará exactamente dónde está el problema.

### Paso 3: Configurar Windows para usar el DNS local

**IMPORTANTE**: Windows DEBE usar 192.168.1.10 como DNS primario.

#### Opción A: Por interfaz gráfica

1. Presiona `Windows + R`, escribe `ncpa.cpl` y presiona Enter
2. Click derecho en tu adaptador de red (Ethernet o Wi-Fi) → **Propiedades**
3. Selecciona **Protocolo de Internet versión 4 (TCP/IPv4)** → **Propiedades**
4. Marca **Usar las siguientes direcciones de servidor DNS:**
   - **Servidor DNS preferido:** `192.168.1.10`
   - **Servidor DNS alternativo:** `8.8.8.8`
5. Click **Aceptar** en todas las ventanas

#### Opción B: Por PowerShell (como Administrador)

```powershell
# Ver nombre de tu adaptador
Get-NetAdapter | Where-Object {$_.Status -eq "Up"}

# Configurar DNS (reemplaza "Ethernet" con el nombre de tu adaptador)
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses ("192.168.1.10","8.8.8.8")

# Si es Wi-Fi:
Set-DnsClientServerAddress -InterfaceAlias "Wi-Fi" -ServerAddresses ("192.168.1.10","8.8.8.8")
```

### Paso 4: Limpiar cachés

```powershell
# Limpiar caché DNS de Windows
ipconfig /flushdns

# Limpiar caché del navegador
# Chrome/Edge: Ctrl+Shift+Delete → Borrar caché
# O usar modo incógnito: Ctrl+Shift+N
```

### Paso 5: Verificar configuración

```powershell
# Ver configuración DNS actual
ipconfig /all | Select-String "DNS"
# Debe mostrar 192.168.1.10 como primer DNS

# Probar resolución
nslookup www.proyectosd.com
# Debe devolver 192.168.1.5

# Probar conectividad
ping www.proyectosd.com
# Debe responder desde 192.168.1.5
```

### Paso 6: Probar en navegador

1. Abre el navegador en **modo incógnito** (Ctrl+Shift+N)
2. Accede a: `http://www.proyectosd.com`
3. Abre la consola del navegador (F12) → pestaña "Network"
4. Intenta hacer login o cargar productos
5. Verifica que las peticiones a `/api/...` devuelvan status 200 o 400 (no errores de red)

## Problemas comunes

### El DNS no resuelve

**Síntoma**: `nslookup www.proyectosd.com` no devuelve 192.168.1.5

**Soluciones**:
1. Verifica que el contenedor DNS esté corriendo: `docker ps`
2. Verifica los logs: `docker logs proyectosd-dns`
3. Reinicia el contenedor: `docker-compose restart`

### Windows no usa el DNS configurado

**Síntoma**: `ipconfig /all` no muestra 192.168.1.10 como DNS

**Soluciones**:
1. Verifica que configuraste el adaptador correcto (el que tiene estado "Up")
2. Desactiva y reactiva el adaptador de red
3. Reinicia Windows

### El navegador no resuelve pero PowerShell sí

**Síntoma**: `nslookup` funciona pero el navegador da error

**Soluciones**:
1. Desactiva DNS over HTTPS en el navegador:
   - Chrome: `chrome://settings/security` → Desactiva "Usar DNS seguro"
   - Edge: `edge://settings/privacy` → Desactiva "Usar DNS seguro"
   - Firefox: `about:config` → `network.trr.mode` = 5
2. Limpia caché del navegador (Ctrl+Shift+Delete)
3. Usa modo incógnito

### Las peticiones /api fallan con CORS error

**Síntoma**: En la consola del navegador (F12) ves errores de CORS

**Causa**: El backend Rails no está aceptando peticiones desde `www.proyectosd.com`

**Solución**: Esto no debería pasar porque el CORS está configurado para aceptar `*`. Si ocurre, avísame.

### El puerto 53 está ocupado en Windows

**Síntoma**: El contenedor DNS no inicia, error "port 53 already in use"

**Solución**:
```powershell
# Como Administrador
Stop-Service -Name "Dnscache"
# Luego reinicia el contenedor DNS
```

## Verificación final

Si todo está correcto, deberías poder:

1. ✅ Acceder a `http://www.proyectosd.com` y ver el frontend
2. ✅ Hacer login en el sistema
3. ✅ Ver la lista de productos
4. ✅ Crear nuevos productos

Todo sin especificar puerto ni IP, solo usando el nombre de dominio.

## ¿Por qué no funciona sin configurar el DNS?

Cuando accedes a `www.proyectosd.com`, tu navegador necesita saber a qué IP apunta ese dominio. Si Windows usa el DNS de tu ISP (ej: 8.8.8.8), ese DNS no conoce `proyectosd.com` porque es un dominio privado/local.

Por eso es **OBLIGATORIO** configurar Windows para usar 192.168.1.10 como DNS primario, que es donde corre tu servidor DNS personalizado que SÍ conoce el dominio.
