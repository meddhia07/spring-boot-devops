// =====================================================================
//  Pipeline CI/CD complet - Projet DevOps (Mohamed Dhia Rached)
//  Declenchement : webhook GitHub (a chaque git push)
//  Git -> Build Maven -> Tests unitaires -> SonarQube (+ Quality Gate)
//      -> Build images Docker (backend + frontend) -> Push Docker Hub
//      -> Deploiement Kubernetes automatique (dossier k8s/) -> Verification -> Test
// =====================================================================
pipeline {
    agent any

    // Lance le pipeline a chaque push sur GitHub (webhook)
    triggers {
        githubPush()
    }

    environment {
        // Credentials Jenkins "Username with password" : compte Docker Hub + access token
        DOCKERHUB  = credentials('dockerhub-credentials')
        // Credentials Jenkins "Secret text" : token SonarQube
        SONAR_TOKEN = credentials('sonar-token')
        SONAR_URL  = 'http://sonarqube:9000'
        TAG        = "${env.BUILD_NUMBER}"
        NAMESPACE  = 'devops'
    }

    stages {

        // 1. Recuperer le code depuis GitHub
        stage('Checkout Git') {
            steps {
                checkout scm
                sh 'git log -1 --pretty="Commit %h par %an : %s"'
            }
        }

        // 2. Compiler le backend Spring Boot
        stage('Build Maven') {
            steps {
                dir('backend') {
                    sh 'mvn -B clean compile'
                }
            }
        }

        // 3. Lancer les tests unitaires (JUnit, base H2 en memoire)
        stage('Tests unitaires') {
            steps {
                dir('backend') {
                    sh 'mvn -B test'
                }
            }
            post {
                always {
                    junit 'backend/target/surefire-reports/*.xml'
                }
            }
        }

        // 4. Analyse de la qualite du code avec SonarQube
        stage('SonarQube') {
            steps {
                dir('backend') {
                    sh '''
                        mvn -B org.sonarsource.scanner.maven:sonar-maven-plugin:sonar \
                            -Dsonar.host.url=$SONAR_URL \
                            -Dsonar.token=$SONAR_TOKEN \
                            -Dsonar.projectKey=spring-backend \
                            -Dsonar.projectName=spring-backend
                    '''
                }
            }
        }

        // 5. Quality Gate : le pipeline s'arrete si la qualite est insuffisante
        stage('Quality Gate') {
            steps {
                sh '''
                    TASK_URL=$(grep ceTaskUrl backend/target/sonar/report-task.txt | cut -d= -f2-)
                    for i in $(seq 1 60); do
                        STATUS=$(curl -s -u "$SONAR_TOKEN:" "$TASK_URL" | jq -r .task.status)
                        echo "Analyse SonarQube : $STATUS"
                        [ "$STATUS" = "SUCCESS" ] && break
                        [ "$STATUS" = "FAILED" ] && exit 1
                        sleep 5
                    done
                    GATE=$(curl -s -u "$SONAR_TOKEN:" "$SONAR_URL/api/qualitygates/project_status?projectKey=spring-backend" | jq -r .projectStatus.status)
                    echo "Quality Gate : $GATE"
                    [ "$GATE" = "OK" ]
                '''
            }
        }

        // 6. Construire le jar du backend
        stage('Package') {
            steps {
                dir('backend') {
                    sh 'mvn -B package -DskipTests'
                }
            }
        }

        // 7. Livraison continue : construire les images Docker backend + frontend
        stage('Build images Docker') {
            steps {
                sh '''
                    docker build -t $DOCKERHUB_USR/spring-backend:$TAG -t $DOCKERHUB_USR/spring-backend:latest backend
                    docker build -t $DOCKERHUB_USR/angular-frontend:$TAG -t $DOCKERHUB_USR/angular-frontend:latest frontend
                    docker images | grep -E "spring-backend|angular-frontend" | head -4
                '''
            }
        }

        // 8. Publier les images sur Docker Hub
        stage('Push Docker Hub') {
            steps {
                sh '''
                    echo "$DOCKERHUB_PSW" | docker login -u "$DOCKERHUB_USR" --password-stdin
                    docker push $DOCKERHUB_USR/spring-backend:$TAG
                    docker push $DOCKERHUB_USR/spring-backend:latest
                    docker push $DOCKERHUB_USR/angular-frontend:$TAG
                    docker push $DOCKERHUB_USR/angular-frontend:latest
                    docker logout
                '''
            }
        }

        // 9. Deploiement continu : appliquer les manifestes du dossier k8s/
        stage('Deploiement Kubernetes') {
            steps {
                sh '''
                    rm -rf k8s-rendered && cp -r k8s k8s-rendered
                    sed -i "s#__BACKEND_IMAGE__#$DOCKERHUB_USR/spring-backend:$TAG#"   k8s-rendered/backend-deployment.yaml
                    sed -i "s#__FRONTEND_IMAGE__#$DOCKERHUB_USR/angular-frontend:$TAG#" k8s-rendered/frontend-deployment.yaml

                    kubectl apply -f k8s-rendered/namespace.yaml
                    kubectl apply -f k8s-rendered/

                    kubectl rollout status deployment/mysql          -n $NAMESPACE --timeout=600s
                    kubectl rollout status deployment/spring-backend -n $NAMESPACE --timeout=600s
                    kubectl rollout status deployment/frontend       -n $NAMESPACE --timeout=900s
                '''
            }
        }

        // 10. Verifier ce qui tourne : pods, services, deployments, replicas, PV, PVC
        stage('Verification') {
            steps {
                sh '''
                    echo "===== Pods ====="                ; kubectl get pods -n $NAMESPACE -o wide
                    echo "===== Services ====="            ; kubectl get svc -n $NAMESPACE
                    echo "===== Deployments ====="         ; kubectl get deploy -n $NAMESPACE
                    echo "===== ReplicaSets (replicas) =====" ; kubectl get rs -n $NAMESPACE
                    echo "===== PV ====="                  ; kubectl get pv
                    echo "===== PVC ====="                 ; kubectl get pvc -n $NAMESPACE
                    echo "===== Images deployees ====="   ; kubectl get deploy -n $NAMESPACE -o jsonpath='{range .items[*]}{.metadata.name}{" -> "}{.spec.template.spec.containers[0].image}{"\\n"}{end}'
                '''
            }
        }

        // 11. Tester l'application depuis l'interieur du cluster
        stage("Test de l'application") {
            steps {
                sh '''
                    kubectl delete pod test-app -n $NAMESPACE --ignore-not-found
                    kubectl run test-app -n $NAMESPACE --image=curlimages/curl:8.11.1 --restart=Never --command -- sh -c '
                        echo "--- POST /api/products ---";
                        curl -s -X POST http://spring-backend:8080/api/products -H "Content-Type: application/json" -d "{\\"name\\":\\"Produit build '"$TAG"'\\",\\"price\\":10}";
                        echo; echo "--- GET /api/products ---";
                        curl -s http://spring-backend:8080/api/products;
                        echo; echo "--- GET /actuator/health ---";
                        curl -s http://spring-backend:8080/actuator/health;
                        echo; echo "--- Frontend Angular (code HTTP) ---";
                        curl -s -o /dev/null -w "frontend HTTP %{http_code}" -H "Host: localhost" http://frontend:4200/;
                        echo'
                    for i in $(seq 1 60); do
                        PHASE=$(kubectl get pod test-app -n $NAMESPACE -o jsonpath='{.status.phase}')
                        [ "$PHASE" = "Succeeded" ] || [ "$PHASE" = "Failed" ] && break
                        sleep 3
                    done
                    kubectl logs test-app -n $NAMESPACE | tee test-app.log
                    kubectl delete pod test-app -n $NAMESPACE
                    grep -q '"status":"UP"' test-app.log
                    grep -q 'frontend HTTP 200' test-app.log
                '''
            }
        }
    }

    post {
        success {
            echo 'Pipeline OK : application testee et deployee sur Kubernetes (namespace devops).'
        }
        failure {
            echo 'Pipeline en echec : consulter la Console Output.'
        }
    }
}
