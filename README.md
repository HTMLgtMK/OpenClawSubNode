# OpenClaw Sub-Node

This repository contains the Docker configuration for deploying an OpenClaw sub-node.

## Prerequisites

- Docker Engine (version 20.10 or later)
- Docker Compose (version 2.0 or later)
- Docker BuildKit enabled
- An `.env` file with the required environment variables (copy from `.env.example`)

## Enabling Docker BuildKit

Docker BuildKit provides improved performance, security, and usability for building Docker images. Follow the instructions below to enable BuildKit:

### Method 1: Enable BuildKit for Current Session

Set the DOCKER_BUILDKIT environment variable before running docker compose commands:

```bash
DOCKER_BUILDKIT=1 docker compose -f docker-compose.subnode.yaml up -d --build
```

### Method 2: Enable BuildKit Permanently

Create or edit the Docker daemon configuration file:

```bash
sudo nano /etc/docker/daemon.json
```

Add the following content to enable BuildKit by default:

```json
{
  "features": {
    "buildkit": true
  }
}
```

Then restart the Docker service:

```bash
sudo systemctl restart docker
```

### Method 3: Using Environment Variable in Shell

Add the following line to your shell profile (`~/.bashrc`, `~/.zshrc`, etc.) to enable BuildKit for all sessions:

```bash
export DOCKER_BUILDKIT=1
```

Then reload your shell configuration:

```bash
source ~/.bashrc  # or source ~/.zshrc
```

## Setup

1. Copy the example environment file:
   ```bash
   cp .env.example .env
   ```

2. Modify the `.env` file with your specific configuration values.

## Docker Compose Commands

### Deploy/Start Services

To deploy and start all services in detached mode:
```bash
docker compose -f docker-compose.subnode.yaml up -d
```

### Stop Services

To stop all running services:
```bash
docker compose -f docker-compose.subnode.yaml down
```

### View Logs

To view logs from all services:
```bash
docker compose -f docker-compose.subnode.yaml logs
```

To follow logs in real-time:
```bash
docker compose -f docker-compose.subnode.yaml logs -f
```

To view logs from a specific service:
```bash
docker compose -f docker-compose.subnode.yaml logs <service-name>
```

### Execute Commands in Running Containers

To execute a command in a running container:
```bash
docker compose -f docker-compose.subnode.yaml exec <service-name> <command>
```

For example, to get a shell in the subnode container:
```bash
docker compose -f docker-compose.subnode.yaml exec subnode sh
```

### Check Service Status

To see the status of all services:
```bash
docker compose -f docker-compose.subnode.yaml ps
```

### Restart Specific Service

To restart a specific service:
```bash
docker compose -f docker-compose.subnode.yaml restart <service-name>
```

### Build and Deploy Updated Images

To rebuild images and deploy:
```bash
docker compose -f docker-compose.subnode.yaml up -d --build
```

## Additional Notes

- The `docker-compose.subnode.yaml` file defines the services for the OpenClaw sub-node
- The `.env` file contains environment variables that are used by the services
- The `openclaw-ssh.pem` file is used for SSH authentication with the parent gateway
- The `openclaw.subnode.json` file appears to contain configuration for the sub-node