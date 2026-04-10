# Setup Monitoring Blockchain Skripsi
> K4 – Universitas Sumatera Utara | Mata Kuliah Sistem Komputasi Terdistribusi

---

## Arsitektur

```
VM-1 (K1) :6060 ──┐
VM-2 (K2) :6060 ──┤──► Prometheus (VM-4 :9090) ──► Grafana (VM-4 :3000)
VM-3 (K3) :6060 ──┤                    │
VM-4 (K4) :6060 ──┘                    ▼
                              Alertmanager (VM-4 :9093)
                                        │
                                        ▼
                                Discord Webhook
```

---

## Prasyarat — Aktifkan Metrics di Geth

Jalankan Geth dengan tambahan flag `--metrics`:

```bash
geth \
  --config config.toml \
  --networkid 20260315 \
  --bootnodes "enode://..." \
  --port 30303 \
  --http --http.addr "0.0.0.0" --http.port 8545 \
  --http.api "eth,net,web3,personal,miner" \
  --mine --miner.etherbase <ADDRESS> \
  --unlock <ADDRESS> --password ./password.txt \
  --allow-insecure-unlock \
  --http.corsdomain="*"
  --metrics \
  --metrics.addr 0.0.0.0 \
  --metrics.port 6060 \
  --verbosity 3
```

Verifikasi metrics aktif:

```bash
curl http://localhost:6060/debug/metrics/prometheus | head -20
```

Output harus muncul baris-baris seperti `geth_p2p_peers 0`.

---

## Install Docker (jika belum ada)

actually i'am using method from docker docs to install it 

```bash
sudo apt-get update
sudo apt-get install -y docker.io
sudo systemctl enable docker
sudo systemctl start docker
sudo usermod -aG docker $USER
newgrp docker
```

---

## Setup File Konfigurasi

Buat folder monitoring di VM-4:

```bash
mkdir -p ~/case-base/monitoring
cd ~/case-base/monitoring
```

### prometheus.yml

```bash
global:
  scrape_interval: 15s
  evaluation_interval: 15s

alerting:
  alertmanagers:
    - static_configs:
        - targets: ["172.17.0.1:9093"]

rule_files:
  - "alert.rules.yml"

scrape_configs:
  - job_name: "blockchain-nodes"
    scrape_interval: 10s
    metrics_path: /debug/metrics/prometheus
    static_configs:
      - targets: ["10.34.100.173:6060"]
        labels:
          node: "VM-1"
          kelompok: "K1"
          universitas: "Tel-U"

      - targets: ["10.34.100.174:6060"]
        labels:
          node: "VM-2"
          kelompok: "K2"
          universitas: "UB"

      - targets: ["10.34.100.177:6060"]
        labels:
          node: "VM-3"
          kelompok: "K3"
          universitas: "UGM"

      - targets: ["10.34.100.176:6060"]
        labels:
          node: "VM-4"
          kelompok: "K4```

### alert.rules.yml

```bash
roups:
  - name: node-availability
    rules:

      - alert: NodeDown
        expr: up == 0
        for: 30s
        labels:
          severity: critical
        annotations:
          summary: "Node {{ $labels.node }} ({{ $labels.kelompok }})"
          description: "Tidak dapat dihubungi lebih dari 30 detik.
```

### alertmanager.yml

Ganti `WEBHOOK_URL` dengan URL webhook Discord kamu.

```bash
global:
  resolve_timeout: 5m

route:
  group_by: ['alertname', 'node']
  group_wait: 10s
  group_interval: 1m
  repeat_interval: 30m
  receiver: 'discord'

receivers:
  - name: 'discord'
    discord_configs:
      - webhook_url: 'https://discord.com/api/webhooks/1490604417748307968/sTQi08Rr9wICoroHL2iiKRz3J_3Rf_2Na05X09Xd30TKqQ9Hi0aeHUl02d8Z8xMv2Z2S'
        title: >-
          {{ if eq .Status "firing" }}🔴 ALERT{{ else }}🟢 RESOLVED{{ end }}
        message: |
          {{ range .Alerts }}
          **{{ .Annotations.summary }}**
          Node: {{ .Labels.node }} | Kelompok: {{ .Labels.kelompok }}
          Severity: {{ .Labels.severity }}
          Status: {{ .Status }}
          {{ end }}
```

---

## Jalankan Container Docker


### Jalankan Prometheus

```bash
docker run -d \
  --name prometheus \
  --add-host=host.docker.internal:172.17.0.1 \
  -p 9090:9090 \
  -v ~/case-base/monitoring/prometheus.yml:/etc/prometheus/prometheus.yml \
  -v ~/case-base/monitoring/alert.rules.yml:/etc/prometheus/alert.rules.yml \
  prom/prometheus
```

