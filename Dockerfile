# syntax=docker/dockerfile:1.7
FROM debian:13.8-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080 \
    HOST=0.0.0.0 \
    TMPDIR=/tmp

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        awscli bash bind9-dnsutils ca-certificates curl git gpg iproute2 iptables \
        iputils-ping netcat-openbsd openssh-client openssl traceroute \
        openssh-server python3 \
    && curl -fsS https://packages.cloud.google.com/apt/doc/apt-key.gpg -o /tmp/google-cloud.gpg \
    && gpg --batch --dearmor -o /usr/share/keyrings/google-cloud.gpg /tmp/google-cloud.gpg \
    && rm /tmp/google-cloud.gpg \
    && printf '%s\n' 'deb [signed-by=/usr/share/keyrings/google-cloud.gpg] https://packages.cloud.google.com/apt cloud-sdk main' > /etc/apt/sources.list.d/google-cloud-sdk.list \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends google-cloud-cli \
    && rm -f /etc/ssh/ssh_host_* \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid 10001 mcoreai \
    && useradd --uid 10001 --gid 10001 --no-create-home --home-dir /workspace --shell /bin/bash --password '*' mcoreai

RUN install -d -o 10001 -g 10001 /workspace

WORKDIR /app

COPY --chown=10001:10001 app.py /app/app.py
COPY --chown=10001:10001 sovereign-config.json /app/sovereign-config.json

COPY --chown=10001:10001 mcore.bashrc /app/mcore.bashrc

COPY sshd_config start-sshd.sh /app/

RUN bash -n /app/mcore.bashrc \
    && bash -n /app/start-sshd.sh \
    && printf '%s\n' '. /app/mcore.bashrc' >> /etc/bash.bashrc \
    && gcloud --version \
    && aws --version \
    && ip -Version \
    && dpkg-query -W iptables

USER 10001:10001

EXPOSE 8080

ENTRYPOINT ["python3", "/app/app.py"]
