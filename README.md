# XNET RadSec Proxy

A small, hardened Docker deployment of [radsecproxy](https://radsecproxy.github.io/)
that bridges plain **RADIUS over UDP** from your on-prem WiFi gear to the
**XNET AAA core** over **RadSec (RADIUS-over-TLS, RFC 6614)**.

```
   ┌──────────────┐   UDP 1812/1813    ┌──────────────────┐   TLS 2083    ┌──────────────────────┐
   │  WiFi APs /  │ ─────────────────▶ │  radsec-proxy    │ ────────────▶ │  XNET AAA core       │
   │  Controllers │      (private)     │  (this host)     │   (Internet)  │  radsec.wifi.xnet... │
   └──────────────┘                    └──────────────────┘               └──────────────────────┘
```

By default RADIUS travels in cleartext over UDP. Pointing your APs at a
local RadSecProxy keeps the cleartext segment inside your private network
and upgrades the link to the XNET core to TLS.

---

## Requirements

- A Linux host with **Docker Engine ≥ 20.10** and **Docker Compose v2**.
- The host sits on a **private network** with an IP reachable from your APs.
- Network policies (firewall / security group / iptables) that allow:
  - **inbound** UDP `1812` and `1813` **only from your APs**;
  - **outbound** TCP `2083` to the public Internet.
- A modest footprint is enough for typical deployments — 1 vCPU / 512 MB
  RAM handles thousands of authentications per minute. Scale up with
  traffic.

---

## Deployment

### 1. Clone the repository

```bash
git clone https://github.com/xnetmobile/radsec-proxy.git
cd radsec-proxy
```

### 2. Install your XNET certificates

Place the credentials issued by XNET into `./certs/`:

| File       | Purpose                              |
| ---------- | ------------------------------------ |
| `ca.pem`   | XNET root CA certificate             |
| `cert.pem` | Your deployment certificate          |
| `key.pem`  | Private key for `cert.pem`           |

The container runs as UID/GID `10001`, so make the certs readable by it:

```bash
sudo chown -R 10001:10001 certs/
sudo chmod 0640 certs/*.pem
```

> The `.gitignore` in this repo already excludes `certs/*` so these
> files cannot accidentally be committed.

### 3. Configure clients and shared secret

Open `radsecproxy.conf` and edit the `client 'local-nas'` block:

- Tighten `host` from `0.0.0.0/0` to the actual CIDR of your APs.
- Replace the placeholder `secret 'changeme'` with a strong shared secret
  (the same value must be configured on each AP).

> The shared secret here only protects the **local UDP segment** between                                                            
> your APs and this proxy. Authentication to the **XNET endpoint** is                                                               
> done with the per-peer X.509 certificate from section 2 — every peer                                                              
> connecting to XNET (whether it's a radsec-proxy like this one or an AP                                                            
> controller) gets its own. Contact XNET support to have one issued.

### 4. Start the proxy

```bash
docker compose up -d
```

Check status and logs:

```bash
docker compose ps
docker compose logs -f xnet-radsec-proxy
```

To stop:

```bash
docker compose down
```

---

## Troubleshooting

| Symptom                                | What to check                                                              |
| -------------------------------------- | -------------------------------------------------------------------------- |
| `TLS handshake failed` in logs         | Wrong / expired certs in `./certs/`; check ownership and `chmod`.          |
| Container restarts in a loop           | `docker compose logs xnet-radsec-proxy` — usually a config syntax error.         |
| No traffic reaches the proxy           | Firewall on host; confirm `udp/1812-1813` is open from the AP subnet.      |
| Outbound TLS fails                     | Egress rule missing for `tcp/2083` to `radsec.wifi.xnetmobile.com`.        |

---

## License

Released under the [MIT License](./LICENSE) — you are free to use, modify,
and redistribute this project, including for commercial purposes.
