# Jenkins LTS + Maven + client Docker + plugins Pipeline, configuré automatiquement.
FROM jenkins/jenkins:lts-jdk17

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends maven docker.io \
    && rm -rf /var/lib/apt/lists/* \
    && git config --system --add safe.directory '*'

# Plugins nécessaires au Jenkinsfile
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Scripts exécutés au démarrage : sécurité locale, Credentials, job Pipeline
COPY init.groovy.d/ /usr/share/jenkins/ref/init.groovy.d/
