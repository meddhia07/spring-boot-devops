# Atelier 7 — Architecture Kubernetes (Minikube)

Mise en place d'un cluster Kubernetes local avec **Minikube** (driver Docker), observation des
composants du **Control Plane** et du **Worker Node**, et lancement d'un Pod de test.

## Outils

| Outil | Version |
|---|---|
| Docker Desktop | 29.10.1 |
| kubectl | v1.36.1 |
| minikube | v1.39.0 |
| Kubernetes | v1.37.0 |

## Fichiers

| Fichier | Rôle |
|---|---|
| `atelier7.ps1` / `atelier7.bat` | Installe kubectl + minikube, démarre le cluster, exécute toutes les étapes de l'atelier |
| `verification.ps1` / `verification.bat` | Relance les vérifications sur un cluster déjà démarré |
| `atelier7-resultats.txt` | Sortie complète de la première exécution |
| `atelier7-verification.txt` | Sortie des vérifications sur le cluster stable |
| `capture*.jpg` | Captures d'écran des résultats |
| `Atelier7_Minikube_Bel_Fellegi.pdf` | Explication détaillée de l'atelier |

## Partie 1 — Démarrer Minikube

```bash
docker pull kicbase/stable:v0.0.51
minikube start --driver=docker --cpus=2 --memory=2048 --disk-size=20g --base-image=kicbase/stable:v0.0.51
minikube status          # host, kubelet, apiserver : Running
kubectl get nodes        # minikube   Ready   control-plane
kubectl cluster-info
```

L'image du nœud est récupérée depuis Docker Hub (`kicbase/stable`) car `gcr.io` n'était pas
joignable sur le réseau utilisé.

## Partie 2 — Explorer l'architecture

```bash
kubectl get pods -n kube-system     # etcd, kube-apiserver, kube-controller-manager, kube-scheduler, kube-proxy, coredns...
kubectl describe node minikube      # Conditions : Ready=True ; Capacity / Allocatable
docker ps --filter name=minikube    # le nœud est un conteneur Docker (kicbase/stable)
minikube ssh                        # entrer dans le nœud
```

Un seul nœud cumule les rôles **control-plane** et **worker**.

| Composant | Rôle |
|---|---|
| kube-apiserver | Point d'entrée de toutes les requêtes (kubectl) |
| etcd | Base clé-valeur qui stocke l'état du cluster |
| kube-scheduler | Choisit le nœud de chaque Pod |
| kube-controller-manager | Maintient l'état réel conforme à l'état désiré |
| kubelet | Agent du nœud, lance les conteneurs via le runtime (containerd) |
| kube-proxy / kindnet | Réseau des Pods |
| coredns | DNS interne du cluster |

## Partie 3 — Le Control Plane en action

```bash
kubectl run test-pod --image=nginx --restart=Never
kubectl get pods -o wide            # test-pod  Running  10.244.0.4  minikube
kubectl get events --field-selector involvedObject.name=test-pod
kubectl delete pod test-pod
```

Événements observés : **Scheduled** (kube-scheduler) → **Pulling / Pulled** (kubelet) →
**Created / Started** (runtime). L'apiserver enregistre le Pod dans etcd, le scheduler l'assigne
au nœud `minikube`, puis le kubelet lance le conteneur nginx.
