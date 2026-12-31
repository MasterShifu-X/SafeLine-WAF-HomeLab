# 🛡️ Web Application Firewall Home Lab (SafeLine WAF + DVWA + Kali Linux)

## 📌 Overview

This project demonstrates a hands-on web application security home lab designed to protect a vulnerable web application against common web attacks using a self-hosted, reverse-proxy Web Application Firewall (WAF).

The environment integrates:
- **SafeLine WAF (Docker)** as an Nginx/Tengine-based reverse proxy firewall
- **Apache2 + PHP + MySQL (LAMP Stack)** hosting **DVWA (Damn Vulnerable Web Application)** on an isolated backend port (`8080`)
- **OpenSSL** for self-signed X.509 SSL/TLS certificate generation and HTTPS enforcement
- **Kali Linux (VirtualBox Bridged VM)** as the attacker machine

When malicious traffic (such as SQL Injection or HTTP Flood requests) is sent from Kali Linux to `https://dvwa.local`, SafeLine WAF intercepts, inspects, and blocks the attack at the reverse proxy edge before it reaches the backend Apache server or MySQL database.

---

## 🎯 Objectives

- Deploy **SafeLine WAF** as a reverse proxy in front of an intentionally vulnerable web application (**DVWA**)
- Isolate the backend web server on port `8080` and enforce encrypted `443/HTTPS` access using self-signed SSL certificates
- Configure local DNS resolution (`/etc/hosts`) across both the Ubuntu host and Kali Linux VM
- Simulate and block **SQL Injection** attacks with DVWA set to **Low** security
- Configure and validate **HTTP Flood (DoS) rate limiting**, **WAF-level Authentication**, and **Custom IP Deny Rules**
- Analyze attack logs, blocked payloads, and traffic telemetry in the SafeLine management console

---

## 🏗️ Architecture

![Architecture](docs/images/architecture.png)

```text
┌─────────────────────────┐          HTTPS (443)           ┌──────────────────────────────────────────────────┐
│     Kali Linux VM       │ ─────────────────────────────► │                  Ubuntu Host                     │
│  (VirtualBox Bridged)   │        https://dvwa.local      │                                                  │
│                         │                                │  ┌────────────────────┐    HTTP (8080)           │
│  • Firefox / curl       │ ◄───────────────────────────── │  │    SafeLine WAF    │ ───────────────────────► │
│  • SQLi & Flood Tests   │     403 Forbidden (Blocked)    │  │  (Reverse Proxy)   │   ┌──────────────────┐   │
└─────────────────────────┘                                │  │  Ports: 443, 9443  │   │  Apache2 + DVWA  │   │
                                                           │  └────────────────────┘   │   Port: 8080     │   │
                                                           │                           └────────┬─────────┘   │
                                                           │                                    ▼             │
                                                           │                           ┌──────────────────┐   │
                                                           │                           │  MySQL Database  │   │
                                                           │                           │   Port: 3306     │   │
                                                           │                           └──────────────────┘   │
                                                           └──────────────────────────────────────────────────┘
```

---

## 🔄 Workflow

1. Attacker (**Kali Linux**) sends a request to `https://dvwa.local`
2. Local `/etc/hosts` resolves `dvwa.local` to the Ubuntu host LAN IP (`192.168.1.13`)
3. **SafeLine WAF** (`safeline-tengine`) terminates TLS on port `443` and passes the HTTP request through multi-layer inspection:
   - Evaluates **Custom IP Deny Rules** (source IP blocklist)
   - Evaluates **HTTP Flood** rate-limiting thresholds
   - Verifies **WAF Authentication Gateway** session credentials (when enabled)
   - Runs semantic analysis (`safeline-detector`) against **SQL Injection**, **XSS**, and OWASP Top 10 payloads
4. **Decision:**
   - If **Malicious / Rule Matched** → SafeLine drops the request (`403 Access Forbidden`) and logs the event in PostgreSQL (`safeline-pg`)
   - If **Clean** → SafeLine proxies the request internally to Apache (`http://192.168.1.13:8080`)
5. DVWA processes legitimate requests and returns the response back through SafeLine WAF

For a deeper technical breakdown, see [**Workflow Documentation**](docs/workflow.md).

---

## 🧰 Technologies Used

- **SafeLine WAF** – Self-hosted Web Application Firewall (Docker deployment)
- **Ubuntu Linux** – Host machine running SafeLine WAF and the LAMP backend
- **Kali Linux** – Attacker VM running in Oracle VirtualBox (`Bridged Adapter`)
- **Apache2, PHP & MySQL** – Backend web server and relational database stack
- **DVWA (Damn Vulnerable Web Application)** – Deliberately vulnerable target application
- **OpenSSL** – Self-signed SSL/TLS certificate generation
- **Docker** – Container runtime managing SafeLine services (`safeline-tengine`, `safeline-detector`, `safeline-mgt`, `safeline-pg`)

---

## 🔍 WAF Protection & Detection Rules

### 1. Semantic Attack Detection (SQL Injection)
- **Protection Module:** `SQL Injection` → **Balance Mode**
- **Test Payload:**
  ```sql
  ' OR '1'='1
  ```
- **Behavior:** Intercepted by SafeLine's semantic analysis engine before reaching DVWA's vulnerable PHP/MySQL query.

