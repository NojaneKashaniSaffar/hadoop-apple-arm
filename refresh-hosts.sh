#!/bin/bash
set -e

echo "🔍 Getting Hadoop IP's"

# Getting IP for each container
NAMENODE_IP=$(container list | awk '/namenode/ {print $6}')
DATANODE_IP=$(container list | awk '/datanode/ {print $6}')
RESOURCEMANAGER_IP=$(container list | awk '/resourcemanager/ {print $6}')
NODEMANAGER_IP=$(container list | awk '/nodemanager/ {print $6}')

echo "📡 NameNode IP: $NAMENODE_IP"
echo "📡 DataNode IP: $DATANODE_IP"
echo "📡 ResourceManager IP: $RESOURCEMANAGER_IP"
echo "📡 NodeManager IP: $NODEMANAGER_IP"
echo

# Injecting /etc/hosts in each container
update_hosts() {
  local container=$1
  echo "🧠 Updating /etc/hosts in $container..."

  container exec $container bash -c "cat <<EOF > /etc/hosts
127.0.0.1   localhost $container
$NAMENODE_IP    namenode
$DATANODE_IP    datanode
$RESOURCEMANAGER_IP    resourcemanager
$NODEMANAGER_IP    nodemanager
EOF"
}

# Apply on each container
for c in namenode datanode resourcemanager nodemanager; do
  update_hosts $c
done

echo
echo "✅ /etc/hosts mis à jour dans tous les containers."

# Quick checkup : ping between nodes
echo
for c in namenode datanode resourcemanager nodemanager; do
  echo "🔎 Checking in $c..."
  container exec $c bash -c "ping -c 1 namenode && ping -c 1 datanode && ping -c 1 resourcemanager && ping -c 1 nodemanager >/dev/null 2>&1 && echo '✅ OK' || echo '❌ Erreur de ping'"
done
