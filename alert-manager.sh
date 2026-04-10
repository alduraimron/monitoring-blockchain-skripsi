docker run -d \
  --name alertmanager \
  --add-host=host.docker.internal:172.17.0.1 \
  -p 9093:9093 \
  -v ~/case-base/monitoring/alertmanager.yml:/etc/alertmanager/alertmanager.yml \
  prom/alertmanager
