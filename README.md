# World Cup Vulnerable Lab

[![Angular](https://img.shields.io/badge/Angular-v22-dd0031?logo=angular)](https://angular.dev/)
[![Node.js](https://img.shields.io/badge/Node.js-v20-339933?logo=node.js)](https://nodejs.org/)
[![Express](https://img.shields.io/badge/Express-v4-000000?logo=express)](https://expressjs.com/)
[![TypeORM](https://img.shields.io/badge/TypeORM-MySQL-fe5144)](https://typeorm.io/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-MicroK8s-326ce5?logo=kubernetes)](https://microk8s.io/)

A full-stack web application built to demonstrate modern web architecture, local Kubernetes deployment, security vulnerability mechanics, and defensive container/RBAC mitigations.

---

## 📌 Project Overview

This repository serves a dual purpose:
1. **Full-Stack Application & Local K8s Deployment**: A production-grade World Cup tracker app (Angular frontend + Express/TypeScript backend + MySQL database) containerized and orchestrated locally via **MicroK8s in WSL**.
2. **Security Vulnerability & Remediation Showcase**: An educational security lab showcasing real-world attack vectors (RCE, SQL Injection, Stored XSS), container-to-host privilege escalation in Kubernetes, root-cause source code analysis, and defensive remediations.

---

## 📑 Security Writeup & Exploitation Walkthrough

For a complete step-by-step breakdown of the vulnerabilities, discovery methodologies, exploit chains, Kubernetes privilege escalation, and code-level fixes, read the full writeup:

👉 **[Read the Full Security Writeup (WRITEUP.md)](./WRITEUP.md)**

### Key Vulnerabilities Covered:
- **Remote Code Execution (RCE)** via unvalidated health diagnostic parameter + reverse shell + **Kubernetes Pod-to-Host Privilege Escalation**.
- **Time-Based Blind SQL Injection (SQLi)** via unsanitized `ORDER BY` clause + automated database dumping using `sqlmap`.
- **Stored Cross-Site Scripting (XSS)** via Angular `DomSanitizer` trust bypass + data exfiltration to an attacker-controlled HTTP server.

---

## 🛠️ Architecture & Technology Stack

- **Frontend**: Angular (v22), Reactive Signals, Vanilla CSS + Tailwind, RxJS.
- **Backend**: Node.js, Express, TypeScript (Strict Mode), Zod validation, TypeORM, Pino logging.
- **Database**: MySQL 8.
- **Orchestration**: MicroK8s (WSL local cluster), Ingress Controller, Docker.

---

## 🚀 Deployment Instructions (MicroK8s local in WSL)

### 1. Build Docker Images
From the `app/` directory in WSL:
```bash
docker build -t world-cup-backend:latest -f backend/Dockerfile backend
docker build -t world-cup-front:latest -f front/Dockerfile front
```

### 2. Import Images to MicroK8s
```bash
docker save world-cup-backend:latest | microk8s ctr images import -
docker save world-cup-front:latest | microk8s ctr images import -
```

### 3. Deploy Kubernetes Manifests
```bash
kubectl apply -f k8s/
```

### 4. Database Seeding (Job)
To populate the database with initial tournament data:
```bash
kubectl apply -f k8s/db-seed-job.yaml
```

### 5. Local DNS Resolution
Add the hostname mapping in Windows (`C:\Windows\System32\drivers\etc\hosts`) or WSL `/etc/hosts`:
```
127.0.0.1 world-cup-tracker
```

Access the app at:
- **Frontend**: `http://world-cup-tracker`
- **Backend API**: `http://world-cup-tracker/api`

---

## 📁 Repository Layout

```
.
├── app/
│   ├── backend/        # Node.js + Express TypeScript API
│   ├── front/          # Angular v22 Single Page Application
│   └── docker-compose.yml
├── docs/
│   └── images/         # Writeup screenshots & diagrams
├── k8s/                # Kubernetes Deployment, Service & Ingress manifests
├── README.md           # Project documentation & deployment guide
└── WRITEUP.md          # Comprehensive Security Writeup & Remediation Guide
```