### Jalankan Grafana

```bash
docker run -d \
  --name grafana \
  -p 3000:3000 \
  grafana/grafana
```

### Jalankan Alertmanager

```bash
docker run -d \
  --name alertmanager \
  --add-host=host.docker.internal:172.17.0.1 \
  -p 9093:9093 \
  -v ~/case-base/monitoring/alertmanager.yml:/etc/alertmanager/alertmanager.yml \
  prom/alertmanager
```

### Cek semua container jalan

```bash
docker ps
```

Output harus menampilkan 3 container: `prometheus`, `grafana`, `alertmanager`.

---

## Setup Grafana di Browser

Buka `http://10.34.100.176:3000` — login dengan `admin / admin`.

### Tambah Data Source
1. Klik **Connections → Data sources → Add data source**
2. Pilih **Prometheus**
3. URL: `http://172.17.0.1:9090`
4. Klik **Save & test** — harus muncul notifikasi hijau

### Import Dashboard
1. Klik **Dashboards → New → Import**
2. Masukkan ID: `16689`
3. Klik **Load**
4. Pilih data source Prometheus yang baru dibuat
5. Klik **Import**

---
# Setup Monitoring Blockchain Skripsi
> K4 – Universitas Sumatera Utara | Mata Kuliah Sistem Komputasi Terdistribusi

---

## Arsitektur

```
VM-1 (K1) :6060 ──┐
VM-2 (K2) :6060 ──┤──► Prometheus (VM-4 :9090) ──► Grafana (VM-4 :3000)
VM-3 (K3) :6060 ──┤                    │
VM-4 (K4) :6060 ──┘                    ▼
                              Alertmanager (VM-4 :9093)
                                        │
                                        ▼
                                Discord Webhook
```

---

## Prasyarat — Aktifkan Metrics di Geth

Lakukan di **semua VM (K1–K4)**. Edit `config.toml`, pastikan bagian `[Metrics]` seperti ini:

```toml
[Metrics]
HTTP = "0.0.0.0"
Port = 6060
```

Lalu jalankan Geth dengan tambahan flag `--metrics`:

```bash
geth \
  --config config.toml \
  --networkid 20260315 \
  --bootnodes "enode://..." \
  --port 30303 \
  --http --http.addr "0.0.0.0" --http.port 8545 \
  --http.api "eth,net,web3,personal,miner" \
  --mine --miner.etherbase <ADDRESS> \
  --unlock <ADDRESS> --password ./password.txt \
  --allow-insecure-unlock \
  --metrics \
  --verbosity 3
```

Verifikasi metrics aktif:

```bash
curl http://localhost:6060/debug/metrics/prometheus | head -20
```

Output harus muncul baris-baris seperti `geth_p2p_peers 0`.

---

## Install Docker (jika belum ada)

```bash
sudo apt-get update
sudo apt-get install -y docker.io
sudo systemctl enable docker
sudo systemctl start docker
sudo usermod -aG docker $USER
newgrp docker
```

---

## Setup File Konfigurasi

Buat folder monitoring di VM-4:

```bash
mkdir -p ~/case-base/monitoring
cd ~/case-base/monitoring
```

### prometheus.yml

```bash
tee prometheus.yml > /dev/null <<'EOF'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

alerting:
  alertmanagers:
    - static_configs:
        - targets: ["172.17.0.1:9093"]

rule_files:
  - "alert.rules.yml"

scrape_configs:
  - job_name: "blockchain-nodes"
    scrape_interval: 10s
    metrics_path: /debug/metrics/prometheus
    static_configs:
      - targets: ["10.34.100.173:6060"]
        labels:
          node: "VM-1"
          kelompok: "K1"
          universitas: "Tel-U"

      - targets: ["10.34.100.174:6060"]
        labels:
          node: "VM-2"
          kelompok: "K2"
          universitas: "UB"

      - targets: ["10.34.100.177:6060"]
        labels:
          node: "VM-3"
          kelompok: "K3"
          universitas: "UGM"

      - targets: ["10.34.100.176:6060"]
        labels:
          node: "VM-4"
          kelompok: "K4"
          universitas: "USU"
EOF
```

### alert.rules.yml

