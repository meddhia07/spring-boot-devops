# spring-boot-devops — Atelier 4 : Automatisation du processus CD avec Jenkinsfile

Application backend Spring Boot (API REST `/api/products` + MySQL) déployée automatiquement
par un pipeline Jenkins de **Continuous Delivery / Deployment**.

## Pipeline

```
Git → Jenkins → Build & Test Maven → Docker Build → Docker Push
    → Déploiement MySQL → Déploiement backend-app → Vérification (docker ps + logs)
```

| Étape | Ce qu'elle fait | Commandes principales |
|---|---|---|
| Checkout Git | Récupère le code du dépôt | `checkout scm` |
| Build & Test Maven | Compile, exécute les tests (H2), produit `target/backend-app.jar` | `mvn clean package` |
| Docker Build | Construit l'image à partir du `Dockerfile` | `docker build -t backend-app:latest .` |
| Docker Push | Se connecte au registre avec les Credentials Jenkins et publie l'image | `docker login`, `docker tag`, `docker push` |
| Déploiement MySQL | Crée le réseau puis lance (ou redémarre) le conteneur `mysql` | `docker network create`, `docker run ... mysql:8.0` |
| Déploiement backend-app | Supprime l'ancien conteneur, récupère l'image, lance le nouveau | `docker stop`, `docker rm`, `docker pull`, `docker run` |
| Vérification | Vérifie les conteneurs et le démarrage du backend | `docker ps`, `docker logs backend-app` |

## Structure

```
spring-boot-devops/
├── src/                          code Java + tests
├── pom.xml                       dépendances Maven, jar final = target/backend-app.jar
├── Dockerfile                    image d'exécution (JRE 17 + jar)
├── Jenkinsfile                   pipeline CI/CD
├── README.md
├── setup.bat / setup.ps1         installation et lancement automatiques (Windows)
└── infra/
    ├── docker-compose.yml        registre privé (registry:2) + Jenkins
    ├── .env                      identifiants du registre (valeurs de TP)
    ├── registry/htpasswd         utilisateurs du registre (bcrypt)
    └── jenkins/                  image Jenkins : Maven, client Docker, plugins,
        └── init.groovy.d/        Credentials "registry-credentials" + job créés au démarrage
```

## Ports utilisés

| Service | Port sur la machine | Port dans le conteneur |
|---|---|---|
| Jenkins | 8081 (127.0.0.1) | 8080 |
| Registre Docker privé | 5000 | 5000 |
| backend-app | 8082 | 8082 |
| mysql | 3307 | 3306 |

(8080 et 3306 sont évités car souvent déjà utilisés par Oracle / XAMPP sur Windows.)

## Registre privé et Credentials Jenkins

L'image est publiée dans un registre Docker privé `localhost:5000` (conteneur `registry:2`)
protégé par mot de passe (htpasswd). Jenkins s'y authentifie avec les Credentials
`registry-credentials` (Username with password), créés au démarrage à partir de `infra/.env`.
Le Jenkinsfile les lit avec `credentials('registry-credentials')` : le mot de passe n'apparaît
jamais dans le code et est masqué (`****`) dans la console.

Pour utiliser Docker Hub à la place : créer des Credentials avec votre identifiant et un access
token, puis remplacer `REGISTRY = 'localhost:5000'` par `REGISTRY = 'docker.io/<utilisateur>'`.

## Mise en place (Windows)

Double-cliquer sur **`setup.bat`**. Le script :

1. installe Git et Docker Desktop avec `winget` s'ils manquent, puis démarre Docker ;
2. initialise le dépôt Git local (branche `main`) et commit le projet ;
3. lance `docker compose -f infra/docker-compose.yml up -d --build` (registre + Jenkins) ;
4. Jenkins crée le job **spring-boot-devops** (*Pipeline script from SCM*, dépôt `file:///src`,
   script `Jenkinsfile`) et lance le premier build.

Suivre le build : http://localhost:8081/job/spring-boot-devops/

Après une modification du code : `git commit -am "..."` puis **Lancer un build** dans Jenkins.

## Vérifier le déploiement à la main

```powershell
docker ps
docker logs backend-app
curl http://localhost:8082/actuator/health
curl -X POST http://localhost:8082/api/products -H "Content-Type: application/json" -d '{"name":"Clavier","price":45.5}'
curl http://localhost:8082/api/products
```
