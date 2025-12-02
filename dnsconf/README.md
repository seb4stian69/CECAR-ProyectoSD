# Configuración DNS para proyecto-sd

## Archivos en esta carpeta

- **docker-compose.yml** - Configuración del contenedor DNS (BIND9)
- **named.conf** - Configuración principal de BIND
- **named.conf.options** - Opciones del servidor DNS
- **named.conf.local** - Definición de zonas locales
- **db.proyectosd.com** - Zona DNS para el dominio proyectosd.com
- **db.192.168.1** - Zona DNS inversa para la red 192.168.1.x
- **INSTRUCCIONES-WINDOWS.md** - Guía completa para configurar Windows
- **test-windows.ps1** - Script de diagnóstico para ejecutar en Windows
- **TROUBLESHOOTING.md** - Guía de solución de problemas

## Cómo usar

### En el PC Windows (192.168.1.10)

1. **Copia toda esta carpeta `dnsconf` al PC Windows**

2. **Inicia el contenedor DNS:**
   ```powershell
   cd ruta\a\dnsconf
   docker-compose up -d
   ```

3. **Ejecuta el diagnóstico:**
   ```powershell
   .\test-windows.ps1
   ```

4. **Configura Windows para usar el DNS local:**
   - DNS Preferido: `192.168.1.10`
   - DNS Alternativo: `8.8.8.8`

   Ver instrucciones detalladas en **INSTRUCCIONES-WINDOWS.md**

5. **Limpia caché:**
   ```powershell
   ipconfig /flushdns
   ```

6. **Prueba en el navegador:**
   ```
   http://www.proyectosd.com
   ```

## Configuración actual

| Servicio | Hostname | IP |
|----------|----------|-----|
| DNS Server | ns1.proyectosd.com | 192.168.1.10 (Windows) |
| Web Server | www.proyectosd.com | 192.168.1.5 (Linux) |
| Web Server | proyectosd.com | 192.168.1.5 (Linux) |
| Web Server | ecommerce.proyectosd.com | 192.168.1.5 (Linux) |
| Web Server | tienda.proyectosd.com | 192.168.1.5 (Linux) |

## Puertos

- **53/TCP** - DNS
- **53/UDP** - DNS
- **80/TCP** - HTTP (Frontend web)
- **8080/TCP** - HTTP alternativo (legacy)

## Notas importantes

1. **El DNS DEBE correr en el PC Windows** (192.168.1.10), no en el servidor Linux
2. **Windows DEBE estar configurado para usar 192.168.1.10 como DNS primario**
3. Todos los dominios apuntan a la misma IP: 192.168.1.5
4. HAProxy en el servidor Linux maneja el enrutamiento interno a los contenedores
5. El backend y la base de datos NO necesitan DNS, se comunican internamente por Docker

## Verificación rápida

```powershell
# Ver si el DNS está corriendo
docker ps

# Probar resolución DNS
nslookup www.proyectosd.com 192.168.1.10

# Ver configuración DNS de Windows
ipconfig /all | Select-String "DNS"

# Probar acceso web
curl http://www.proyectosd.com
```

## Soporte

Si tienes problemas, revisa:
1. **INSTRUCCIONES-WINDOWS.md** - Configuración paso a paso
2. **TROUBLESHOOTING.md** - Solución de problemas comunes
3. Ejecuta **test-windows.ps1** para diagnóstico automático
