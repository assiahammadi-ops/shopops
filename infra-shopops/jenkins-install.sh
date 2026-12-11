#!/bin/bash
set -euxo pipefail

export DEBIAN_FRONTEND=noninteractive

apt-get update

apt-get install -y \
  fontconfig \
  openjdk-21-jre \
  docker.io \
  curl \
  unzip \
  git \
  ca-certificates \
  gnupg

systemctl enable --now docker

mkdir -p /etc/apt/keyrings

curl -fsSL \
  https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key \
  -o /etc/apt/keyrings/jenkins-keyring.asc

echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  > /etc/apt/sources.list.d/jenkins.list

apt-get update
apt-get install -y jenkins

usermod -aG docker jenkins

curl -fsSL \
  https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip \
  -o /tmp/awscliv2.zip

unzip -o /tmp/awscliv2.zip -d /tmp

/tmp/aws/install

curl -fsSL \
  "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" \
  -o /usr/local/bin/kubectl

chmod +x /usr/local/bin/kubectl

curl -fsSL \
  https://aquasecurity.github.io/trivy-repo/deb/public.key \
  -o /etc/apt/keyrings/trivy.asc

echo "deb [signed-by=/etc/apt/keyrings/trivy.asc] https://aquasecurity.github.io/trivy-repo/deb generic main" \
  > /etc/apt/sources.list.d/trivy.list

apt-get update
apt-get install -y trivy

systemctl enable jenkins
systemctl restart jenkins