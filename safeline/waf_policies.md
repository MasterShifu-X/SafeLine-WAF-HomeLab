### `safeline/waf_policies.md`
```markdown
# 🛡️ SafeLine WAF Policy Configuration

Summary of defensive rules configured and validated in SafeLine WAF (`https://192.168.1.13:9443`).

---

## 1. Semantic Attack Detection
- **Module:** `Protections → Detection Mode`
- **SQL Injection:** `Balance Mode` (blocks tautology/union payloads such as `' OR '1'='1` while minimizing false positives)
- **XSS / Code Injection:** `Balance Mode`

## 2. HTTP Flood (Rate Limiting)
- **Module:** `HTTP Flood → Access Limiting`
- **Rule:** Maximum `3 requests` per `10 seconds` per source IP
- **Action:** `Block` for `5 minutes`

## 3. Authentication Gateway
- **Module:** `Applications → dvwa.local → Auth`
- **Method:** Username & Password verification at the WAF edge
- **Scope:** Enforced for requests originating from the Kali Linux VM IP prior to proxying to DVWA

## 4. Custom IP Deny Rule
- **Module:** `Protections → Custom Rules`
- **Match Condition:** `Source IP == <Kali-VM-IP>`
- **Action:** Immediate `Deny` (`403 Forbidden`)
