FROM jenkins/jenkins:lts-jdk17

USER root

# Tools the Jenkinsfile shells out to: node/npm (unit tests), zip/unzip
# (EB bundle), curl (smoke test), python3+awscli (later AWS stages).
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        curl zip unzip python3-pip python3-venv ca-certificates gnupg && \
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y --no-install-recommends nodejs && \
    pip3 install --break-system-packages awscli && \
    rm -rf /var/lib/apt/lists/*

# Skip the interactive setup wizard; admin user + plugins are provisioned
# below / via init.groovy.d so the container comes up ready to use.
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

COPY init.groovy.d/*.groovy /usr/share/jenkins/ref/init.groovy.d/

USER jenkins
