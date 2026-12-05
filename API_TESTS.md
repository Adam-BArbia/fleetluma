# FleetLuma API smoke tests

Use only against your local instance or an authorized test deployment. Requests
that submit reports, create pairings, change alert rules, or revoke hosts mutate
data. Use test IDs and tokens; never paste credentials into this file.

## Setup

Run the local SQLite API from `backend/` with
`python -m uvicorn fleetluma_backend.app:app --host 127.0.0.1 --port 8001`.
In PowerShell, set the API address and IDs for your test instance:

```powershell
$API = "http://127.0.0.1:8001"
$HOST_ID = "<host-uuid>"
$SERVICE_ID = "<service-uuid>"
$WORKSPACE_ID = "<workspace-uuid>"
$RULE_ID = "<rule-uuid>"
$INCIDENT_ID = "<incident-uuid>"
$PAIRING_ID = "<pairing-uuid>"
```

The local API accepts operator reads without a JWT. Cloud operator routes need
`-H "Authorization: Bearer $env:FLEETLUMA_OPERATOR_TOKEN"`; agent reports use
`$env:FLEETLUMA_AGENT_TOKEN`. Do not send agent tokens to operator routes.
FastAPI docs are at `/docs` and the schema at `/openapi.json`.

## Copy-paste URLs for the current local demo

These IDs were read from the local demo API. Local read routes need no operator
JWT. Use `GET` for the URLs below; the agent report URL is a `POST` and still
requires the agent bearer token and JSON body shown later.

```text
http://127.0.0.1:8001/docs
http://127.0.0.1:8001/openapi.json
http://127.0.0.1:8001/api/v1/hosts
http://127.0.0.1:8001/api/v1/services
http://127.0.0.1:8001/api/v1/agent/reports
```

**Demo Windows Host** (`3631f41f-694a-43dd-83e9-646d57bb6421`):

```text
http://127.0.0.1:8001/api/v1/hosts/3631f41f-694a-43dd-83e9-646d57bb6421
http://127.0.0.1:8001/api/v1/hosts/3631f41f-694a-43dd-83e9-646d57bb6421/history?window=15m
http://127.0.0.1:8001/api/v1/hosts/3631f41f-694a-43dd-83e9-646d57bb6421/history?window=1h
http://127.0.0.1:8001/api/v1/hosts/3631f41f-694a-43dd-83e9-646d57bb6421/history?window=24h
http://127.0.0.1:8001/api/v1/hosts/3631f41f-694a-43dd-83e9-646d57bb6421/processes
```

**Demo Windows Host Live** (`c7c201f6-19bf-4cec-bf27-deda1db4b998`):

```text
http://127.0.0.1:8001/api/v1/hosts/c7c201f6-19bf-4cec-bf27-deda1db4b998
http://127.0.0.1:8001/api/v1/hosts/c7c201f6-19bf-4cec-bf27-deda1db4b998/history?window=15m
http://127.0.0.1:8001/api/v1/hosts/c7c201f6-19bf-4cec-bf27-deda1db4b998/history?window=1h
http://127.0.0.1:8001/api/v1/hosts/c7c201f6-19bf-4cec-bf27-deda1db4b998/history?window=24h
http://127.0.0.1:8001/api/v1/hosts/c7c201f6-19bf-4cec-bf27-deda1db4b998/processes
```

**Service check history** (all supported windows):

