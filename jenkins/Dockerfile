# Jenkins, plus the tools its builds use: docker, kind and kubectl.
FROM docker:29-cli AS docker

FROM jenkins/jenkins:lts-jdk21
USER root
COPY --from=docker /usr/local/bin/docker /usr/local/bin/
COPY --from=docker /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/
# --checksum: the build stops if a download is not exactly the expected file.
ADD --chmod=755 --checksum=sha256:aee6151561422756b764a4ae28e7f44cda5af5a9eead3cc9985112b1de8d8e0d https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64 /usr/local/bin/kind
ADD --chmod=755 --checksum=sha256:1926169e7cc6b4db41157ea544fb523ef2bf610602d2685839e5628fea9c6cdd https://dl.k8s.io/release/v1.38.0/bin/linux/amd64/kubectl /usr/local/bin/kubectl
USER jenkins
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt
COPY jenkins.yaml /usr/share/jenkins/jenkins.yaml
