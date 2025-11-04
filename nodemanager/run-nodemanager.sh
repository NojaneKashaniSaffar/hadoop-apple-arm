#!/bin/bash
set -e
source ~/.bashrc

export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-arm64
export PATH=$JAVA_HOME/bin:$PATH

mkdir -p /opt/hadoop/dfs/data /opt/hadoop/logs /var/run

nohup /opt/hadoop/bin/hdfs datanode > /opt/hadoop/logs/datanode.log 2>&1 &
echo $! > /var/run/datanode.pid
echo "✅ DataNode started (PID $(cat /var/run/datanode.pid))"