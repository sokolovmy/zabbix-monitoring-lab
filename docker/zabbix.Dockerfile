ARG ZABBIX_TAG
FROM zabbix/zabbix-server-pgsql:alpine-${ZABBIX_TAG}
USER root
RUN apk add --no-cache python3 py3-pip py3-virtualenv ca-certificates
COPY externalscripts/requirements.txt /tmp/requirements.txt
RUN virtualenv /opt/venv && /opt/venv/bin/python -m pip install --no-cache-dir -r /tmp/requirements.txt
ENV PATH="/opt/venv/bin:${PATH}" PYTHONDONTWRITEBYTECODE=1
USER zabbix
