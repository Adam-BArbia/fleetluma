# FleetLuma FastAPI coordinator — FL-8

Implemented: authenticated agent ingestion, SQLite host registry, latest samples,
24-hour query window, top-process snapshot and heartbeat state.

## Install and run

Python 3.12 recommended. From `backend/`:

```bash
python -m pip install -r requirements-dev.txt
python -m pytest -q tests
python -m uvicorn fleetluma_backend.app:app --host 127.0.0.1 --port 8000
```

## Provision demo hosts (mandatory)

Set `FLEETLUMA_HOSTS_JSON` in your shell before starting Uvicorn.
It is a JSON array of objects with `id` (UUID), `name`, `os` (linux/windows),
and a **unique random token of at least 16 characters**. Use a secure token
generator such as `python -c "import secrets; print(secrets.token_urlsafe(32))"`.
This mapping is **server-side**; the agent report body contains no host ID.
Use `FLEETLUMA_DATABASE_PATH` to choose the SQLite path.

Do not commit or screenshot real tokens. Do not pass tokens through GitHub
Actions logs. Existing host token changes are rejected to avoid silent
identity replacement. `.env.example` is illustrative and is **not** auto-loaded.

## Run the cloud API locally with Supabase

Use the cloud ASGI entrypoint below, not `fleetluma_backend.app` (which uses
local SQLite). The API connects directly to the private Supabase PostgreSQL
schema and validates Supabase Auth JWTs. Set these variables in the backend
process environment:

| Variable | Required value |
| --- | --- |
| `FLEETLUMA_MODE` | `cloud` |
| `FLEETLUMA_DATABASE_URL` | Private Supabase transaction-pooler PostgreSQL URI; keep it server-side |
| `FLEETLUMA_SUPABASE_URL` | Public `https://<project-ref>.supabase.co` project URL |
| `FLEETLUMA_OPERATOR_IDS` | Comma-separated UUIDs of approved Supabase Auth users |
| `FLEETLUMA_WEB_ORIGINS` | `http://127.0.0.1:5173` for the local web frontend |

From `backend/`, run:

```powershell
python -m uvicorn api.index:app --host 127.0.0.1 --port 8000
```

The Flutter Web process separately needs `FLEETLUMA_CLOUD_MODE=true`,
`FLEETLUMA_API_BASE_URL=http://127.0.0.1:8000`, the same Supabase project URL,
and the public `FLEETLUMA_SUPABASE_PUBLISHABLE_KEY`. Never pass the database
URI, Supabase secret key, or agent token to Flutter.

An API bound to `127.0.0.1` is reachable only from this computer. Other agent
machines need a private trusted network route or a public HTTPS endpoint with
valid TLS; do not expose the API or agent tokens over public HTTP.

Core host reporting does not require the optional pairing or alerts features.
Keep `FLEETLUMA_PAIRING_ENABLED` and `FLEETLUMA_ALERTS_ENABLED` unset unless
their migrations, workspace enforcement, and pairing secret are configured.

For a phone or second computer on a *trusted lab LAN only*, bind Uvicorn to
`0.0.0.0` after allowing the firewall port and identifying the host's LAN IP.
The prototype uses cleartext HTTP with bearer credentials: never expose it
to untrusted networks; TLS + operator auth are mandatory outside the lab.

Service checker routes are deferred to FL-10. No agent installation, cloud
deployment, or remote commands are implemented here.
