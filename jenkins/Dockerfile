# Jenkins + Maven + client Docker, pour exécuter le Jenkinsfile.
# Le client Docker parle au Docker de Windows (Docker Desktop) via le socket monté.
FROM jenkins/jenkins:lts-jdk17

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends maven docker.io \
    && rm -rf /var/lib/apt/lists/*
