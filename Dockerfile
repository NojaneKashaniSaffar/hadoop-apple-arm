FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive

RUN echo 'Acquire::ForceIPv4 "true";' > /etc/apt/apt.conf.d/99force-ipv4 && \
    sed -i 's|http://archive.ubuntu.com/ubuntu/|http://ports.ubuntu.com/ubuntu-ports/|g' /etc/apt/sources.list && \
    apt-get update && \
    apt-get install -y openjdk-11-jdk-headless ssh rsync vim curl wget python3 iputils-ping net-tools ca-certificates && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

COPY idle.sh /usr/local/bin/idle.sh
RUN chmod +x /usr/local/bin/idle.sh

ENTRYPOINT ["/usr/local/bin/idle.sh"]