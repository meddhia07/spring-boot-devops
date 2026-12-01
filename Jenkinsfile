// =====================================================================
//  Atelier 4 - Automatisation du processus CD avec Jenkinsfile
//  Pipeline : Git -> Build & Test Maven -> Docker Build -> Docker Push
//             -> Déploiement MySQL -> Déploiement backend-app -> Vérification
// =====================================================================
pipeline {
    agent any

    environment {
        // Credentials Jenkins de type "Username with password" (ID : registry-credentials)
        // Jenkins crée automatiquement DOCKER_CREDS_USR et DOCKER_CREDS_PSW (masqués dans les logs).
        DOCKER_CREDS   = credentials('registry-credentials')

        // Registre Docker privé (conteneur registry:2 avec authentification)
        REGISTRY       = 'localhost:5000'

        IMAGE_NAME     = 'backend-app'
        IMAGE_TAG      = 'latest'

        DOCKER_NETWORK = 'devops-net'
        MYSQL_DB       = 'devopsdb'
        MYSQL_PASSWORD = 'root'
    }

    stages {

        // ---------------------------------------------------------------
        stage('Checkout Git') {
            steps {
                // Récupère le code du dépôt Git configuré dans le job (Pipeline script from SCM)
                checkout scm
            }
        }

        // ---------------------------------------------------------------
        stage('Build & Test Maven') {
            steps {
                // Compile, lance les tests unitaires et produit target/backend-app.jar
                sh 'mvn clean package'
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'target/surefire-reports/*.xml'
                }
            }
        }

        // ---------------------------------------------------------------
        // 1. Création de l'image Docker : backend-app:latest
        stage('Docker Build') {
            steps {
                sh 'docker build -t ${IMAGE_NAME}:${IMAGE_TAG} .'
            }
        }

        // ---------------------------------------------------------------
        // 2. Publication de l'image dans le registre privé (auth via Credentials Jenkins)
        stage('Docker Push') {
            steps {
                sh '''
                    # Image publiée dans le registre privé : localhost:5000/backend-app:latest
                    REGISTRY_IMAGE="$REGISTRY/$IMAGE_NAME:$IMAGE_TAG"
                    echo "$DOCKER_CREDS_PSW" | docker login "$REGISTRY" -u "$DOCKER_CREDS_USR" --password-stdin
                    docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${REGISTRY_IMAGE}
                    docker push ${REGISTRY_IMAGE}
                '''
            }
        }

        // ---------------------------------------------------------------
        // 3. Lancement du conteneur MySQL (nom : mysql)
        stage('Déploiement MySQL') {
            steps {
                sh '''
                    # Réseau Docker commun : backend-app joindra MySQL par son nom "mysql"
                    docker network inspect ${DOCKER_NETWORK} > /dev/null 2>&1 || docker network create ${DOCKER_NETWORK}

                    if [ -n "$(docker ps -q -f name=^mysql$)" ]; then
                        echo "Le conteneur mysql tourne déjà"
                    elif [ -n "$(docker ps -aq -f name=^mysql$)" ]; then
                        echo "Le conteneur mysql existe mais est arrêté : démarrage"
                        docker start mysql
                    else
                        docker run -d --name mysql \
                            --network ${DOCKER_NETWORK} \
                            -e MYSQL_ROOT_PASSWORD=${MYSQL_PASSWORD} \
                            -e MYSQL_DATABASE=${MYSQL_DB} \
                            -p 3307:3306 \
                            -v mysql-data:/var/lib/mysql \
                            mysql:8.0
                    fi

                    # Attente que MySQL accepte les connexions TCP (max ~2 min)
                    for i in $(seq 1 40); do
                        if docker exec mysql mysql -h 127.0.0.1 -uroot -p${MYSQL_PASSWORD} -e "SELECT 1" > /dev/null 2>&1; then
                            echo "MySQL est prêt"
                            break
                        fi
                        echo "Attente de MySQL... ($i)"
                        sleep 3
                    done
                '''
            }
        }

        // ---------------------------------------------------------------
        // 4. Déploiement du backend (nom : backend-app)
        stage('Déploiement backend-app') {
            steps {
                sh '''
                    REGISTRY_IMAGE="$REGISTRY/$IMAGE_NAME:$IMAGE_TAG"

                    # Arrêter et supprimer l'ancien conteneur s'il existe
                    docker stop backend-app || true
                    docker rm backend-app || true

                    # Récupérer l'image publiée dans le registre (authentifié)
                    echo "$DOCKER_CREDS_PSW" | docker login "$REGISTRY" -u "$DOCKER_CREDS_USR" --password-stdin
                    docker pull ${REGISTRY_IMAGE}
                    docker logout "$REGISTRY"

                    # Lancer le nouveau conteneur
                    docker run -d --name backend-app \
                        --network ${DOCKER_NETWORK} \
                        --restart unless-stopped \
                        -p 8082:8082 \
                        -e SPRING_DATASOURCE_URL="jdbc:mysql://mysql:3306/${MYSQL_DB}?createDatabaseIfNotExist=true&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC" \
                        -e SPRING_DATASOURCE_USERNAME=root \
                        -e SPRING_DATASOURCE_PASSWORD=${MYSQL_PASSWORD} \
                        ${REGISTRY_IMAGE}
                '''
            }
        }

        // ---------------------------------------------------------------
        // 5. Vérification du déploiement
        stage('Vérification') {
            steps {
                sh '''
                    # Attendre le message de démarrage de Spring Boot (max ~2 min)
                    for i in $(seq 1 40); do
                        if docker logs backend-app 2>&1 | grep -q "Started BackendApplication"; then
                            break
                        fi
                        sleep 3
                    done

                    echo "===== docker ps ====="
                    docker ps

                    echo "===== docker logs backend-app ====="
                    docker logs backend-app

                    # Échec du pipeline si le backend n'a pas démarré
                    docker logs backend-app 2>&1 | grep -q "Started BackendApplication"
                '''
            }
        }
    }

    post {
        success {
            echo 'Pipeline CD terminé avec succès : mysql et backend-app sont déployés.'
        }
        failure {
            echo 'Le pipeline a échoué : consulter la console Jenkins.'
        }
    }
}
