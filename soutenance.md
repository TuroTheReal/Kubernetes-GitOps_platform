# Soutenance

PC : `mkdir -p /goinfre/$USER/iot-vagrant` (nouveau poste), `cd vmsetup && vagrant up` puis `ssh IoT` et `cd Kubernetes-GitOps_platform`

## P1
```bash
cd p1 && vagrant up
vagrant ssh artbernaS -c "kubectl get nodes -o wide"
vagrant destroy -f
```

## P2
```bash
cd ../p2 && vagrant up
curl -H "Host: app1.com" 192.168.56.110
curl -H "Host: app2.com" 192.168.56.110
curl 192.168.56.110
vagrant destroy -f
```

## P3
```bash
cd ../p3 && bash scripts/install.sh
kubectl port-forward svc/argocd-server -n argocd 8080:443 --address 0.0.0.0   # 2e terminal
```
- Argo : https://localhost:8080 (admin)
- App : http://localhost:8888
- PC : v1 -> v2 dans deployment.yaml, `git push origin main`

```bash
k3d cluster delete iot
```

## Bonus
```bash
cd ../bonus && bash scripts/install.sh
kubectl port-forward svc/argocd-server -n argocd 8080:443 --address 0.0.0.0   # 2e terminal
```
- GitLab : http://gitlab.127.0.0.1.nip.io:8081 (root)
- Argo : https://localhost:8080 (admin)
- App : http://localhost:8888
- PC : v1 -> v2 dans deployment.yaml, `git push gitlab main`

```bash
k3d cluster delete iot
```
