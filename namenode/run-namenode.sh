#!/bin/bash
set -e
source ~/.bashrc

export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-arm64
export PATH=$JAVA_HOME/bin:$PATH

mkdir -p /opt/hadoop/dfs/name /opt/hadoop/logs /var/run

if [ ! -d "/opt/hadoop/dfs/name/current" ]; then
  echo "🧱 Formatting NameNode..."
  /opt/hadoop/bin/hdfs namenode -format mycluster -force > /opt/hadoop/logs/format.log 2>&1
fi

nohup /opt/hadoop/bin/hdfs namenode > /opt/hadoop/logs/namenode.log 2>&1 &
echo $! > /var/run/namenode.pid
echo "✅ NameNode started (PID $(cat /var/run/namenode.pid))"