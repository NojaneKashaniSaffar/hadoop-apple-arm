FROM localhost/base-ubuntu-idle:latest

RUN apt-get update && apt-get install -y \
    libjakarta-activation-java libjaxb-api-java libjaxb-java && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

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
    echo '<configuration>\n  <property>\n    <name>yarn.resourcemanager.hostname</name>\n    <value>RESOURCEMANAGER_IP</value>\n  </property>\n  <property>\n    <name>yarn.nodemanager.aux-services</name>\n    <value>mapreduce_shuffle</value>\n  </property>\n  <property>\n    <name>yarn.nodemanager.vmem-check-enabled</name>\n    <value>false</value>\n  </property>\n</configuration>' > $HADOOP_HOME/etc/hadoop/yarn-site.xml && \
    echo '<configuration>\n  <property>\n    <name>mapreduce.framework.name</name>\n    <value>yarn</value>\n  </property>\n</configuration>' > $HADOOP_HOME/etc/hadoop/mapred-site.xml && \
    echo 'export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-arm64\nexport HADOOP_HOME=/opt/hadoop\nexport PATH=$PATH:$HADOOP_HOME/bin:$HADOOP_HOME/sbin' > $HADOOP_HOME/etc/hadoop/hadoop-env.sh

COPY run-nodemanager.sh /usr/local/bin/run-nodemanager.sh
RUN chmod +x /usr/local/bin/run-nodemanager.sh

CMD ["/usr/local/bin/run-nodemanager.sh"]