# 🛠️ Installation Guide

This guide covers setting up the complete environment required to deploy and test the **SafeLine WAF Home Lab**, using an **Ubuntu Linux host** for the target/firewall stack and a **Kali Linux VM** in VirtualBox as the attacker machine.

---

## 🧩 Lab Environment Overview

| Component | Platform / OS | Role | Network & Ports |
| :--- | :--- | :--- | :--- |
| **Host Machine** | Ubuntu Linux | Runs SafeLine WAF (Docker), Apache2, PHP, MySQL, and DVWA | LAN IP (`192.168.1.13`) — Ports `443` (WAF), `8080` (Apache), `9443` (SafeLine UI) |
| **Attacker VM** | Kali Linux (VirtualBox) | Simulates SQL Injection, HTTP Flood, and reconnaissance attacks | Bridged Adapter (same local subnet as Ubuntu host) |

---

## 📋 Prerequisites

- **Hardware:** At least 8 GB RAM and 30+ GB free disk space on the Ubuntu host
- **Hypervisor:** Oracle VirtualBox installed on the Ubuntu host with a Kali Linux VM
- **Internet Access:** Required for downloading APT packages, DVWA, and SafeLine Docker images

---

## 🌐 1. VirtualBox Network Configuration (Kali Linux VM)

To allow the Kali Linux VM to communicate directly with the Ubuntu host on the same subnet:

1. Open **Oracle VirtualBox**, select your **Kali Linux** VM, and click **Settings → Network**.
2. Under **Adapter 1**:
   - Check **Enable Network Adapter**
   - Set **Attached to:** `Bridged Adapter`
   - Set **Name:** Select your Ubuntu host's active network interface (Wi-Fi or Ethernet)
3. Click **OK** and boot the Kali Linux VM.
4. Verify IP addressing on both machines to confirm they share the same subnet:
   ```bash
   ip a
   ```

---

## 🧱 2. LAMP Stack & DVWA Installation (Ubuntu Host)

### Step 2.1: Install Apache2, PHP, MySQL, and Required Tools

Update your system repositories and install the LAMP stack along with `git`, `openssl`, and `net-tools`:

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y apache2 php php-mysql mysql-server git openssl net-tools
```

### Step 2.2: Configure the MySQL Database

1. *(Optional)* Run the MySQL security script:
   ```bash
   sudo mysql_secure_installation
   ```
   *(Note: If you enable the `validate_password` plugin during this step, set the policy to `LOW` or use a strong password matching your DVWA configuration.)*

2. Log into the MySQL shell and create the `dvwa` database, user, and sample target table:
   ```bash
   sudo mysql
   ```
   ```sql
   CREATE DATABASE IF NOT EXISTS dvwa;
   CREATE USER IF NOT EXISTS 'dvwa'@'localhost' IDENTIFIED BY 'p@ssw0rd';
   CREATE USER IF NOT EXISTS 'dvwa'@'127.0.0.1' IDENTIFIED BY 'p@ssw0rd';
   GRANT ALL PRIVILEGES ON dvwa.* TO 'dvwa'@'localhost';
   GRANT ALL PRIVILEGES ON dvwa.* TO 'dvwa'@'127.0.0.1';
   FLUSH PRIVILEGES;

   USE dvwa;
   CREATE TABLE IF NOT EXISTS test_users (
     id INT NOT NULL AUTO_INCREMENT,
     username VARCHAR(50) NOT NULL,
     password VARCHAR(50) NOT NULL,
     PRIMARY KEY (id)
   );
   INSERT INTO test_users (username, password) VALUES
   ('alice', 'alice123'),
   ('bob', 'bob123'),
   ('admin', 'admin123');
   EXIT;
   ```

### Step 2.3: Clone & Set Permissions for DVWA

1. Clone the official DVWA repository into `/var/www/html`:
   ```bash
   cd /var/www/html
   sudo git clone https://github.com/digininja/DVWA.git
   ```
2. Create the configuration file from the sample template and set proper ownership and permissions:
   ```bash
   sudo cp /var/www/html/DVWA/config/config.inc.php.dist /var/www/html/DVWA/config/config.inc.php
   sudo chown -R www-data:www-data /var/www/html/DVWA
   sudo chmod -R 755 /var/www/html/DVWA
   ```
3. Verify `/var/www/html/DVWA/config/config.inc.php` matches your database credentials:
   ```php
   $_DVWA[ 'db_server' ]   = getenv('DB_SERVER') ?: '127.0.0.1';
   $_DVWA[ 'db_database' ] = getenv('DB_DATABASE') ?: 'dvwa';
   $_DVWA[ 'db_user' ]     = getenv('DB_USER') ?: 'dvwa';
   $_DVWA[ 'db_password' ] = getenv('DB_PASSWORD') ?: 'p@ssw0rd';
   $_DVWA[ 'db_port' ]     = getenv('DB_PORT') ?: '3306';
   ```

---

## 🛡️ 3. SafeLine WAF Installation (Ubuntu Host)

SafeLine WAF deploys as a set of Docker containers (`safeline-tengine`, `safeline-detector`, `safeline-mgt`, `safeline-pg`, etc.).

### Step 3.1: Verify Docker Installation

Ensure Docker Engine and Docker Compose are installed and active:

```bash
docker --version
sudo systemctl enable --now docker
```

*(If Docker is not yet installed, install it via `sudo apt install -y docker.io docker-compose-v2`.)*

### Step 3.2: Run SafeLine's Automated Installer

Execute the official SafeLine installation script with root privileges:

```bash
sudo bash -c "$(curl -fsSLk https://waf.chaitin.com/release/latest/manager.sh)" -- --en
```

Follow the on-screen prompts to complete the deployment. Once finished, record the generated credentials printed in the terminal:
- **Management Console URL:** `https://192.168.1.13:9443`
- **Admin Username & Password**

### Step 3.3: Verify Running Containers

Confirm all SafeLine services are up and healthy:

```bash
sudo docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
```

*(Tip: If you ever lose your SafeLine admin password, reset it anytime using `sudo docker exec safeline-mgt resetadmin`.)*

---

## 🔥 4. Host Firewall Verification (UFW)

If `ufw` is enabled on your Ubuntu host, allow traffic on the required lab ports so your Kali Linux VM can reach SafeLine WAF:

```bash
sudo ufw status
sudo ufw allow 443/tcp
sudo ufw allow 9443/tcp
```

---

## ➡️ Next Step

Proceed to **[Configuration Guide](configuration.md)** to move Apache to port `8080`, configure `/etc/hosts`, generate self-signed SSL certificates, and onboard DVWA into SafeLine WAF.