```text
Demo HTTP - Healthy, 15m: http://127.0.0.1:8001/api/v1/services/29922ead-ef6f-4409-93f6-37ee1a6b88c3/checks?window=15m
Demo HTTP - Healthy, 1h: http://127.0.0.1:8001/api/v1/services/29922ead-ef6f-4409-93f6-37ee1a6b88c3/checks?window=1h
Demo HTTP - Healthy, 24h: http://127.0.0.1:8001/api/v1/services/29922ead-ef6f-4409-93f6-37ee1a6b88c3/checks?window=24h
Demo HTTP - Simulated 503, 15m: http://127.0.0.1:8001/api/v1/services/f8911f3e-f04c-471c-bf33-44220eecb3b9/checks?window=15m
Demo HTTP - Simulated 503, 1h: http://127.0.0.1:8001/api/v1/services/f8911f3e-f04c-471c-bf33-44220eecb3b9/checks?window=1h
Demo HTTP - Simulated 503, 24h: http://127.0.0.1:8001/api/v1/services/f8911f3e-f04c-471c-bf33-44220eecb3b9/checks?window=24h
Local FleetLuma API, 15m: http://127.0.0.1:8001/api/v1/services/550d7ab2-c68e-4dce-a13b-2e6ca2424b55/checks?window=15m
Local FleetLuma API, 1h: http://127.0.0.1:8001/api/v1/services/550d7ab2-c68e-4dce-a13b-2e6ca2424b55/checks?window=1h
Local FleetLuma API, 24h: http://127.0.0.1:8001/api/v1/services/550d7ab2-c68e-4dce-a13b-2e6ca2424b55/checks?window=24h
Remote HTTP probe - httpbin, 15m: http://127.0.0.1:8001/api/v1/services/49c0b111-e33f-4fd8-85b6-4e5911ea64a8/checks?window=15m
Remote HTTP probe - httpbin, 1h: http://127.0.0.1:8001/api/v1/services/49c0b111-e33f-4fd8-85b6-4e5911ea64a8/checks?window=1h
Remote HTTP probe - httpbin, 24h: http://127.0.0.1:8001/api/v1/services/49c0b111-e33f-4fd8-85b6-4e5911ea64a8/checks?window=24h
```

`GET /health` and the pairing/alert routes are cloud-only; they are not
available on this local SQLite API.

## Core routes

| Request | Notes |
|---|---|
| `GET /health` | Cloud entrypoint only; checks database readiness. |
| `POST /api/v1/agent/reports` | Agent bearer token; JSON body below; returns `202`. |
| `GET /api/v1/hosts` | Cloud pairing mode also requires `?workspace_id=$WORKSPACE_ID`. |
| `GET /api/v1/hosts/$HOST_ID` | One host and its latest metrics. |
| `GET /api/v1/hosts/$HOST_ID/history?window=15m` | Repeat with `1h` and `24h`. |
| `GET /api/v1/hosts/$HOST_ID/processes` | Latest process snapshot. |
| `GET /api/v1/services` | Cloud pairing mode also requires `?workspace_id=$WORKSPACE_ID`. |
| `GET /api/v1/services/$SERVICE_ID/checks?window=1h` | Repeat with `15m` and `24h`. |

Example requests:

```powershell
curl.exe -i "$API/docs"
curl.exe -i "$API/openapi.json"
curl.exe -i "$API/api/v1/hosts"
curl.exe -i "$API/api/v1/hosts/$HOST_ID/history?window=24h"
curl.exe -i "$API/api/v1/hosts/$HOST_ID/processes"
curl.exe -i "$API/api/v1/services"
curl.exe -i "$API/api/v1/services/$SERVICE_ID/checks?window=1h"

curl.exe -i -X POST "$API/api/v1/agent/reports" `
  -H "Authorization: Bearer $env:FLEETLUMA_AGENT_TOKEN" `
  -H "Content-Type: application/json" `
  --data-raw '{"sampled_at":"2026-12-05T12:00:00Z","metrics":{"cpu_pct":17.4,"ram_used_bytes":536870912,"ram_total_bytes":2147483648,"disk_path":"C:","disk_used_bytes":1073741824,"disk_total_bytes":10737418240},"processes":[{"pid":1234,"name":"demo-worker","cpu_pct":2.5,"memory_bytes":67108864}]}'
