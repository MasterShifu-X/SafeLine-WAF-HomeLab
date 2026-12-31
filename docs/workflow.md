# 🔄 Workflow Explanation

This document explains how traffic flows through the **SafeLine WAF Home Lab** from client/attacker request to inspection, blocking, or backend delivery.

---

## 🧠 Overview

The architecture places **SafeLine WAF** as a reverse proxy in front of an intentionally vulnerable web application (**DVWA**):

- **Attacker Machine:** Kali Linux VM (VirtualBox Bridged Adapter)
- **Edge Security Layer:** SafeLine WAF (`443/HTTPS`, Management UI on `9443`)
- **Backend Application:** Apache2 + PHP (`8080/HTTP`) + MySQL (`3306`)

---

## 📊 Step 1: DNS Resolution (`/etc/hosts`)

When Kali Linux requests `https://dvwa.local`, the OS resolves the domain locally via `/etc/hosts` to the Ubuntu host IP (`192.168.1.13`) without needing an external DNS server.

---

## 🔒 Step 2: TLS Termination (SafeLine Tengine)

1. Kali Linux initiates an HTTPS connection to `192.168.1.13:443`.
2. `safeline-tengine` terminates TLS using the imported self-signed X.509 certificate (`/etc/ssl/dvwa/dvwa.crt`).
3. Plain HTTP port `80` is disabled on the application listener so all external traffic must use encrypted HTTPS.

---

## 🔍 Step 3: Multi-Layer WAF Inspection

Before forwarding any request to Apache, SafeLine evaluates policies in sequence:

1. **Custom IP Deny Rules:** Drops traffic immediately if the source IP matches a blocked attacker IP.
2. **HTTP Flood Defense:** Tracks request frequency per IP (`3 requests / 10 seconds`) and bans abusive sources for `5 minutes`.
3. **Authentication Gateway:** Prompts unauthenticated source IPs for WAF-level credentials before exposing the application.
4. **Semantic Attack Detection (`safeline-detector`):** Parses HTTP headers, query parameters, and POST bodies to detect SQL Injection, XSS, Command Injection, and path traversal payloads.

---

## 🚨 Step 4: Policy Enforcement Decision

### Path A: Malicious Request Detected
- SafeLine blocks the connection at the reverse proxy layer and returns **`403 Access Forbidden`**.
- The malicious payload never reaches Apache or MySQL.
- Telemetry (source IP, attack type, matched payload, timestamp) is logged in PostgreSQL (`safeline-pg`) and displayed in the SafeLine console.

### Path B: Legitimate Request Approved
- SafeLine proxies the sanitized HTTP request internally to `http://192.168.1.13:8080`.
- Apache executes DVWA PHP scripts, queries MySQL, and returns the response back through SafeLine to the client.

---

## 🔄 Complete Request Flow Summary

```text
Kali Linux Request ([https://dvwa.local](https://dvwa.local))
→ Local /etc/hosts Resolution (192.168.1.13)
→ SafeLine WAF (Port 443 TLS Termination)
    → Custom IP Deny Check
    → HTTP Flood Rate-Limit Check
    → Auth Gateway Check
    → Semantic Payload Inspection (SQLi / XSS)
        ├── Malicious → 403 Forbidden + Log Event
        └── Clean     → Proxy to Apache ([http://192.168.1.13:8080](http://192.168.1.13:8080)) → DVWA / MySQL
