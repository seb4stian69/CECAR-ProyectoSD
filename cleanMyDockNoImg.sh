#!/bin/bash
echo "🧹 Limpiando Docker sin eliminar imágenes..."

echo "Deteniendo contenedores..."
docker stop $(docker ps -aq) 2>/dev/null

echo "Eliminando contenedores..."
docker rm $(docker ps -aq) 2>/dev/null

echo "Eliminando volúmenes..."
docker volume rm $(docker volume ls -q) 2>/dev/null

echo "Limpiando sistema sin tocar imágenes..."
docker system prune --volumes -f

echo "✅ Docker limpio (imágenes intactas)!"
docker ps -a
docker images
docker volume ls
