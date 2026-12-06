# Linux Hardening & Docker Toolkit

[![Ubuntu](https://img.shields.io/badge/Ubuntu-baseline-E95420?logo=ubuntu&logoColor=white)](https://ubuntu.com/)
[![Docker](https://img.shields.io/badge/Docker-multi--stage-2496ED?logo=docker&logoColor=white)](https://www.docker.com/)
[![Bash](https://img.shields.io/badge/Bash-automation-4EAA25?logo=gnubash&logoColor=white)](https://www.gnu.org/software/bash/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

Conservative examples for Ubuntu host baselining and a small containerized static site. Review the script and confirm console access, SSH keys, firewall policy, and change windows before applying it to a remote host.

## Architecture

```mermaid
flowchart LR
    OPERATOR[Operator Review] --> SCRIPT[Ubuntu Baseline Script]
    SCRIPT --> FIREWALL[UFW and OpenSSH]
    SCRIPT --> SERVICES[Fail2ban and Updates]
    SOURCE[Static Site Source] --> BUILD[Build Stage]
    BUILD --> IMAGE[Unprivileged Nginx Runtime]
    IMAGE --> COMPOSE[Docker Compose]
    COMPOSE --> HEALTH[HTTP Health Check]
```

## Layout

```text
.
├── Dockerfile
├── docker-compose.yml
├── hardening
│   └── ubuntu-baseline.sh
├── nginx
│   └── default.conf
└── site
    └── index.html
```

## Quick start

Run the host script only after reviewing it locally:

```bash
chmod +x hardening/ubuntu-baseline.sh
sudo APPLY_HARDENING=1 hardening/ubuntu-baseline.sh
```

It preserves SSH password authentication by default. To turn it off, ensure a non-root administrator has a working `authorized_keys` entry and console/recovery access, then explicitly set `DISABLE_SSH_PASSWORD_AUTH=1`.

Build and run the local web example:

```bash
docker compose up --build -d
curl --fail http://localhost:8080/
docker compose down
```

## Host script scope

- Targets Ubuntu and requires root for package, firewall, and service changes.
- Installs UFW, Fail2ban, and unattended-upgrades; allows OpenSSH before enabling UFW.
- Writes a validated SSH drop-in, then reloads the SSH service.
- Does not change SSH password authentication unless explicitly opted in and a non-root authorized key exists.
- Run in a maintenance window; validate access from a second session before closing the current one.

## Container standards

The example uses a separate staging and unprivileged Nginx runtime stage, a read-only container filesystem with writable tmpfs paths, dropped Linux capabilities, and a health check. Pin base images to reviewed digests for production deployments.
