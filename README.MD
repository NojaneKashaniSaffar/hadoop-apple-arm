# 🧠 Hadoop on Apple Container (ARM64)

This project sets up a **Hadoop 3.2.1 distributed cluster** using **Apple’s `container` CLI**, where **each Hadoop service runs in its own VM**.  
It’s fully compatible with Apple Silicon and requires no Docker.

---

## ⚙️ Roles and Components

| Role | Container Name | Description | Ports |
|------|----------------|-------------|--------|
| 🗂️ NameNode | `namenode` | HDFS master node — manages metadata | 9870, 9000 |
| 💾 DataNode | `datanode` | Stores and serves actual data blocks | 9864 |
| 🧭 ResourceManager | `resourcemanager` | Manages and schedules YARN jobs | 8088 |
| ⚙️ NodeManager | `nodemanager` | Executes YARN tasks on worker VMs | 8042 |

Each container runs:
- Ubuntu 22.04  
- OpenJDK 11  
- Hadoop 3.2.1 (installed via `curl`)  
- Python3, `wget`, `curl`, and `ca-certificates`

## 🪜 Step 1 — Build the Base Idle Image

From the folder `base-ubuntu-idle/`, build the image that keeps VMs alive indefinitely:

```bash
container build --no-cache -t localhost/base-ubuntu-idle:latest .
```

This base image:
- Forces IPv4 for APT
- Installs minimal system tools
- Uses `idle.sh` as entrypoint (runs `sleep infinity`)

---


## 🧩 Step 2 — Create and Start Idle Containers

Run the setup script from your project root:

```bash
bash scripts/setup-idle.sh
```

This script will:
1. Remove old containers (if they exist)
2. Create new VMs: `namenode`, `datanode`, `resourcemanager`, `nodemanager`
3. Keep them idle and running

Check that all four are up:

```bash
container list
```

---

## 🌐 Step 3 — Refresh Hosts Mapping

Each time Apple containers restart, their IPs change.  
You must refresh host mappings inside each VM before launching Hadoop.

Run:

```bash
bash scripts/refresh-hosts.sh
```

This script:
- Reads each container’s IP with `container list`
- Updates `/etc/hosts` inside every VM

So each hostname (namenode, datanode, resourcemanager, nodemanager) resolves correctly.

---

## 🧱 Step 4 — Prepare Each VM

Do the following **for all four roles** (`namenode`, `datanode`, `resourcemanager`, `nodemanager`):

### 1️⃣ Install Dependencies
```bash
container exec <role> bash -lc "bash -s" < role-setup/install-deps.sh
```

This installs:
- `openjdk-11-jdk-headless`
- `wget`, `curl`, `python3`, `ca-certificates`, `iputils-ping`
- For RM/NM: `libjakarta-servlet-api-java` (required for YARN webapps)

### 2️⃣ Install Hadoop via Curl

Run this command for each container (namenode, datanode, resourcemanager, nodemanager):

```bash
container exec <role> bash -lc "bash -s" < role-setup/install-hadoop.sh
```

This script:
- Downloads Hadoop 3.2.1 directly from the official Apache mirror using curl
- Extracts it under `/opt/hadoop`
- Sets up the proper directory structure (`/opt/hadoop/bin`, `/opt/hadoop/sbin`, `/opt/hadoop/etc/hadoop`)
- Cleans up temporary files after extraction

If you want to change the Hadoop version, modify the HADOOP_VERSION variable in install-hadoop.sh:

```bash
HADOOP_VERSION=3.2.1
HADOOP_URL="https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz"
```

The install-hadoop.sh script should look like this:

```bash
#!/bin/bash
set -e

HADOOP_VERSION=3.2.1
HADOOP_URL="https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz"
INSTALL_DIR="/opt"

echo "🌐 Downloading Hadoop ${HADOOP_VERSION}..."
mkdir -p $INSTALL_DIR
cd /tmp

curl -L -o hadoop.tar.gz "$HADOOP_URL"

echo "📦 Extracting Hadoop..."
tar -xzf hadoop.tar.gz -C $INSTALL_DIR
mv $INSTALL_DIR/hadoop-${HADOOP_VERSION} $INSTALL_DIR/hadoop
rm -f hadoop.tar.gz

echo "✅ Hadoop ${HADOOP_VERSION} installed in $INSTALL_DIR/hadoop"
```

