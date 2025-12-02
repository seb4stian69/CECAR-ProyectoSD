#!/bin/bash
echo "🧹 Limpiando Docker completamente..."

echo "Deteniendo contenedores..."
docker stop $(docker ps -aq) 2>/dev/null

echo "Eliminando contenedores..."
docker rm $(docker ps -aq) 2>/dev/null

echo "Eliminando imágenes..."
docker rmi $(docker images -q) -f 2>/dev/null

echo "Eliminando volúmenes..."
docker volume rm $(docker volume ls -q) 2>/dev/null

echo "Limpiando sistema..."
docker system prune -a --volumes -f

echo "✅ Docker limpio!"
docker ps -a
docker images
docker volume ls