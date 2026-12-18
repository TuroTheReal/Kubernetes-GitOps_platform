# kubernetes-gitops-lab

<p align="center">
  <img src="https://img.shields.io/badge/Status-Complete-brightgreen.svg"/>
  <img src="https://img.shields.io/badge/Updated-2026--12-blue.svg"/>
  <img src="https://img.shields.io/badge/Language-Shell%20%7C%20YAML-blue.svg"/>
</p>

<p align="center">
  <i>Kubernetes lab in four steps, from a multi-node K3s cluster to a pull-based GitOps workflow with Argo CD and a self-hosted GitLab.</i>
</p>

---

## 📑 Table of Contents

- [📌 About](#-about)
- [🏗️ Architecture](#️-architecture)
- [⚠️ Constraints & Limitations](#️-constraints--limitations)
- [📁 Project Structure](#-project-structure)
- [✅ Prerequisites](#-prerequisites)
- [🚀 Quick Start](#-quick-start)
- [📖 Usage](#-usage)
- [🔧 Troubleshooting](#-troubleshooting)

---

## 📌 About

Each step builds one layer of a Kubernetes platform and runs from a single command: a two-node K3s cluster provisioned with Vagrant, host-based HTTP routing with an Ingress, continuous delivery with Argo CD reconciling the cluster from Git, then the same GitOps loop pulling from a GitLab instance running inside the cluster.

The application manifests live in a separate repository, [kubernetes-gitops-lab-config](https://github.com/TuroTheReal/kubernetes-gitops-lab-config), following the Argo CD recommendation to [separate config from source code](https://argo-cd.readthedocs.io/en/stable/user-guide/best_practices/#separating-config-vs-source-code-repositories).

Started as the 42 school *Inception-of-Things* project.

### Tech Stack

| Component | Technology |
|-----------|------------|
| VM provisioning | Vagrant (VirtualBox or libvirt/KVM) |
| Kubernetes | K3s (VMs), K3d (K3s in Docker) |
| Ingress | Traefik (bundled with K3s) |
| GitOps | Argo CD (automated sync, prune, self-heal) |
| Git hosting | GitHub, then self-hosted GitLab CE |

### Features

- **01** Two-node K3s cluster (server + agent) joined by token over a private network
- **02** Three apps behind one Ingress, routed by `Host` header, with a catch-all default
- **03** Argo CD deploys the config repo: a `git push` is the only deployment step
- **04** GitLab runs in the cluster and becomes Argo CD's source of truth
- Idempotent install scripts: safe to re-run

---

## 🏗️ Architecture

### 01 / 02: K3s on VMs

```
192.168.56.0/24 (private network)
├── k3s-server  192.168.56.110   control plane + Traefik
│     02: Ingress app1.com -> app1 | app2.com -> app2 (3 replicas) | default -> app3
└── k3s-agent   192.168.56.111   worker (01 only)
```

### 03 / 04: GitOps on K3d

```mermaid
graph LR
    Dev[git push] --> GH[GitHub<br/>kubernetes-gitops-lab-config]
    Dev -.04.-> GL[GitLab<br/>namespace gitlab]
    GH -.import.-> GL
    subgraph K3d cluster gitops-lab
        Argo[Argo CD<br/>namespace argocd] -->|pull, compare, apply| App[app<br/>namespace dev]
        GL
    end
    GH -->|03| Argo
    GL -->|04| Argo
```

Argo CD pulls from Git: no CI system holds cluster credentials, and any manual change in the cluster is reverted (`selfHeal`).

---

## ⚠️ Constraints & Limitations

| Constraint | Impact |
|------------|--------|
| Lab only | Initial admin passwords, no TLS on GitLab, unpinned installers and some `latest` images |
| GitLab CE | Needs about 4 GB RAM; first start takes 3 to 5 minutes |
| No nested virtualization on the host | Run 01 / 02 inside the host VM from `vmsetup/` (QEMU + libvirt) |

---

## 📁 Project Structure

```
kubernetes-gitops-lab/
├── 01-k3s-multinode/
│   ├── Vagrantfile                 # k3s-server + k3s-agent VMs
│   └── scripts/                    # server.sh, agent.sh (K3s install + join)
├── 02-ingress-routing/
│   ├── Vagrantfile                 # single k3s-server VM
│   ├── confs/                      # app1-3 Deployments + Services, Ingress
│   └── scripts/server.sh           # K3s install + kubectl apply
├── 03-argocd-gitops/
│   ├── confs/application.yaml      # Argo CD Application -> GitHub config repo
│   └── scripts/install.sh          # Docker, kubectl, K3d, Argo CD
├── 04-selfhosted-gitlab/
│   ├── confs/gitlab.yaml           # GitLab CE (PVC, Deployment, Service, Ingress)
│   ├── confs/application.yaml      # Argo CD Application -> in-cluster GitLab
│   └── scripts/install.sh          # 03 + GitLab + project import
├── vmsetup/                        # optional QEMU host VM that runs everything
└── README.md
```

---

## ✅ Prerequisites

| Requirement | Used by | Notes |
|-------------|---------|-------|
| Vagrant + VirtualBox (or libvirt) | 01, 02, vmsetup | [Vagrant install](https://developer.hashicorp.com/vagrant/install) |
| Linux host with sudo | 03, 04 | Scripts install Docker, kubectl and K3d if missing |
| 8 GB RAM free | 04 | GitLab is the heavy part |

---

## 🚀 Quick Start

```bash
git clone https://github.com/TuroTheReal/kubernetes-gitops-lab.git
cd kubernetes-gitops-lab/03-argocd-gitops
bash scripts/install.sh
```

### Optional: host VM

Runs the whole lab in one QEMU VM (useful when the host cannot nest VirtualBox). It forwards ports 8888 (app), 8080 (Argo CD) and 8081 (GitLab) to the PC.

```bash
cd vmsetup && vagrant up
ssh gitops-lab            # SSH alias for 127.0.0.1:2222, user vagrant
cd kubernetes-gitops-lab
```

---

## 📖 Usage

### 01: multi-node K3s

```bash
cd 01-k3s-multinode && vagrant up
vagrant ssh k3s-server -c "kubectl get nodes -o wide"   # 2 nodes Ready
vagrant destroy -f
```

### 02: Ingress routing

```bash
cd 02-ingress-routing && vagrant up
curl -H "Host: app1.com" 192.168.56.110   # app1
curl -H "Host: app2.com" 192.168.56.110   # app2 (3 replicas)
curl 192.168.56.110                       # app3 (default)
vagrant destroy -f
```

### 03: Argo CD from GitHub

```bash
cd 03-argocd-gitops && bash scripts/install.sh   # prints the Argo CD admin password
kubectl port-forward svc/argocd-server -n argocd 8080:443 --address 0.0.0.0   # second terminal
```

- Argo CD UI: https://localhost:8080 (user `admin`)
- App: `curl http://localhost:8888`
- Deploy: change the image tag `v1` -> `v2` in `deployment.yaml` of the config repo, `git push`, watch Argo CD sync

### 04: Argo CD from self-hosted GitLab

```bash
cd 04-selfhosted-gitlab && bash scripts/install.sh   # prints GitLab and Argo CD passwords
kubectl port-forward svc/argocd-server -n argocd 8080:443 --address 0.0.0.0
```

- GitLab: http://gitlab.127.0.0.1.nip.io:8081 (user `root`)
- Deploy: same change, pushed to the `gitlab` remote. Passwordless push setup is at the end of [install.sh](04-selfhosted-gitlab/scripts/install.sh).

### About `port-forward --address 0.0.0.0`

`kubectl port-forward` listens on `127.0.0.1` by default. `--address 0.0.0.0` makes the Argo CD UI reachable through the host VM's forwarded port, but also from **every interface** of the machine. On a machine with a public IP, drop the flag and use an SSH tunnel instead:

```bash
ssh -L 8080:localhost:8080 <host>
```

### Cleanup

```bash
k3d cluster delete gitops-lab
```

---

## 🔧 Troubleshooting

<details>
<summary><strong>Argo CD app stays OutOfSync after a push</strong></summary>

Argo CD polls Git periodically (a few minutes by default). Force it with **Refresh** in the UI, or:

```bash
kubectl -n argocd patch application app --type merge -p '{"metadata":{"annotations":{"argocd.argoproj.io/refresh":"hard"}}}'
```
</details>

<details>
<summary><strong>VMs from 01 / 02 cannot resolve DNS</strong></summary>

`generic/*` libvirt boxes hardcode `DNS=4.2.2.1`, blocked on some networks. The `dns` provisioner in each Vagrantfile switches to the network's DNS; re-run it with `vagrant provision --provision-with dns`.
</details>

<details>
<summary><strong>Ghost VirtualBox VMs after a crash</strong></summary>

```bash
bash vmsetup/clean.sh
```
</details>

### Debug

```bash
kubectl get pods -A                          # Traefik, Argo CD, GitLab health
kubectl -n argocd get applications           # sync and health status
journalctl -u k3s                            # K3s server logs (01 / 02, inside the VM)
```

---

**Last Updated**: 2026-12-18
**License**: MIT