When finished, verify installation inside the container:

```bash
container exec <role> bash -lc "/opt/hadoop/bin/hadoop version"
```

```text
Hadoop 3.2.1
Source code repository https://gitbox.apache.org/repos/asf/hadoop.git -r 3e3ecf63c3b
Compiled by user on 2019-09-10
Compiled on 2019-09-10T00:00Z
```

⚠️ Note: The first curl may take time depending on your connection speed. The script automatically retries if the connection drops.

### 3️⃣ Set Environment Variables

Run the following command to configure persistent environment variables in each container:

```bash
container exec <role> bash -lc "bash -s" < role-setup/set-env.sh
```

This script appends the necessary exports into `/root/.bashrc` to ensure Hadoop and Java are available on every new shell session:

```bash
#!/bin/bash
set -e

echo "🧩 Setting environment variables..."

# Define key paths
JAVA_PATH="/usr/lib/jvm/java-11-openjdk-arm64"
HADOOP_PATH="/opt/hadoop"

# Append exports if not already present
grep -qxF "export JAVA_HOME=$JAVA_PATH" ~/.bashrc || echo "export JAVA_HOME=$JAVA_PATH" >> ~/.bashrc
grep -qxF "export HADOOP_HOME=$HADOOP_PATH" ~/.bashrc || echo "export HADOOP_HOME=$HADOOP_PATH" >> ~/.bashrc
grep -qxF 'export PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH' ~/.bashrc || echo 'export PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH' >> ~/.bashrc

echo "✅ Environment variables added successfully."
```


After execution, verify that everything is properly set inside the container:

```bash
container exec <role> bash -lc "echo \$JAVA_HOME && echo \$HADOOP_HOME && hadoop version"
```

Expected output:
```text
/usr/lib/jvm/java-11-openjdk-arm64
/opt/hadoop
Hadoop 3.2.1
...
```

💡 If you use a different OpenJDK path (for example, /usr/lib/jvm/java-1.11.0-openjdk-arm64), adjust JAVA_PATH in the script accordingly.

### 4️⃣ Push Final Hadoop Configuration Files

Once Hadoop and the environment variables are set, push the **final XML configuration files** to each container.  
Run the following command:

```bash
container exec <role> bash -lc "bash -s" < role-setup/push-conf.sh
```


The `push-conf.sh` script replaces the default Hadoop configuration with your corrected versions for all roles (NameNode, DataNode, ResourceManager, NodeManager):

```bash
#!/bin/bash
set -e

echo "🧱 Deploying Hadoop configuration files..."

CONF_DIR="/opt/hadoop/etc/hadoop"
mkdir -p $CONF_DIR

# Backup the original configs
if [ ! -d "${CONF_DIR}.bak" ]; then
  cp -r $CONF_DIR ${CONF_DIR}.bak
fi

# Push new configuration files from the project folder
cat > $CONF_DIR/core-site.xml <<'EOF'
<configuration>
  <property>
    <name>fs.defaultFS</name>
    <value>hdfs://namenode:9000</value>
  </property>
</configuration>
EOF

cat > $CONF_DIR/hdfs-site.xml <<'EOF'
<configuration>
  <property>
    <name>dfs.replication</name>
    <value>1</value>
  </property>
  <property>
    <name>dfs.namenode.name.dir</name>
    <value>file:/opt/hadoop/dfs/name</value>
  </property>
  <property>
    <name>dfs.datanode.data.dir</name>
    <value>file:/opt/hadoop/dfs/data</value>
  </property>
</configuration>
EOF

cat > $CONF_DIR/yarn-site.xml <<'EOF'
<configuration>
  <property>
    <name>yarn.resourcemanager.hostname</name>
    <value>resourcemanager</value>
  </property>
  <property>
    <name>yarn.nodemanager.aux-services</name>
    <value>mapreduce_shuffle</value>
  </property>
  <property>
    <name>yarn.nodemanager.aux-services.mapreduce.shuffle.class</name>
    <value>org.apache.hadoop.mapred.ShuffleHandler</value>
  </property>
</configuration>
EOF

cat > $CONF_DIR/mapred-site.xml <<'EOF'
<configuration>
  <property>
    <name>mapreduce.framework.name</name>
    <value>yarn</value>
  </property>
</configuration>
EOF

echo "✅ Hadoop configuration successfully deployed in $CONF_DIR"
```

