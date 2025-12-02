# Instrucciones Rápidas - DNS para Proyecto SD

## Objetivo

Acceder al frontend usando **`http://www.proyectosd.com`** desde Windows, sin especificar puerto.

---

## Pasos en el Servidor Linux (192.168.1.5)

### 1. Iniciar el servidor DNS

```bash
cd /home/jose/Descargas/proyecto-sd/dnsconf
./start-dns.sh
```

### 2. Abrir el puerto 80 en el firewall

```bash
sudo /home/jose/Descargas/proyecto-sd/open-port-80.sh
```

Esto hace que el puerto 80 redirija automáticamente al puerto 8080 (frontend).

### 3. Recargar el firewall

```bash
sudo nft -f /home/jose/Descargas/proyecto-sd/nftables.conf
```

---

## Pasos en el Cliente Windows (192.168.1.10 o 192.168.1.7)

### Opción A: Editar archivo hosts (MÁS SIMPLE)

1. Abrir el Bloc de notas **como Administrador**
2. Abrir el archivo: `C:\Windows\System32\drivers\etc\hosts`
3. Agregar al final:
   ```
   192.168.1.5    www.proyectosd.com proyectosd.com
   ```
4. Guardar el archivo

5. Abrir CMD y ejecutar:
   ```cmd
   ipconfig /flushdns
   ```

### Opción B: Configurar DNS del sistema

1. Panel de Control → Centro de redes y recursos compartidos
2. Clic en tu conexión de red
3. Propiedades → Protocolo de Internet versión 4 (TCP/IPv4) → Propiedades
4. Seleccionar "Usar las siguientes direcciones de servidor DNS"
5. DNS preferido: `192.168.1.5`
6. DNS alternativo: `8.8.8.8`
7. Aceptar

8. Abrir CMD y ejecutar:
   ```cmd
   ipconfig /flushdns
   ```

---

## Verificación

En Windows, abrir CMD y ejecutar:

```cmd
# Verificar que resuelve correctamente
nslookup www.proyectosd.com 192.168.1.5

# Debe mostrar:
# Server:  192.168.1.5
# Address: 192.168.1.5
#
# Name:    www.proyectosd.com
# Address: 192.168.1.5

# Probar conectividad
ping www.proyectosd.com
```

---

## Acceso Final

Abrir el navegador y acceder a:

```
http://www.proyectosd.com
```

**¡Sin necesidad de especificar puerto!**

---

## Resumen del Flujo

```
Windows (192.168.1.10)
    ↓
DNS local/hosts: www.proyectosd.com → 192.168.1.5
    ↓
http://www.proyectosd.com (puerto 80 por defecto)
    ↓
Firewall nftables: puerto 80 → redirige a puerto 8080
    ↓
Frontend HAProxy (192.168.1.5:8080)
    ↓
Nginx Frontend (172.20.0.51-53)
```

---

## Solución de Problemas

### No resuelve el dominio

```cmd
# En Windows
nslookup www.proyectosd.com 192.168.1.5

# Si falla, verifica el archivo hosts:
notepad C:\Windows\System32\drivers\etc\hosts
```

### Resuelve pero no carga la página

```bash
# En Linux, verificar que el puerto 80 esté abierto
sudo nft list ruleset | grep "tcp dport 80"

# Debe mostrar la regla DNAT
```

### Error de conexión

```bash
# Verificar que el firewall tiene la regla de redirección
sudo nft list table ip nat

# Debe mostrar:
# tcp dport 80 dnat to :8080
```

---

## Comandos Útiles

**En el servidor Linux:**

```bash
# Ver logs del DNS
docker logs -f proyectosd-dns

# Verificar que el DNS está corriendo
docker ps | grep dns

# Reiniciar DNS
docker restart proyectosd-dns

# Verificar reglas del firewall
sudo nft list ruleset
```

**En Windows:**

```bash
# Limpiar caché DNS
ipconfig /flushdns

# Ver configuración DNS actual
ipconfig /all

# Probar resolución
nslookup www.proyectosd.com 192.168.1.5

# Probar conectividad
ping www.proyectosd.com
```
