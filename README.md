# Projet DevOps - Pipeline CI/CD complet (Mohamed Dhia Rached, 4SSA16)

Application : **Angular** (frontend) + **Spring Boot** (backend) + **MySQL**, deployee sur **Kubernetes (Minikube)** par **Jenkins**.

## Structure
| Dossier | Contenu |
|---|---|
| `backend/` | API Spring Boot (`/api/products`), tests JUnit, `Dockerfile` |
| `frontend/` | Application Angular, `Dockerfile` |
| `k8s/` | Manifestes Kubernetes : namespace, MySQL (Secret, ConfigMap, PV, PVC, Deployment, Service), backend (ConfigMap, Deployment, Service), frontend (Deployment, Service) |
| `Jenkinsfile` | Pipeline CI/CD |

## Pipeline (Jenkinsfile)
Declenche automatiquement par un **webhook GitHub** a chaque `git push`.

1. **Checkout Git** - recupere le code
2. **Build Maven** - compile le backend
3. **Tests unitaires** - `mvn test` + rapport JUnit
4. **SonarQube** - analyse de la qualite du code
5. **Quality Gate** - arret si la qualite est insuffisante
6. **Package** - construit le jar
7. **Build images Docker** - images backend + frontend
8. **Push Docker Hub** - publication des images (tag = numero du build)
9. **Deploiement Kubernetes** - `kubectl apply -f k8s/` (automatique)
10. **Verification** - pods, services, deployments, replicas, PV, PVC
11. **Test de l'application** - appels HTTP a l'API et au frontend depuis le cluster

## Acces
- Frontend : http://localhost:30080 - API : http://localhost:30081/api/products
- Jenkins : http://localhost:8081 - SonarQube : http://localhost:9000
