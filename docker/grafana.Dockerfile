ARG GRAFANA_VERSION
FROM grafana/grafana:${GRAFANA_VERSION}
ARG ZABBIX_PLUGIN_VERSION
USER root
RUN mkdir -p /opt/grafana-plugins && grafana cli --pluginsDir /opt/grafana-plugins plugins install alexanderzobnin-zabbix-app "${ZABBIX_PLUGIN_VERSION}" && chmod -R a+rX /opt/grafana-plugins
ENV GF_PATHS_PLUGINS=/opt/grafana-plugins
USER grafana