After pushing the configuration, verify inside the container that your XMLs are correctly placed and readable:

```bash
container exec <role> bash -lc "ls /opt/hadoop/etc/hadoop/*.xml"
```

Expected output:
```text
/opt/hadoop/etc/hadoop/core-site.xml
/opt/hadoop/etc/hadoop/hdfs-site.xml
/opt/hadoop/etc/hadoop/yarn-site.xml
/opt/hadoop/etc/hadoop/mapred-site.xml
```

🧠 Each container uses the same set of configs, but the roles determine which services start (NameNode, DataNode, ResourceManager, NodeManager).
These XMLs are designed for a single-node-per-VM distributed setup using Apple’s container isolation.

### 5️⃣ Install Additional Dependencies

Before starting any Hadoop service, make sure each container includes the required dependencies.  
Run the following installation command in each role container:

```bash
container exec <role> bash -lc "apt-get update && apt-get install -y openjdk-11-jdk-headless python3 wget ssh rsync vim curl iputils-ping ca-certificates && apt-get clean"
```

This step ensures that:
- **Java 11** is installed and matches Hadoop’s compatibility.
- **Python 3** is available for later scripting, automation, and MapReduce job submission.
- **wget, curl, ssh, rsync, vim** are available for remote access, file sync, and debugging.
- **iputils-ping** helps test inter-container communication.
- **ca-certificates** ensures secure HTTPS communication for any downloads.

You can verify installation success using:

```bash
container exec <role> bash -lc "java -version && python3 --version && wget --version"
```

```text
openjdk version "11.0.xx" 2025-xx-xx
Python 3.10.x
GNU Wget 1.21.x
```

💡 Once this setup is confirmed working on one container, repeat it on all four:
namenode, datanode, resourcemanager, and nodemanager.

### 6️⃣ Start Hadoop Services (Silent Mode)

Once Hadoop, dependencies, and configs are ready, launch the cluster silently with your prepared script.

Run:

```bash
bash launch.sh
```

Example content of launch.sh:

```bash
#!/bin/bash
set -e

container exec namenode bash -c "/usr/local/bin/run-namenode.sh" &
sleep 2
container exec datanode bash -c "/usr/local/bin/run-datanode.sh" &
sleep 2
container exec resourcemanager bash -c "/usr/local/bin/run-resourcemanager.sh" &
sleep 2
container exec nodemanager bash -c "/usr/local/bin/run-nodemanager.sh" &
sleep 2

echo "✅ All Hadoop services launched in silent mode."
```

You can verify that all services are running using:

```bash
container list
```

```text
namenode         running  192.168.64.xx
datanode         running  192.168.64.xx
resourcemanager  running  192.168.64.xx
nodemanager      running  192.168.64.xx
```

🧭 This launches all containers asynchronously and redirects logs to `/opt/hadoop/logs/` inside each VM.
You can inspect logs using `container exec <role> cat /opt/hadoop/logs/<service>.log`.


### 7️⃣ Verify Web UI Access

After startup, you can access the following web interfaces from your host:

| Service | URL | Description |
|----------|-----|-------------|
| NameNode | `http://<namenode_ip>:9870` | HDFS Overview |
| DataNode | `http://<datanode_ip>:9864` | DataNode Status |
| ResourceManager | `http://<resourcemanager_ip>:8088` | YARN Cluster |
| NodeManager | `http://<nodemanager_ip>:8042` | NodeManager Node UI |

