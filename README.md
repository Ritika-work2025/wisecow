# Wisecow on Kubernetes

Wisecow is a small web server. Each time you open the page, a cow shows a random quote.

The original app is by [nyrahul](https://github.com/nyrahul/wisecow). In this repository I added:

- a Dockerfile
- Kubernetes files with HTTPS
- a CI/CD pipeline
- two health scripts:
  1. **System health script:** checks CPU, memory, disk and processes.
  2. **Application health script:** checks if the app is up or down.

![Wisecow in the browser](screenshots/app.png)

## Files

| File | What it does |
| --- | --- |
| `wisecow.sh` | The original app. It listens on port 4499. |
| `Dockerfile` | Builds the app image on Ubuntu 22.04. |
| `k8s/deployment.yaml` | Runs 2 copies (pods) of the app. |
| `k8s/service.yaml` | Gives the pods one address inside the cluster (port 80 to 4499). |
| `k8s/ingress.yaml` | Opens the app at `https://wisecow.localhost`. |
| `.github/workflows/ci-cd.yaml` | Builds the image and deploys it on each push to `main`. |
| `scripts/system_health.sh` | Checks CPU, memory, disk and processes. |
| `scripts/app_health.sh` | Checks if the app is up or down. |

## Run with Docker

```bash
docker build -t wisecow .
docker run -d --name wisecow -p 4499:4499 wisecow
```

Open http://localhost:4499

## Run on Kubernetes with HTTPS

You need Docker Desktop with Kubernetes turned on, `kubectl` and Helm.

**1. Install Traefik.** It receives the HTTPS traffic and sends it to the app.

```bash
helm repo add traefik https://traefik.github.io/charts
helm install traefik traefik/traefik --namespace traefik --create-namespace
```

**2. Create a self-signed certificate.** It is kept outside this repository, because the private key must not be on GitHub.

```bash
mkdir -p ~/wisecow-tls
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout ~/wisecow-tls/tls.key -out ~/wisecow-tls/tls.crt \
  -subj "/CN=wisecow.localhost" \
  -addext "subjectAltName=DNS:wisecow.localhost"
```

**3. Save the certificate in Kubernetes as a secret.**

```bash
kubectl create secret tls wisecow-tls \
  --cert="$HOME/wisecow-tls/tls.crt" --key="$HOME/wisecow-tls/tls.key"
```

**4. Deploy the app.**

```bash
kubectl apply -f k8s/
kubectl get pods
```

![Two pods running](screenshots/pods.png)

Open https://wisecow.localhost

The browser shows "Not Secure" because the certificate is self-signed. The traffic is still encrypted. A public site would use a certificate from a trusted authority, such as Let's Encrypt.

![Wisecow over HTTPS](screenshots/https.png)

## CI/CD

Each push to `main` starts two jobs:

1. **build** builds the image for amd64 and arm64, and pushes it to GitHub Container Registry as `ghcr.io/ritika-work2025/wisecow`.
2. **deploy** applies the files in `k8s/`, updates the app to the new image and waits until the new pods are ready.

The cluster is on my laptop, so GitHub cannot reach it directly. The deploy job uses a self-hosted runner on the laptop. The runner is not always online, because this repository is public and a runner that is always on would be a security risk. When it is offline, the deploy job waits in the queue.

![Pipeline runs passed](screenshots/cicd.png)

## Health scripts

These are two separate scripts. They are not part of the CI/CD pipeline. You run them by hand.

### 1. System health script

File: `scripts/system_health.sh`

It prints `OK` or `ALERT` for CPU, memory, disk and number of processes, and saves the result in `system_health.log`. The limits are 80% for CPU, memory and disk, and 300 for processes.

This script needs Linux:

```bash
bash scripts/system_health.sh
```

On a Mac, run it in an Ubuntu container. `PROC_LIMIT=0` sets the process limit to 0, so you can see an alert:

```bash
docker run --rm -e PROC_LIMIT=0 -v "$PWD/scripts:/scripts" ubuntu:22.04 bash /scripts/system_health.sh
```

![System health script with an alert](screenshots/system-health.png)

### 2. Application health script

File: `scripts/app_health.sh`

It reads the HTTP status code. 200 to 399 means `UP`. Anything else, or no answer, means `DOWN`.

```bash
bash scripts/app_health.sh                         # checks https://wisecow.localhost
bash scripts/app_health.sh http://localhost:9999   # nothing runs here, so it shows DOWN
```

![App health script showing UP and DOWN](screenshots/app-health.png)