### 2. HTTP Flood (Rate Limiting)
- **Threshold:** `3 requests` within `10 seconds`
- **Action:** Automatic IP ban for `5 minutes`

### 3. WAF Authentication Gateway
- **Scope:** Enforced on `dvwa.local` for requests originating from the Kali Linux VM IP
- **Behavior:** Prompts for WAF-level username/password credentials before forwarding traffic to DVWA

### 4. Custom Deny Rule
- **Condition:** `Source IP == <Kali-VM-IP>`
- **Action:** Immediate `Block / Deny` (`403 Forbidden`) at the reverse proxy edge

---

## 📂 Repository Structure

```text
SafeLine-WAF-HomeLab/
├── README.md
├── apache/
│   └── 000-default.conf          # Apache VirtualHost configured on port 8080 serving DVWA
├── docs/
│   ├── workflow.md               # Detailed request, TLS termination, and inspection lifecycle
│   └── images/                   # Architecture diagram and proof-of-concept screenshots
├── safeline/
│   └── waf_policies.md           # Exported/documented SafeLine WAF security rules
├── scripts/
│   ├── generate_ssl.sh           # OpenSSL self-signed certificate generation script
│   └── setup_lamp_dvwa.sh        # Automated LAMP, MySQL, and DVWA deployment script
└── setup/
    ├── configuration.md          # Port 8080, /etc/hosts, SSL import, and WAF policy setup
    └── installation_guide.md     # VirtualBox networking, LAMP/DVWA, and SafeLine installation
```

---

## 🖼️ Screenshots

### 🔹 SafeLine WAF Dashboard & Telemetry

![SafeLine Dashboard](docs/images/safeline_dashboard.png)

### 🔹 Reverse Proxy & SSL Configuration

![SSL Reverse Proxy](docs/images/ssl_reverse_proxy.png)

### 🔹 SQL Injection Blocked (`403 Access Forbidden`)

![SQL Injection Blocked](docs/images/sqli_blocked.png)

### 🔹 SQL Injection Attack Log Telemetry

![SQL Injection Log](docs/images/sqli_log.png)

### 🔹 HTTP Flood Defense Triggered

![HTTP Flood Blocked](docs/images/http_flood_blocked.png)

### 🔹 HTTP Flood Log Telemetry

![HTTP Flood Log](docs/images/http_flood_log.png)

### 🔹 WAF Authentication Gateway Prompt

![Auth Gateway](docs/images/auth_gateway.png)

### 🔹 Custom IP Deny Rule Hit

![Custom Deny Rule](docs/images/custom_deny_rule.png)

---

## ⚙️ Reverse Proxy & SSL Configuration

Apache is moved from default port `80` to `8080` and pointed directly to `/var/www/html/DVWA` so SafeLine WAF can bind exclusively to `443/HTTPS`:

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

Self-signed certificate generated via OpenSSL:

```bash
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/dvwa/dvwa.key \
  -out /etc/ssl/dvwa/dvwa.crt
```

---

## 🧪 Testing & Validation

### Test 1: SQL Injection Attack & Defense
1. Set DVWA Security Level to **Low**
2. Submit `' OR '1'='1` in the **SQL Injection** module from Kali Linux
3. **With SafeLine Disabled:** Application leaks all user records from the MySQL database
4. **With SafeLine in Balance Mode:** SafeLine immediately returns `403 Access Forbidden` and logs the attack vector, payload, and source IP

### Test 2: HTTP Flood / DoS Mitigation
1. Configure rate limit (`3 requests / 10 seconds` → `5-minute ban`)
2. Send rapid requests from Kali Linux
3. SafeLine blocks the Kali IP for *Access too fast* and records the event under **HTTP Flood Logs**

### Test 3: WAF Auth Gateway & Custom IP Deny
1. Enable **Auth Sign-In** on the `dvwa.local` policy and verify SafeLine prompts for credentials before proxying traffic to DVWA
2. Add a **Custom Deny Rule** matching Kali's IP and verify immediate blocking at the reverse proxy edge

---

## 🚀 Quick Start

1. Follow [**Installation Guide**](setup/installation_guide.md) to configure VirtualBox Bridged networking, install the LAMP stack + DVWA, and deploy SafeLine WAF.
2. Follow [**Configuration Guide**](setup/configuration.md) to move Apache to port `8080`, set up `/etc/hosts`, generate SSL certificates, and onboard `dvwa.local` into SafeLine.
3. Alternatively, run the helper scripts in `scripts/` (`setup_lamp_dvwa.sh` and `generate_ssl.sh`) on your Ubuntu host.

---

## 🔐 Security Considerations

- **Backend Port Isolation:** In production environments, restrict port `8080` via `ufw` to `127.0.0.1` / Docker bridge interfaces only so external attackers cannot bypass the WAF by connecting directly to `:8080`
- **Trusted Certificates:** Replace self-signed certificates with a trusted Certificate Authority (e.g., Let's Encrypt) for public-facing applications
- **Credential Hardening:** Change default DVWA (`admin`/`password`) and MySQL credentials outside isolated lab networks
- **Lab Isolation:** Keep intentionally vulnerable applications like DVWA strictly inside isolated host/VM networks

---

## ⭐ Key Takeaway

This project demonstrates how a reverse-proxy Web Application Firewall provides defense-in-depth for legacy or vulnerable web applications—combining TLS termination, semantic payload inspection, rate limiting, and access control at the edge without modifying application source code.