> ⚠️ On Apple Containers, use `container inspect <name>` to get the container’s current IP,  
> as they can change at each restart if not statically mapped.

Example:
```bash
container inspect namenode | grep Address
```


### ✅ 8️⃣ Final Check

When all services are running properly:
- `namenode` shows the cluster at 100% healthy.
- `datanode` is connected and visible in the NameNode UI.
- `resourcemanager` is reachable at port `8088`.
- `nodemanager` registers successfully and shows available resources.

To test the cluster quickly, execute:

```bash
container exec namenode bash -lc "/opt/hadoop/bin/hdfs dfs -mkdir /test && /opt/hadoop/bin/hdfs dfs -ls /"
```

If the output lists /test, your distributed filesystem is working 🎉.

### 9️⃣ Automate IP Refresh and Host Synchronization

Because Apple Containers assign **dynamic IPs** to each VM at runtime,  
you need to refresh the Hadoop hostnames after every system reboot or container restart.

Run the following command **after launching idle containers but before starting Hadoop**:

```bash
bash refresh-hosts.sh
```


Here’s the content of `refresh-hosts.sh` — it automatically detects the IPs of each container  
and updates every node’s `/etc/hosts` file to maintain connectivity across the Hadoop cluster:

```bash
#!/bin/bash
set -e

echo "🔄 Refreshing container IPs..."

# Retrieve IPs dynamically from Apple’s container CLI
NAMENODE_IP=$(container list | awk '/namenode/ {print $6}')
DATANODE_IP=$(container list | awk '/datanode/ {print $6}')
RESOURCEMANAGER_IP=$(container list | awk '/resourcemanager/ {print $6}')
NODEMANAGER_IP=$(container list | awk '/nodemanager/ {print $6}')

echo "🧠 Current IPs:"
echo "  - NameNode: $NAMENODE_IP"
echo "  - DataNode: $DATANODE_IP"
echo "  - ResourceManager: $RESOURCEMANAGER_IP"
echo "  - NodeManager: $NODEMANAGER_IP"
echo

# Prepare new /etc/hosts content
HOSTS_CONTENT=$(cat <<EOF
127.0.0.1   localhost
$NAMENODE_IP    namenode
$DATANODE_IP    datanode
$RESOURCEMANAGER_IP    resourcemanager
$NODEMANAGER_IP    nodemanager
EOF
)

# Push updates into all containers
for c in namenode datanode resourcemanager nodemanager; do
  echo "📡 Updating /etc/hosts in $c..."
  echo "$HOSTS_CONTENT" | container exec -i $c bash -c "cat > /etc/hosts"
done

echo "✅ All /etc/hosts files synchronized."
```


After execution, validate that all containers can reach each other by hostname:

```bash
container exec namenode ping -c 1 datanode
container exec resourcemanager ping -c 1 nodemanager
```

Expected:
```text
PING datanode (192.168.64.xx): 56 data bytes
64 bytes from 192.168.64.xx: icmp_seq=0 ttl=64 time=0.2 ms
```

🧩 This step ensures stable communication across containers without manual IP updates.
Run this script every time containers are restarted or recreated to maintain cluster integrity.


### 🧠 Summary

Here’s the full startup flow:

1️⃣ **Build your base idle image** using `setup-idle.sh`.  
2️⃣ **Run the four containers** (`namenode`, `datanode`, `resourcemanager`, `nodemanager`).  
3️⃣ **Execute `refresh-hosts.sh`** to align hostnames and IPs.  
4️⃣ **Install Hadoop, Java, Python, and dependencies** if not yet done.  
5️⃣ **Push configuration XMLs** to `/opt/hadoop/etc/hadoop/`.  
6️⃣ **Launch services** silently with `launch.sh`.  
7️⃣ **Access web UIs** and verify that all nodes are healthy.

> ✅ Once everything is up, your Apple-Container Hadoop cluster runs just like a full distributed HDFS/YARN setup — but with isolated macOS VMs acting as nodes.  
> Perfect for lightweight development, testing, and teaching distributed systems on Apple Silicon.
