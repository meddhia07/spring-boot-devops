# Image d'exécution légère : uniquement un JRE 17 (pas de JDK ni Maven).
# Le jar est construit AVANT par l'étape "Build & Test Maven" du Jenkinsfile.
FROM eclipse-temurin:17-jre-alpine

WORKDIR /app

# Copie du jar produit par "mvn package" (finalName = backend-app dans le pom.xml)
COPY target/backend-app.jar app.jar

# Port de l'application Spring Boot (server.port=8082)
EXPOSE 8082

ENTRYPOINT ["java", "-jar", "app.jar"]
