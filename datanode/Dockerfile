FROM localhost/base-ubuntu-idle:latest

ENV HADOOP_VERSION=3.2.1
ENV HADOOP_HOME=/opt/hadoop
ENV PATH=$PATH:$HADOOP_HOME/bin:$HADOOP_HOME/sbin
ENV JAVA_HOME=/usr/lib/jvm/java-11-openjdk-arm64

RUN mkdir -p /opt && \
    curl -4 -fSL "https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz" \
         -o /tmp/hadoop.tar.gz && \
    tar -xzf /tmp/hadoop.tar.gz -C /opt && \
    mv /opt/hadoop-${HADOOP_VERSION} $HADOOP_HOME && \
    rm /tmp/hadoop.tar.gz

RUN mkdir -p $HADOOP_HOME/etc/hadoop && \
    echo '<configuration>\n  <property>\n    <name>fs.defaultFS</name>\n    <value>hdfs://NAMENODE_IP:9000</value>\n  </property>\n</configuration>' > $HADOOP_HOME/etc/hadoop/core-site.xml && \
    echo '<configuration>\n  <property>\n    <name>dfs.datanode.data.dir</name>\n    <value>file:/opt/hadoop/dfs/data</value>\n  </property>\n  <property>\n    <name>dfs.replication</name>\n    <value>1</value>\n  </property>\n  <property>\n    <name>dfs.permissions</name>\n    <value>false</value>\n  </property>\n</configuration>' > $HADOOP_HOME/etc/hadoop/hdfs-site.xml && \
    echo 'export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-arm64\nexport HADOOP_HOME=/opt/hadoop\nexport PATH=$PATH:$HADOOP_HOME/bin:$HADOOP_HOME/sbin' > $HADOOP_HOME/etc/hadoop/hadoop-env.sh

RUN echo '#!/bin/bash\n\
set -e\n\
source ~/.bashrc\n\
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-arm64\n\
export PATH=$JAVA_HOME/bin:$PATH\n\
mkdir -p /opt/hadoop/dfs/name /opt/hadoop/logs /var/run\n\
if [ ! -d "/opt/hadoop/dfs/name/current" ]; then\n\
  echo "🧱 Formatting NameNode..."\n\
  /opt/hadoop/bin/hdfs namenode -format mycluster -force > /opt/hadoop/logs/format.log 2>&1\n\
fi\n\
nohup /opt/hadoop/bin/hdfs namenode > /opt/hadoop/logs/namenode.log 2>&1 &\n\
echo $! > /var/run/namenode.pid\n\
echo "✅ NameNode started (PID $(cat /var/run/namenode.pid))"\n' > /usr/local/bin/run-namenode.sh && \
chmod +x /usr/local/bin/run-namenode.sh

CMD ["/usr/local/bin/run-datanode.sh"]