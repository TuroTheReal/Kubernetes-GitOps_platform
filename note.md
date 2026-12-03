# Notes — Inception-of-Things (IoT)

> Fiche de concepts du projet. A remplir au fil de l'apprentissage, puis a extraire vers le vault.

## Definitions cles

**Ops (operations)** : l'exploitation / administration systeme. Installer, configurer, faire tourner et maintenir l'infra (paquets, VMs, reseau, SSH, scripts). Par opposition au dev (code applicatif) et au conceptuel. DevOps = trait d'union Dev + Ops.

**GitOps (version enfant)** : un cahier magique (Git) liste ce qui doit tourner dans la chambre (le cluster). Un robot (Argo CD) compare la chambre au cahier en continu et corrige tout ecart. On ne range jamais la chambre a la main : on modifie le cahier (`git push`), le robot fait le reste.

**GitOps (version technique)** : Git est la source de verite unique de l'etat desire ; un agent reconcilie en continu l'etat reel du cluster avec cet etat desire (reconciliation loop).

**Push CD vs Pull GitOps** :

- CD classique (Jenkins/GitHub Actions) : le pipeline POUSSE vers le cluster (`kubectl apply` depuis l'exterieur). Le cluster subit.
- GitOps : un agent DANS le cluster TIRE depuis Git et applique. Le cluster va chercher sa verite. Avantages : pas de credentials cluster exposes au CI, drift corrige automatiquement, Git = audit/rollback.

**K3s vs K3d** :

- K3s = distribution Kubernetes legere, un binaire qui tourne directement sur la machine (VM).
- K3d = ce meme K3s empaquete dans des conteneurs Docker (chaque node = un conteneur). Plus jetable, ideal local/CI.

---

## Le pont Swarm -> K8s (mon levier principal)

| Je maitrise (Swarm/Traefik) | Equivalent K8s | Effort |
| --- | --- | --- |
| `docker service` | Deployment (+ ReplicaSet) | quasi nul |
| replicas distribues | `replicas:` du Deployment | quasi nul |
| manager / worker | control-plane / worker (K3s server / agent) | faible |
| rolling update Swarm | Deployment `strategy: RollingUpdate` | faible |
| overlay network + routing mesh | Service (ClusterIP) + kube-proxy | moyen |
| Traefik par labels Docker | Ingress (objet YAML), Traefik embarque dans K3s | moyen |
| `docker-compose.yml` | manifests YAML (`kind: ...`) | faible |
| secrets Swarm | Secrets / ConfigMaps | faible |
| (rien) | Pod, Namespace | from scratch |
| (rien) | `kubectl` | from scratch |
| (rien) | Argo CD / reconciliation loop | investissement principal |

---

## Objets K8s essentiels (a maitriser en P2)

- **Pod** : la plus petite unite deployable (1+ conteneurs qui partagent reseau/stockage). Ephemere, IP qui change.
- **Deployment** : declare l'etat desire d'un ensemble de Pods (image, replicas, strategie de mise a jour). Cree un ReplicaSet qui maintient le compte de Pods.
- **Service** : adresse reseau stable (IP/nom DNS) devant un groupe de Pods. Resout le probleme "les Pods vont et viennent".
- **Ingress** : regles de routing HTTP L7 (par Host / path) vers des Services. Execute par un Ingress controller (Traefik dans K3s).
- **Namespace** : cloisonnement logique des objets dans le cluster (ex. `argocd`, `dev`).

---

## Commandes kubectl a connaitre

```bash
kubectl get nodes                      # verif Part 1 (2 nodes Ready)
kubectl get pods -n <namespace>        # lister les pods d'un namespace
kubectl get ns                         # lister les namespaces
kubectl apply -f <fichier.yaml>        # appliquer un manifest
kubectl describe <type> <nom>          # detail / debug d'un objet
kubectl logs <pod>                     # logs d'un pod
kubectl get pods -n kube-system | grep traefik   # verif Traefik embarque
kubectl get nodes -o wide              # P1 : nodes + leurs IPs (verifier 192.168.56.x)
kubectl get all -n <namespace>         # tout voir d'un coup (pods, services, deployments)
kubectl get ingress                    # P2 : montrer l'Ingress (demande en defense)
kubectl delete -f <fichier.yaml>       # supprimer ce qu'un manifest a cree
```

## Commandes Vagrant a connaitre

A lancer depuis le dossier qui contient le `Vagrantfile`.

```bash
export VAGRANT_HOME=/goinfre/$USER/.vagrant.d   # boxes sur goinfre (home trop petit) #propore au projet ne pas mettre dans vault.

vagrant up                       # creer + demarrer + provisionner les VMs
vagrant status                   # etat des VMs (running, poweroff, not created)
vagrant ssh <nom>                # entrer dans une VM (ex: vagrant ssh artbernaS)
vagrant ssh <nom> -c "<cmd>"     # lancer une commande dans la VM sans y entrer
vagrant provision                # relancer les scripts sans recreer les VMs
vagrant halt                     # eteindre les VMs (garde le disque)
vagrant destroy -f               # supprimer les VMs (repartir de zero)
vagrant box list                 # boxes telechargees
```

Raccourci P1 : `vagrant ssh artbernaS -c "kubectl get nodes"`

---

## Mini-comprehension (Vagrant / VM / reseau)

- **Vagrant = telecommande**, il ne fait pas tourner les VMs. Le **provider** (VirtualBox, VMware, libvirt, Docker...) les fait tourner.
- **Vagrant vs Terraform** : Vagrant = VMs **locales** jetables (dev, labo). Terraform = **vraie infra** cloud (prod).
- **KVM** = hyperviseur integre au noyau Linux. **libvirt** = outil de gestion au-dessus de KVM. **VirtualBox** = autre hyperviseur
- **K8s dans Docker (K3d)** = dev / CI, rapide, jetable. **K8s dans VM / serveurs** = prod, vrai reseau.
- **K8s s'installe sur CHAQUE machine du cluster** : 1 en mode **server** (le chef), les autres en mode **agent** (= worker) qui le rejoignent avec un token.
- **Vagrantfile** = s'execute sur mon PC, cree le *materiel* (Terraform-like). **Script** = s'execute DANS la VM, installe les *logiciels* (Ansible-like).
- **`config.vm.box`** = global (toutes les VMs). `server.vm.box` dans un bloc = remplace pour cette VM seulement.
- **`do |x| ... end`** = un bloc (comme `{ }` en C). 1 `do` = 1 `end`. L'indentation ne compte pas.
- **Provisioning** = le script de config lance dans la VM. Auto au 1er `vagrant up` seulement. Script modifie -> `vagrant provision`.
- **`inline:`** = script ecrit dans le Vagrantfile. **`path:`** = script dans un fichier (`scripts/`, exige par le sujet).
- **Shebang** = 1re ligne `#!/bin/bash` : dit quel programme execute le script.
- **Chaque VM a 2 cartes reseau** : `eth0` = NAT (10.0.2.15, identique partout, Internet + SSH), `eth1` = reseau prive (192.168.56.x, pour que les VMs se parlent). K3s doit utiliser **eth1**.
- **`ip -4 a`** = affiche les cartes reseau et leurs IPv4.
- **`/24` apres l'IP** = les 24 premiers bits = le reseau. Tout `192.168.56.x` = meme reseau = se parlent directement.
- **Sans eth0 (NAT)** = plus d'Internet dans la VM (impossible de telecharger K3s) + plus de `vagrant ssh`.
- **PC <-> VM** : VirtualBox cree une carte sur le PC aussi (`vboxnet0` = 192.168.56.1). PC et VMs sont branches sur le meme switch virtuel.
- **Reseau vs cluster** : le reseau (Vagrant) = *pouvoir se parler*. Le token (K3s) = *avoir le droit d'entrer dans le cluster*.
- **Provider** = a installer avant Vagrant (VirtualBox gratuit).
- **journalctl -u <service>** = logs d'un service systemd (`-u` = unit). Debug K3s : `journalctl -u k3s` / `-u k3s-agent`.
- **Container runtime (containerd)** = le programme qui lance vraiment les conteneurs. Kubernetes decide, containerd execute. Docker utilise aussi containerd en interne.
- **kubectl** = telecommande du cluster. `get nodes` = lister les machines. `-o wide` = plus de colonnes (IP, OS...).

## Mini-comprehension (VM hote / virtualisation)

- **Groupe `docker`** : `usermod -aG docker $USER` ne marche qu'a la **prochaine connexion**. Dans un script : `sg docker -c "commande"` pour l'utiliser tout de suite.
- **Script idempotent** = relancable sans erreur. `command -v outil ||` installer ; `kubectl create ... --dry-run=client -o yaml | kubectl apply -f -` au lieu de `create`.
- **`set -e`** = le script s'arrete a la 1re erreur au lieu de continuer a moitie.
- **Debug d'un gel** : `journalctl -k -b -1` = logs du noyau de la session **precedente** (avant le redemarrage).

## Mini-comprehension (P3 / bonus)

- **Manifest** = un fichier YAML qui decrit UN objet K8s : `apiVersion` (quel dictionnaire) + `kind` (quel type) + `metadata` (nom, namespace) + `spec` (ce que je veux). C'est la "commande" passee a Kubernetes. Plusieurs manifests dans un fichier = separes par `---`.
- **Controller** = programme qui surveille un `kind` et fait correspondre la realite a la demande (Deployment → pods ; `Application` → application-controller d'Argo CD). **CRD** = un nouveau `kind` ajoute au dictionnaire de K8s.
- **GitOps / Argo CD** : l'agent TIRE Git (toutes les 3 min, ou Refresh / webhook), compare, applique. `selfHeal` = annule les modifs faites a la main, `prune` = supprime ce qui a disparu de Git.
- **Adresse interne d'un Service** = `<service>.<namespace>.svc` (ex. `gitlab.gitlab.svc`, `kubernetes.default.svc`). Dans le cluster on utilise ca ; depuis l'exterieur : Ingress ou port (`-p`).


## Mini-compréhension (probes / rollout)

Métaphore : un **pod** = un cuisinier, le **Service** = le passe qui envoie les commandes.

- **Readiness** = "t'es prêt à prendre des commandes ?". Le cuisinier qui se change est là mais pas prêt : on ne lui envoie rien, **on ne le vire pas**. (KO = retiré du Service, PAS tué.)
- **Liveness** = "t'es encore vivant ?". Plus de réponse = on le croit mort = **remplacé**. (KO = conteneur tué et redémarré.)
- **Rolling update** = changer d'équipe sans fermer : 1 nouveau entre, le chef attend son "prêt" (readiness), renvoie 1 ancien, recommence. Le chef n'écoute QUE "prêt".
- **Running ≠ Ready** : Running = le conteneur tourne. Ready = la readiness passe. Un pod peut tourner sans être prêt.
- **Image cassée** = le nouveau ne vient jamais = jamais "prêt" = les anciens restent (prod protégée). **Liveness cassée** = "prêt" puis remplacé en boucle = les anciens sont déjà partis (prod cassée).
- **Probe** = un check envoyé par le **kubelet** à intervalle régulier (requête HTTP, connexion TCP ou commande), pas un ping réseau.
- **CrashLoopBackOff** = K8s attend de plus en plus longtemps avant de relancer (10 s, 20 s, 40 s... 5 min) : la panne empire toute seule.

---

## Imbrication K8s : cluster > node > pod > conteneur

```text
CLUSTER = l'equipe entiere (1 chef + des workers)
│
├── NODE = une machine (ici une VM)          ex: artbernas  (.110)
│   ├── POD = une "boite" avec sa propre IP  ex: app1  (10.42.0.5)
│   │   └── CONTENEUR = l'app qui tourne     ex: glasck.gg
│   └── POD
│       └── CONTENEUR
│
└── NODE = une autre machine                  ex: artbernasw (.111)
    └── POD
        └── CONTENEUR
```

| Niveau | C'est quoi (simple) | Analogie | Equivalent Swarm |
| --- | --- | --- | --- |
| Cluster | le groupe de machines | une entreprise | le swarm |
| Node | une machine (VM / serveur) | un bureau | un node |
| Pod | une boite qui contient 1 (parfois +) conteneur, avec 1 IP | un poste de travail | une task |
| Conteneur | l'application qui tourne | l'employe | le conteneur |

- **Pod ≈ conteneur** dans 95 % des cas (1 pod = 1 conteneur). Le pod = l'emballage que K8s sait gerer (IP, redemarrage, placement).
- **Plusieurs conteneurs dans 1 pod** = rare : ils partagent la meme IP et le meme disque (ex: app + un petit conteneur qui envoie ses logs).
- **On ne choisit pas le node d'un pod** : on dit "je veux 3 copies", le chef les repartit sur les nodes.
- **Cluster avec 1 seul node** = possible : la meme machine est chef ET worker.
- **Namespace ≠ cluster** : le cluster = l'immeuble (machines reelles). Le namespace = un **dossier** dans le cluster pour ranger les objets (`default`, `kube-system`, P3 : `argocd` + `dev`). Memes nodes, juste un rangement : un pod de `dev` peut tourner sur le meme node qu'un pod de `argocd`.
- **Namespace = coupe "logique"** (rangement, droits, noms). **Node = coupe "physique"** (sur quelle machine ca tourne). Les deux sont independants.
- Sans `-n`, kubectl regarde le namespace `default`. `-n <ns>` = un namespace, `-A` = tous.
- **Quoi surveiller ?** Script : attendre le **node** `Ready` (= API prete pour `apply`). Avant de tester : verifier les **pods** (`get pods -A`, surtout `traefik` Running sinon port 80 ferme). "Le cluster" = juste nodes + pods ensemble.

---

## Docs officielles

- [K3s](https://docs.k3s.io/)
- [K3d](https://k3d.io/)
- [Argo CD](https://argo-cd.readthedocs.io/)
- [Vagrant](https://developer.hashicorp.com/vagrant/docs)
- [Kubernetes concepts](https://kubernetes.io/docs/concepts/)

---

## Quiz de revision

Les questions (groupees bases / notions nouvelles) + le corrige sont dans [quiz.md](quiz.md). A refaire de tete avant de coder et avant la soutenance.
