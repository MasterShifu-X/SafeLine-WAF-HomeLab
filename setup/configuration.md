# ⚙️ Configuration Guide

This document explains how to configure the backend web server, local DNS resolution, self-signed SSL/TLS certificates, and **SafeLine WAF** application and security policies.

---

## 🖥️ 1. Apache Backend Port & DocumentRoot Configuration

Because SafeLine WAF binds to standard HTTP/HTTPS ports (`80` and `443`), Apache must be moved to port `8080` and pointed directly to the DVWA directory.

### Step 1.1: Change Apache Listening Port to `8080`

1. Open `/etc/apache2/ports.conf`:
   ```bash
   sudo nano /etc/apache2/ports.conf
   ```
2. Change `Listen 80` to:
   ```apache
   Listen 8080
   ```

### Step 1.2: Update the VirtualHost & DocumentRoot

1. Open `/etc/apache2/sites-available/000-default.conf`:
   ```bash
   sudo nano /etc/apache2/sites-available/000-default.conf
   ```
2. Update `<VirtualHost *:80>` to `<VirtualHost *:8080>` and set `DocumentRoot` to `/var/www/html/DVWA`:
   ```apache
   <VirtualHost *:8080>
       ServerAdmin webmaster@localhost
       DocumentRoot /var/www/html/DVWA

       <Directory /var/www/html/DVWA>
           Options Indexes FollowSymLinks
           AllowOverride All
           Require all granted
       </Directory>

       ErrorLog ${APACHE_LOG_DIR}/error.log
       CustomLog ${APACHE_LOG_DIR}/access.log combined
   </VirtualHost>
   ```
3. Validate the configuration and restart Apache:
   ```bash
   sudo apache2ctl configtest
   sudo systemctl restart apache2
   ```

### Step 1.3: Initialize the DVWA Database

1. Open `http://127.0.0.1:8080/setup.php` in a browser on the Ubuntu host.
2. Click **Create / Reset Database**.
3. Log in with the default DVWA credentials (`admin` / `password`), navigate to **DVWA Security**, and set the level to **Low**.

---

## 🌐 2. Local DNS Resolution (`/etc/hosts`)

Map `dvwa.local` to the Ubuntu host's LAN IP (`192.168.1.13`) on **both** the Ubuntu host and the Kali Linux VM:

1. Edit `/etc/hosts` on both machines:
   ```bash
   sudo nano /etc/hosts
   ```
2. Add the following entry:
   ```text
   192.168.1.13   dvwa.local
   ```
3. Verify resolution from Kali Linux:
   ```bash
   ping -c 2 dvwa.local
   ```

---

## 🔐 3. Self-Signed SSL/TLS Certificate Generation

Generate a 2048-bit RSA private key and a 365-day self-signed X.509 certificate on the Ubuntu host:

```bash
sudo mkdir -p /etc/ssl/dvwa
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/dvwa/dvwa.key \
  -out /etc/ssl/dvwa/dvwa.crt \
  -subj "/C=ID/ST=EastJava/L=Surabaya/O=HomeLab/CN=dvwa.local"

sudo chmod 600 /etc/ssl/dvwa/dvwa.key
sudo chmod 644 /etc/ssl/dvwa/dvwa.crt
```

---

## 🛡️ 4. SafeLine WAF Application Onboarding

### Step 4.1: Import the SSL Certificate

1. Log into the SafeLine WAF management console at `https://192.168.1.13:9443`.
2. Navigate to **Certificates → Add Certificate**.
3. Upload `/etc/ssl/dvwa/dvwa.crt` (Certificate) and `/etc/ssl/dvwa/dvwa.key` (Private Key), then click **Submit**.

### Step 4.2: Configure the Reverse Proxy Application

1. Navigate to **Applications → Add Application**.
2. Fill in the reverse proxy parameters:
   - **Domain:** `dvwa.local`
   - **Port:** `443` (toggle **SSL** on and select the imported `dvwa.local` certificate; remove port `80` so HTTP is disabled)
   - **Access Method:** `Reverse Proxy`
   - **Upstream:** `http://192.168.1.13:8080`
3. Click **Submit** and confirm the application status displays **DEFENSE MODE (Attacks will be blocked)**.

---

## 🚨 5. SafeLine WAF Security Policy Configuration

Configure the following defensive controls in SafeLine WAF to test against Kali Linux:

### 5.1. Semantic Attack Detection (SQL Injection)
1. Go to **Protections → Detection Mode** (or **Applications → dvwa.local → Attacks**).
2. Ensure **SQL Injection** is set to **Balance Mode**.

### 5.2. HTTP Flood (Rate Limiting)
1. Open **Applications → dvwa.local → HTTP Flood** (or **Protections → HTTP Flood**).
2. Enable rate limiting with:
   - **Trigger Condition:** `3 requests` within `10 seconds`
   - **Action:** `Block` for `5 minutes`

### 5.3. WAF Authentication Gateway
1. Open **Applications → dvwa.local → Auth**.
2. Enable **Auth Sign-In**, create a WAF user account, and scope the rule to the Kali Linux VM IP (`<Kali-VM-IP>`) so external requests must authenticate at the WAF edge before reaching DVWA.

### 5.4. Custom IP Deny Rule
1. Go to **Protections → Custom Rules → Add Rule**.
2. Configure the rule:
   - **Match Condition:** `Source IP == <Kali-VM-IP>`
   - **Action:** `Deny`
3. Toggle the rule on/off as needed when running individual test scenarios.

---

## ✅ Verification

From the Kali Linux VM, open Firefox and navigate to `https://dvwa.local`:
1. Accept the self-signed certificate warning (**Advanced → Accept the Risk and Continue**).
2. Confirm the DVWA login screen loads over HTTPS without specifying port `:8080`.
3. Proceed to [**Workflow Explanation**](../docs/workflow.md) to review the full inspection and blocking lifecycle.