```bash
tee alert.rules.yml > /dev/null <<'EOF'
groups:
  - name: node-availability
    rules:

      - alert: NodeDown
        expr: up == 0
        for: 30s
        labels:
          severity: critical
        annotations:
          summary: "Node {{ $labels.node }} ({{ $labels.kelompok }}) MATI"
          description: "Tidak dapat dihubungi lebih dari 30 detik."

  - name: peer-connection
    rules:

      - alert: NodeIsolated
        expr: p2p_peers == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Node {{ $labels.node }} terisolasi — tidak punya peer"

      - alert: PeerCountLow
        expr: p2p_peers < 2
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "Node {{ $labels.node }} hanya punya {{ $value }} peer"

  - name: block-sync
    rules:

      - alert: BlockNotProgressing
        expr: increase(chain_head_block[5m]) == 0
        for: 5m
        labels:
          severity: critical
        annotations:
          summary: "Block stuck di node {{ $labels.node }}"

      - alert: BlockBehind
        expr: max(chain_head_block) - chain_head_block > 10
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "Node {{ $labels.node }} tertinggal {{ $value }} blok"

  - name: txpool
    rules:

      - alert: TxPoolPendingHigh
        expr: txpool_pending > 100
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Node {{ $labels.node }} punya {{ $value }} transaksi pending menumpuk"
EOF
```

### alertmanager.yml

Ganti `WEBHOOK_URL` dengan URL webhook Discord kamu.

```bash
tee alertmanager.yml > /dev/null <<'EOF'
global:
  resolve_timeout: 5m

route:
  group_by: ['alertname', 'node']
  group_wait: 10s
  group_interval: 1m
  repeat_interval: 5m
  receiver: 'discord'

receivers:
  - name: 'discord'
    discord_configs:
      - webhook_url: 'WEBHOOK_URL'
        title: >-
          {{ if eq .Status "firing" }}🔴 ALERT{{ else }}🟢 RESOLVED{{ end }}
        message: |
          {{ range .Alerts }}
          **{{ .Annotations.summary }}**
          Node: {{ .Labels.node }} | Kelompok: {{ .Labels.kelompok }}
          Severity: {{ .Labels.severity }}
          Status: {{ .Status }}
          {{ end }}
EOF
```

---

## Jalankan Container Docker

### Buat folder data permanen

```bash
mkdir -p ~/case-base/monitoring/prometheus-data
mkdir -p ~/case-base/monitoring/grafana-data
```

### Jalankan Prometheus

```bash
# Cek IP host untuk Docker
ip addr show | grep "inet " | grep -v 127.0.0.1
# Catat IP (biasanya 172.17.0.1), gunakan di --add-host

docker run -d \
  --name prometheus \
  --add-host=host.docker.internal:172.17.0.1 \
  -p 9090:9090 \
  -v ~/case-base/monitoring/prometheus.yml:/etc/prometheus/prometheus.yml \
  -v ~/case-base/monitoring/alert.rules.yml:/etc/prometheus/alert.rules.yml \
  -v ~/case-base/monitoring/prometheus-data:/prometheus \
  prom/prometheus \
  --config.file=/etc/prometheus/prometheus.yml \
  --storage.tsdb.path=/prometheus \
  --storage.tsdb.retention.time=7d \
  --storage.tsdb.retention.size=1GB
```

### Jalankan Grafana

```bash
docker run -d \
  --name grafana \
  -p 3000:3000 \
  -v ~/case-base/monitoring/grafana-data:/var/lib/grafana \
  grafana/grafana
```

### Jalankan Alertmanager

```bash
docker run -d \
  --name alertmanager \
  --add-host=host.docker.internal:172.17.0.1 \
  -p 9093:9093 \
  -v ~/case-base/monitoring/alertmanager.yml:/etc/alertmanager/alertmanager.yml \
  prom/alertmanager
```

### Cek semua container jalan

```bash
docker ps
```

Output harus menampilkan 3 container: `prometheus`, `grafana`, `alertmanager`.

---

## Setup Grafana di Browser

Buka `http://10.34.100.176:3000` — login dengan `admin / admin`.

### Tambah Data Source
1. Klik **Connections → Data sources → Add data source**
2. Pilih **Prometheus**
3. URL: `http://172.17.0.1:9090`
4. Klik **Save & test** — harus muncul notifikasi hijau

### Import Dashboard
1. Klik **Dashboards → New → Import**
2. Masukkan ID: `16689`
3. Klik **Load**
4. Pilih data source Prometheus yang baru dibuat
5. Klik **Import**

---

## Verifikasi

```bash
# Cek Prometheus bisa scrape Geth
curl -s http://localhost:9090/api/v1/targets | python3 -m json.tool | grep -E "health|job"

# Cek alert rules valid
docker exec prometheus promtool check rules /etc/prometheus/alert.rules.yml

# Cek peer count node kamu
curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"net_peerCount","params":[],"id":1}'
```