```

For cloud operator reads, add this header to the relevant `GET` requests:

```powershell
-H "Authorization: Bearer $env:FLEETLUMA_OPERATOR_TOKEN"
```

## Optional cloud-only routes

Pairing routes are mounted only when pairing and workspace enforcement are
enabled. Alert routes additionally require `FLEETLUMA_ALERTS_ENABLED=true`.
They are not part of the local SQLite app.

| Request | Required query/body |
|---|---|
| `POST /api/v1/agent/pairings` | `{"hostname":"demo-pc","platform":"windows","agent_version":"0.1.0","report_token_sha256":"<64 lowercase hex chars>","capabilities":[]}` |
| `POST /api/v1/agent/pairings/token` | `{"device_code":"<device-code-from-create>"}` |
| `POST /api/v1/agent/pairings/cancel` | Same `device_code`; returns `204`. |
| `GET /api/v1/operator/workspaces` | Operator JWT. |
| `POST /api/v1/operator/pairings/resolve` | `{"user_code":"<user-code-from-create>"}` |
| `POST /api/v1/operator/pairings/$PAIRING_ID/approve` | `{"workspace_id":"$WORKSPACE_ID"}` |
| `POST /api/v1/operator/pairings/$PAIRING_ID/deny` | Operator JWT; returns `204`. |
| `GET /api/v1/operator/hosts?workspace_id=$WORKSPACE_ID` | Operator JWT. |
| `PATCH /api/v1/operator/hosts/$HOST_ID` | `{"name":"Demo host"}` |
| `POST /api/v1/operator/hosts/$HOST_ID/revoke` | Operator JWT. |
| `GET /api/v1/operator/device-audit?workspace_id=$WORKSPACE_ID&limit=50` | Operator JWT; limit 1–100. |
| `GET /api/v1/alerts/rules?workspace_id=$WORKSPACE_ID` | Operator JWT. |
| `POST /api/v1/alerts/rules` | `{"workspace_id":"$WORKSPACE_ID","host_id":"$HOST_ID","metric":"cpu_pct","threshold_pct":80,"consecutive_required":2}` |
| `PATCH /api/v1/alerts/rules/$RULE_ID` | Any of `threshold_pct`, `consecutive_required`, `enabled`. |
| `DELETE /api/v1/alerts/rules/$RULE_ID` | Archives the rule. |
| `GET /api/v1/alerts/incidents?workspace_id=$WORKSPACE_ID` | Operator JWT. |
| `POST /api/v1/alerts/incidents/$INCIDENT_ID/acknowledge` | Operator JWT; incident must be open. |

Useful validation checks: an agent report without its bearer token should
return `401`; an unsupported history/check window should return `422`; and an
unknown host or service ID should return `404`.

## Reporting and display rules

- The agent reports host metrics every 10 seconds by default; configure
  `FLEETLUMA_INTERVAL_SECONDS` from 2 to 3600 seconds. A process snapshot is
  included about every 30 seconds and contains at most the top 10 processes,
  sorted by CPU and then memory.
- A process is highlighted **HIGH CPU** at `cpu_pct >= 50%` and **HIGH RAM**
  at `memory_bytes >= 1 GiB` (1,073,741,824 bytes). These are independent
  flags. Process CPU is per-process and can exceed 100% on multi-core systems;
  it is not the host-wide CPU percentage.
- Host-wide resource warnings apply only to connected hosts: CPU `>= 80%`,
  RAM `>= 85%`, or disk `>= 90%`. RAM and disk percentages are derived from
  used bytes divided by total bytes.
- A host with no report is `PENDING`; it becomes `STALE` more than 35 seconds
  after its last report. A service with no check or a check at least 10 minutes
  old displays as `UNKNOWN`. The service checker runs every 20 seconds by
  default (`FLEETLUMA_CHECK_INTERVAL_SECONDS`, 5–3600).
- A service check is healthy for HTTP status codes 200–399; 4xx/5xx responses
  are unhealthy. History endpoints accept only `15m`, `1h`, or `24h`.
