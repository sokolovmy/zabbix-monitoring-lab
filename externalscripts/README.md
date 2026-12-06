# External Scripts

This directory is bind-mounted read-only into `/usr/lib/zabbix/externalscripts` across all three Zabbix server containers (`zabbix5-server`, `zabbix7-server`, `zabbix8-server`).

> **Git tracking note:** Local script files placed in this folder are ignored by `.gitignore` by default—only `README.md` and `requirements.txt` are tracked in Git.

## Python Environment

Each Zabbix server image (`docker/zabbix.Dockerfile`) builds an isolated Python virtual environment at `/opt/venv` and prepends `/opt/venv/bin` to `PATH`.

### Pre-installed Packages (`requirements.txt`)
* `py-zabbix` (`>=1.1.7`)
* `requests`
* `zabbix_utils` (`>=2.0.5`)

### Adding New Dependencies
1. Add the package to `externalscripts/requirements.txt` (ensure compatibility with the Python 3 version shipped in Alpine-based Zabbix 5.0, 7.0, and 8.0 images).
2. Rebuild and restart the server containers:
   ```bash
   docker compose up -d --build zabbix5-server zabbix7-server zabbix8-server
   ```

## Writing & Testing Scripts

1. **Shebang:** Use `#!/usr/bin/env python3` so scripts automatically resolve to `/opt/venv/bin/python3`.
2. **Permissions:** Ensure scripts have executable permissions on the host (since the directory is mounted read-only into the containers):
   ```bash
   chmod +x externalscripts/your_script.py
   ```
3. **Manual testing inside a container:**
   ```bash
   docker compose exec zabbix8-server /usr/lib/zabbix/externalscripts/your_script.py
   ```
