# Envoy RBAC Shadow Rules + Traces Example

Demonstrates how Envoy's RBAC filter shadow rules can expose authorization decision metadata (policy ID, allow/deny result) as custom tags on trace spans, queryable via Tempo.

## How it works

- Envoy is configured with RBAC enforcement rules AND identical shadow rules
- Shadow rules populate dynamic metadata under `envoy.filters.http.rbac` (`shadow_engine_result`, `shadow_effective_policy_id`)
- HCM tracing `custom_tags` pull those metadata fields onto trace spans as `rbac.decision` and `rbac.policy_id`
- Tempo collects traces via OTLP gRPC

## Prerequisites

- Docker and Docker Compose

## Run

```bash
docker compose up
```

Wait a few seconds for services to start, then make some requests:

```bash
# This request is allowed by RBAC
curl -v localhost:10000/allowed

# This request is denied by RBAC (returns 403)
curl -v localhost:10000/denied
```

## Query traces

Wait a few seconds for traces to flush to Tempo, then:

```bash
./query-traces.sh
```

This queries the Tempo API and shows the `rbac.decision` and `rbac.policy_id` attributes on each span.

You can also query Tempo directly:

```bash
# Search for traces
curl -s 'http://localhost:3200/api/search?q={resource.service.name="envoy-rbac-demo"}&limit=5' | jq .

# Fetch a specific trace by ID
curl -s http://localhost:3200/api/traces/<trace-id> | jq .
```

## Cleanup

```bash
docker compose down
```
