docker run -d \
  --name prometheus \
  --add-host=host.docker.internal:172.17.0.1 \
  -p 9090:9090 \
  -v ~/case-base/monitoring/prometheus.yml:/etc/prometheus/prometheus.yml \
  -v ~/case-base/monitoring/alert.rules.yml:/etc/prometheus/alert.rules.yml \
  prom/prometheus
