#  Vibe-Guard CI/CD — Automated DevSecOps & Self-Healing Deployment Pipeline

[![DevSecOps Self-Healing Pipeline](https://github.com/Vaibhav01web/vibe-guard-cicd/actions/workflows/devsecops.yml/badge.svg)](https://github.com/Vaibhav01web/vibe-guard-cicd/actions/workflows/devsecops.yml)
![Python](https://img.shields.io/badge/Python-3.12-blue?logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-0.135+-009688?logo=fastapi&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Hardened%20Non--Root-2496ED?logo=docker&logoColor=white)
![Security](https://img.shields.io/badge/DevSecOps-Gitleaks%20%7C%20Semgrep%20%7C%20Trivy-red)

**Vibe-Guard CI/CD** is an automated **DevSecOps and self-healing deployment pipeline** built to protect applications—especially fast-prototyped or AI-generated ("vibe-coded") apps—from shipping with leaked secrets, OWASP Top 10 vulnerabilities, compromised dependencies, or runtime crashes.

Every `push` or `pull_request` to `main` is automatically audited across **5 pre-deployment security and quality gates** before a hardened container image is published to GitHub Container Registry (`ghcr.io`), followed by a **zero-downtime health-verified rollout** with automatic rollback and Discord alerting.

---

##  System Architecture

```text
  Developer Push / PR (main)
              │
              ▼
┌───────────────────────────────────────────────────────────┐
│              JOB 1: Security & Quality Gates              │
│  [1] Gitleaks   ──► Full Git history secret detection     │
│  [2] Semgrep    ──► SAST & OWASP Top 10 static analysis   │
│  [3] pip-audit  ──► Python dependency CVE audit           │
│  [4] Pytest     ──► Automated functional & API tests      │
└─────────────────────────────┬─────────────────────────────┘
                              │ (Blocks build if any gate fails)
                              ▼
┌────────────────────────────────────────────────────────────────┐
│            JOB 2: Hardened Build, Scan & Push                  │
│  • Build non-root Debian-patched Docker image                  │
│  [5] Trivy      ──► OS & library CRITICAL/HIGH CVE scan        │
│  • Push verified image to ghcr.io/vaibhav01web/vibe-guard-cicd │
└─────────────────────────────┬──────────────────────────────────┘
                              │
                              ▼
┌───────────────────────────────────────────────────────────┐
│          STAGE 3: Self-Healing Runtime Deployer           │
│  1. Snapshot running container as :stable-backup          │
│  2. Swap in new container image                           │
│  3. Poll /health endpoint (5 retries × 3s interval)       │
│     ├─ HTTP 200 ──► Mark healthy & notify Discord         │
│     └─ Failure  ──► Auto-rollback to :stable-backup       │
└───────────────────────────────────────────────────────────┘
```

---

##  Automated Security Benchmarks (The 5 Gates)

| Gate | Tool | Security Layer | What It Blocks |
| :--- | :--- | :--- | :--- |
| **Gate 1** | **Gitleaks** | Secret Scanning | Hardcoded API keys, database credentials, and tokens across full commit history (`fetch-depth: 0`). |
| **Gate 2** | **Semgrep** | SAST (`p/owasp-top-ten`, `p/security-audit`) | SQL injection, unsafe `eval()`, weak cryptography, and insecure endpoint patterns. |
| **Gate 3** | **pip-audit** | Software Composition Analysis (SCA) | Vulnerable or outdated third-party Python packages against the PyPA Advisory Database. |
| **Gate 4** | **Pytest** | Functional Verification | Broken API routes or regressions in `/health` and core endpoints. |
| **Gate 5** | **Trivy** | Container & OS CVE Scan | `CRITICAL` and `HIGH` vulnerabilities in base OS libraries (`glibc`, `openssl`, `zstd`) and Python packages before registry push. |

### Container Hardening (`Dockerfile`)
* **OS-Level Patching:** Executes `apt-get update && apt-get upgrade -y` during image build to remediate upstream Debian base image CVEs.
* **Least-Privilege Execution:** Creates a dedicated non-root user (`appuser`, UID `1000`) and switches via `USER appuser` before starting Uvicorn.

---

##  Project Structure

```text
vibe-guard-cicd/
├── app/
│   ├── main.py              # FastAPI service with /health & crash-simulation toggle
│   ├── test_main.py         # Pytest unit test suite
│   └── requirements.txt     # CVE-audited Python dependencies
├── scripts/
│   └── deploy.sh            # Self-healing deployment, health check, rollback & Discord alerts
├── .github/
│   └── workflows/
│       └── devsecops.yml    # GitHub Actions 5-gate DevSecOps workflow
├── Dockerfile               # Hardened non-root production container
└── README.md
```

---

##  Getting Started & Local Verification

### 1. Clone the Repository
```bash
git clone https://github.com/Vaibhav01web/vibe-guard-cicd.git
cd vibe-guard-cicd
```

### 2. Build & Deploy a Healthy Release (`v1`)
```bash
docker build -t vibe-guard-api:v1 .
./scripts/deploy.sh vibe-guard-api:v1
curl http://localhost:8000/
```
**Output:**
```json
{"service":"vibe-guard-api","version":"1.0.0","status":"online"}
```

### 3. Simulate a Broken Release & Test Auto-Rollback
Package a broken container image where `/health` fails (`SIMULATE_CRASH=true`) and deploy it:
```bash
docker run --name temp-broken -e SIMULATE_CRASH=true vibe-guard-api:v1 echo "prep" >/dev/null
docker commit temp-broken vibe-guard-api:v2-broken
docker rm temp-broken

./scripts/deploy.sh vibe-guard-api:v2-broken
```
`deploy.sh` detects 5 consecutive `/health` failures, tears down `v2-broken`, automatically restores `vibe-guard-api:stable-backup`, and fires an alert if a Discord webhook URL is passed as the second argument (`./scripts/deploy.sh <image> <discord_webhook_url>`).

---

##  Tech Stack

* **Application:** Python 3.12, FastAPI, Uvicorn, Pytest, HTTPX
* **CI/CD & Registry:** GitHub Actions, Docker, GitHub Container Registry (GHCR)
* **Security Tooling:** Gitleaks, Semgrep, `pip-audit`, Aqua Trivy
* **Runtime & Alerting:** Bash, `curl`, Docker Engine, Discord Webhooks

---

##  Author

**Vaibhav Kumar Singh**  
* GitHub: [@Vaibhav01web](https://github.com/Vaibhav01web)
* LinkedIn: [vaibhav-kumar-singh-5272aa310](https://www.linkedin.com/in/vaibhav-kumar-singh-5272aa310)