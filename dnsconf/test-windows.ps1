# Script de diagnóstico para PC Windows
# Ejecutar en PowerShell

Write-Host "=== DIAGNÓSTICO DNS Y CONECTIVIDAD ===" -ForegroundColor Cyan
Write-Host ""

# 1. Verificar configuración DNS de Windows
Write-Host "1. Configuración DNS actual:" -ForegroundColor Yellow
ipconfig /all | Select-String "DNS"
Write-Host ""

# 2. Verificar contenedor DNS
Write-Host "2. Estado del contenedor DNS:" -ForegroundColor Yellow
docker ps | Select-String "dns"
Write-Host ""

# 3. Probar resolución DNS directa
Write-Host "3. Resolución DNS de www.proyectosd.com usando 192.168.1.10:" -ForegroundColor Yellow
nslookup www.proyectosd.com 192.168.1.10
Write-Host ""

# 4. Probar resolución DNS del sistema
Write-Host "4. Resolución DNS del sistema:" -ForegroundColor Yellow
nslookup www.proyectosd.com
Write-Host ""

# 5. Ping al servidor Linux
Write-Host "5. Ping al servidor Linux (192.168.1.5):" -ForegroundColor Yellow
ping -n 2 192.168.1.5
Write-Host ""

# 6. Probar acceso HTTP por IP
Write-Host "6. Acceso HTTP por IP (192.168.1.5:80):" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "http://192.168.1.5" -TimeoutSec 5 -UseBasicParsing
    Write-Host "OK - Status: $($response.StatusCode)" -ForegroundColor Green
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host ""

# 7. Probar acceso HTTP por DNS
Write-Host "7. Acceso HTTP por DNS (www.proyectosd.com):" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "http://www.proyectosd.com" -TimeoutSec 5 -UseBasicParsing
    Write-Host "OK - Status: $($response.StatusCode)" -ForegroundColor Green
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host ""

# 8. Probar endpoint API por IP
Write-Host "8. Endpoint API por IP (http://192.168.1.5/api/spree_oauth/token):" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "http://192.168.1.5/api/spree_oauth/token" -Method POST -TimeoutSec 5 -UseBasicParsing
    Write-Host "Respuesta: $($response.StatusCode)" -ForegroundColor Green
} catch {
    if ($_.Exception.Response.StatusCode -eq 400) {
        Write-Host "OK - Backend responde (400 Bad Request es esperado sin parámetros)" -ForegroundColor Green
    } else {
        Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    }
}
Write-Host ""

# 9. Probar endpoint API por DNS
Write-Host "9. Endpoint API por DNS (http://www.proyectosd.com/api/spree_oauth/token):" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "http://www.proyectosd.com/api/spree_oauth/token" -Method POST -TimeoutSec 5 -UseBasicParsing
    Write-Host "Respuesta: $($response.StatusCode)" -ForegroundColor Green
} catch {
    if ($_.Exception.Response.StatusCode -eq 400) {
        Write-Host "OK - Backend responde (400 Bad Request es esperado sin parámetros)" -ForegroundColor Green
    } else {
        Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    }
}
Write-Host ""

Write-Host "=== FIN DEL DIAGNÓSTICO ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "INTERPRETACIÓN DE RESULTADOS:" -ForegroundColor Yellow
Write-Host "- Si el test 3 funciona pero el 4 no: Windows no está usando el DNS 192.168.1.10"
Write-Host "- Si el test 6 funciona pero el 7 no: Problema de DNS en Windows"
Write-Host "- Si el test 8 funciona pero el 9 no: DNS resuelve mal o firewall bloquea"
Write-Host "- Si todos funcionan: El problema está en el navegador (CORS, caché, etc.)"
