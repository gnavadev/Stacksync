#!/usr/bin/env bash
set -euo pipefail

echo "⚠️  WARNING: This script will remove Docker containers, images, volumes, and networks."
echo "You'll be asked before each step."
echo

# Stop all containers
if [ -n "$(docker ps -q)" ]; then
  echo "Stopping all running containers..."
  docker stop $(docker ps -q)
else
  echo "No running containers."
fi
echo

# Remove all containers
if [ -n "$(docker ps -aq)" ]; then
  read -p "Remove ALL containers? [y/N] " ans
  if [[ "$ans" =~ ^[Yy]$ ]]; then
    docker rm $(docker ps -aq)
  fi
else
  echo "No containers found."
fi
echo

# Remove all images
if [ -n "$(docker images -q)" ]; then
  read -p "Remove ALL images? [y/N] " ans
  if [[ "$ans" =~ ^[Yy]$ ]]; then
    docker rmi -f $(docker images -q)
  fi
else
  echo "No images found."
fi
echo

# Remove all volumes
if [ -n "$(docker volume ls -q)" ]; then
  read -p "Remove ALL volumes? [y/N] " ans
  if [[ "$ans" =~ ^[Yy]$ ]]; then
    docker volume rm $(docker volume ls -q)
  fi
else
  echo "No volumes found."
fi
echo

# Remove all networks (except default ones)
NETS=$(docker network ls --format '{{.Name}}' | grep -v -E '^(bridge|host|none)$' || true)
if [ -n "$NETS" ]; then
  read -p "Remove ALL custom networks? [y/N] " ans
  if [[ "$ans" =~ ^[Yy]$ ]]; then
    docker network rm $NETS
  fi
else
  echo "No custom networks found."
fi
echo

# Final prune
read -p "Run 'docker system prune -a --volumes' to clean EVERYTHING else (cache, build data)? [y/N] " ans
if [[ "$ans" =~ ^[Yy]$ ]]; then
  docker system prune -a --volumes -f
fi

echo
echo "✅ Docker cleanup completed."
