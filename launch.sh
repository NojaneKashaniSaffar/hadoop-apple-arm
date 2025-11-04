#!/bin/bash
set -e

echo "🚀 Launching Hadoop cluster..."

# NameNode
echo "📦 Starting NameNode..."
container exec namenode bash -c "/usr/local/bin/run-namenode.sh"
sleep 5

# DataNode
echo "📦 Starting DataNode..."
container exec datanode bash -c "/usr/local/bin/run-datanode.sh"
sleep 5

# ResourceManager
echo "📦 Starting ResourceManager..."
container exec resourcemanager bash -c "/usr/local/bin/run-resourcemanager.sh"
sleep 5

# NodeManager
echo "📦 Starting NodeManager..."
container exec nodemanager bash -c "/usr/local/bin/run-nodemanager.sh"

echo "✅ All Hadoop services are running !"
echo "🌐 UI Web Access :"
echo " - NameNode : http://$(container list | awk '/namenode/ {print $6}'):9870"
echo " - ResourceManager : http://$(container list | awk '/resourcemanager/ {print $6}'):8088"