---

## Test Alert (Simulasi Node Mati)

### Opsi 1 — Stop Geth sementara
```bash
pkill geth
# Tunggu 30 detik → notif Discord masuk
# Jalankan lagi Geth → notif resolved masuk
```

### Opsi 2 — Fire alert manual (tanpa matikan Geth)
```bash
curl -X POST http://localhost:9093/api/v1/alerts \
  -H "Content-Type: application/json" \
  -d '[{
    "labels": {
      "alertname": "NodeDown",
      "node": "VM-4",
      "kelompok": "K4",
      "severity": "critical"
    },
    "annotations": {
      "summary": "Node VM-4 (K4) MATI"
    }
  }]'
```

Notifikasi Discord langsung masuk tanpa perlu matikan apapun.

---

## Struktur File

```
~/case-base/monitoring/
├── prometheus.yml          ← konfigurasi scrape semua node
├── alert.rules.yml         ← aturan alert (NodeDown, BlockStuck, dll)
├── alertmanager.yml        ← konfigurasi notifikasi Discord
├── prometheus-data/        ← data time series (otomatis)
└── grafana-data/           ← dashboard & config Grafana (otomatis)
```

---

## Ringkasan Alert

| Alert | Kondisi | Severity | Delay |
|-------|---------|----------|-------|
| `NodeDown` | Node tidak bisa diakses | critical | 30 detik |
| `NodeIsolated` | Peer count = 0 | critical | 1 menit |
| `PeerCountLow` | Peer count < 2 | warning | 2 menit |
| `BlockNotProgressing` | Block tidak bertambah | critical | 5 menit |
| `BlockBehind` | Tertinggal > 10 blok | warning | 2 menit |
| `TxPoolPendingHigh` | Pending tx > 100 | warning | 5 menit |

---

*Dokumen ini merupakan panduan setup monitoring untuk tugas Sistem Komputasi Terdistribusi Kelas A.*
*Node monitoring dijalankan di VM-4 (K4 – Universitas Sumatera Utara).*
## Verifikasi

```bash
# Cek Prometheus bisa scrape Geth
curl -s http://localhost:9090/api/v1/targets | python3 -m json.tool | grep -E "health|job"

# Cek alert rules valid
docker exec prometheus promtool check rules /etc/prometheus/alert.rules.yml

# Cek peer count node kamu
curl -s -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"net_peerCount","params":[],"id":1}'
```

---

## Test Alert (Simulasi Node Mati)

### Opsi 1 — Stop Geth sementara
```bash
pkill geth
# Tunggu 30 detik → notif Discord masuk
# Jalankan lagi Geth → notif resolved masuk
```

### Opsi 2 — Fire alert manual (tanpa matikan Geth)
```bash
curl -X POST http://localhost:9093/api/v1/alerts \
  -H "Content-Type: application/json" \
  -d '[{
    "labels": {
      "alertname": "NodeDown",
      "node": "VM-4",
      "kelompok": "K4",
      "severity": "critical"
    },
    "annotations": {
      "summary": "Node VM-4 (K4) MATI"
    }
  }]'
```

Notifikasi Discord langsung masuk tanpa perlu matikan apapun.

---

## Struktur File

```
~/case-base/monitoring/
├── prometheus.yml          ← konfigurasi scrape semua node
├── alert.rules.yml         ← aturan alert (NodeDown, BlockStuck, dll)
├── alertmanager.yml        ← konfigurasi notifikasi Discord
├── prometheus-data/        ← data time series (otomatis)
└── grafana-data/           ← dashboard & config Grafana (otomatis)
```

---

## Ringkasan Alert

| Alert | Kondisi | Severity | Delay |
|-------|---------|----------|-------|
| `NodeDown` | Node tidak bisa diakses | critical | 30 detik |
| `NodeIsolated` | Peer count = 0 | critical | 1 menit |
| `PeerCountLow` | Peer count < 2 | warning | 2 menit |
| `BlockNotProgressing` | Block tidak bertambah | critical | 5 menit |
| `BlockBehind` | Tertinggal > 10 blok | warning | 2 menit |
| `TxPoolPendingHigh` | Pending tx > 100 | warning | 5 menit |

---

*Dokumen ini merupakan panduan setup monitoring untuk tugas Sistem Komputasi Terdistribusi Kelas A.*
*Node monitoring dijalankan di VM-4 (K4 – Universitas Sumatera Utara).*

