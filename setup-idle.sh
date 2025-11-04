#!/bin/bash
set -e

# Delete old VM's
for c in namenode datanode resourcemanager nodemanager; do
  container rm -f $c >/dev/null 2>&1 || true
done

# Create new VM's
echo "🚀 Starting Hadoop VM..."
container run -d --name namenode localhost/base-ubuntu-idle:latest
container run -d --name datanode localhost/base-ubuntu-idle:latest
container run -d --name resourcemanager localhost/base-ubuntu-idle:latest
container run -d --name nodemanager localhost/base-ubuntu-idle:latest

echo "✅ All VM are in idle."
echo
container list

# Optionnel : attendre qu'elles bootent
sleep 3

echo "🧠 Connect to a container:"
echo "   container exec -it namenode bash"
echo "   container exec -it datanode bash"
echo "   container exec -it resourcemanager bash"
echo "   container exec -it nodemanager bash"
