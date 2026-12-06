# Zabbix Monitoring Lab

A multi-version **Zabbix** (5.0, 7.0, 8.0) and **Grafana** monitoring lab powered by Docker Compose. Designed for testing external scripts, templates, and integrations across multiple Zabbix major releases simultaneously with zero-click authentication.

## Key Features

* **Multi-Version Zabbix Stack**: Runs Zabbix **5.0**, **7.0**, and **8.0** side-by-side on a single shared PostgreSQL 17 instance (`zabbix5`, `zabbix7`, `zabbix8` databases).
* **Single Entry Point & Zero-Click Login**: Nginx routes all traffic through `http://127.0.0.1:8051`:
  * **Grafana** opens directly with anonymous `Admin` access and a custom home dashboard linking to all Zabbix instances.
  * **Zabbix Web UIs** log you in automatically without browser prompts via Nginx-injected HTTP Basic Auth headers paired with Zabbix native HTTP authentication (`db-init` configures `http_auth_enabled=1` and `http_case_sensitive=0` across all three schemas).
* **Pre-Configured Grafana Integration**: Automatically provisions the `alexanderzobnin-zabbix-app` plugin (`v6.11.0`) and connects all three Zabbix APIs as datasources (`Zabbix 8` set as default).
* **Shared Agent & Network Isolation**: Each Zabbix version runs in its own isolated Docker bridge network (`zbx5`, `zbx7`, `zbx8`). A single `zabbix-agent2` container serves passive checks for the default `"Zabbix server"` host across all three instances, automatically re-pointed from `127.0.0.1` to `shared-agent` during database initialization.
* **Python Virtualenv for External Scripts**: Custom Zabbix server images include Python 3 and an isolated `/opt/venv` pre-populated from `externalscripts/requirements.txt`.

## Architecture & Routing

All external access is bound strictly to `127.0.0.1:${HOME_PORT}` (default `8051`):

| URL Path | Target Service | Notes |
| :--- | :--- | :--- |
| `/` | Redirects to `/grafana/` | Landing page with links to all Zabbix instances |
| `/grafana/` | `grafana:3000` | Served from subpath; anonymous Admin enabled |
| `/zabbix5/` | `zabbix5-web:8080` | Zabbix 5.0 Web UI (auto-login as `Admin`) |
| `/zabbix7/` | `zabbix7-web:8080` | Zabbix 7.0 Web UI (auto-login as `Admin`) |
| `/zabbix8/` | `zabbix8-web:8080` | Zabbix 8.0 Web UI (auto-login as `Admin`) |

## Repository Structure

```text
.
├── docker/
│   ├── db-init.sh              # One-shot script enabling HTTP auth & re-pointing Zabbix server agent interfaces
│   ├── grafana.Dockerfile      # Grafana image with pre-installed Zabbix plugin
│   └── zabbix.Dockerfile       # Zabbix server image with Python 3 & /opt/venv
├── externalscripts/
│   ├── README.md               # Documentation for custom external check scripts
│   └── requirements.txt        # Python dependencies installed into Zabbix server containers
├── grafana/
│   ├── dashboards/home.json    # Default Grafana home dashboard
│   └── provisioning/           # Auto-configured datasources, plugins, and dashboard providers
├── nginx/
│   └── default.conf            # Reverse proxy & zero-click Basic Auth header injection
├── .env                        # Image versions, credentials, and port configuration
└── compose.yaml                # Multi-service Docker Compose definition
```

## Prerequisites

* [Docker](https://docker.com) (Engine 24.0+)
* [Docker Compose](https://docker.com) (v2.20+)

## Quick Start

1. **Clone the repository:**

   ```bash
   git clone https://github.com
   cd zabbix-monitoring-lab
   ```

2. **(Optional) Review `.env`:**
   Adjust `HOME_PORT` (default `8051`), image tags (`ZABBIX5_TAG`, `ZABBIX7_TAG`, `ZABBIX8_TAG`), or credentials if needed.

3. **Build and start the lab:**

   ```bash
   docker compose up -d --build
   ```

4. **Wait for schema initialization:**
   On first boot, each Zabbix server initializes its PostgreSQL database, and the `db-init` container waits for all three schemas before enabling zero-click login. You can monitor progress via:

   ```bash
   docker compose logs -f db-init
   ```

5. **Open the lab:**
   Navigate to [http://127.0.0.1:8051](http://127.0.0.1:8051) in your browser.

## Customizing Credentials

* **Zabbix Web UI (`Admin` / `zabbix`):**
  Zero-click login relies on Nginx passing `Authorization: Basic YWRtaW46emFiYml4` (`base64("admin:zabbix")`). If you change the `Admin` password in Zabbix, update this Base64 string in `nginx/default.conf` as well as `ZABBIX<N>_API_PASSWORD` in `.env` so Grafana datasources remain connected.
* **Grafana & PostgreSQL:**
  Configured via `DB_PASSWORD`, `GRAFANA_ADMIN_USER`, and `GRAFANA_ADMIN_PASSWORD` in `.env`.

## Common Operations

* **Rebuild Zabbix server images after updating `externalscripts/requirements.txt`:**

  ```bash
  docker compose build zabbix5-server zabbix7-server zabbix8-server
  docker compose up -d
  ```

* **View logs for a specific Zabbix version:**

  ```bash
  docker compose logs -f zabbix8-server zabbix8-web
  ```

* **Stop the lab (preserve databases and Grafana state):**

  ```bash
  docker compose down
  ```

* **Full reset (wipe PostgreSQL and Grafana volumes):**

  ```bash
  docker compose down -v
  ```

## License

This project is licensed under the [MIT License](LICENSE).
