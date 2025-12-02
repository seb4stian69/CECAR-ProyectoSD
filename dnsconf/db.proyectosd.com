$TTL    604800
@       IN      SOA     ns1.proyectosd.com. admin.proyectosd.com. (
                              4         ; Serial (incrementado)
                         604800         ; Refresh
                          86400         ; Retry
                        2419200         ; Expire
                         604800 )       ; Negative Cache TTL

; Name servers
@       IN      NS      ns1.proyectosd.com.

; A records para el servidor DNS (Windows PC)
ns1.proyectosd.com.             IN      A       192.168.1.10

; A records SOLO para el frontend (puerto 8080)
; El backend, DB y otros servicios se comunican internamente en Docker
@                               IN      A       192.168.1.5
www                             IN      A       192.168.1.5

; CNAME records (aliases para el frontend)
ecommerce                       IN      CNAME   www.proyectosd.com.
tienda                          IN      CNAME   www.proyectosd.com.
