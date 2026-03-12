# Plan: Validate and Polish shadow-rule-traces-example

This repo is a standalone Docker Compose example demonstrating Envoy RBAC shadow rules exposing authorization decision metadata as trace span custom tags, collected by Tempo.

## What's already here

- `docker-compose.yaml` — Envoy + echo server + Tempo
- `envoy.yaml` — Envoy config with RBAC enforcement + shadow rules, HCM tracing custom_tags pulling `shadow_engine_result` and `shadow_effective_policy_id` from dynamic metadata
- `tempo.yaml` — minimal Tempo config with OTLP gRPC receiver and local storage
- `query-traces.sh` — queries Tempo API for recent traces and prints rbac.* span attributes
- `README.md` — setup/run/query instructions

## Task: Validate end-to-end

1. Run `docker compose up` and confirm all three containers start cleanly
2. Run `curl localhost:10000/allowed` — expect 200
3. Run `curl localhost:10000/denied` — expect 403
4. Wait a few seconds, run `./query-traces.sh`
5. Confirm the trace spans contain:
   - `rbac.decision: allowed` for the /allowed request
   - `rbac.decision: denied` for the /denied request
   - `rbac.policy_id: allow-path` for the allowed request
   - `rbac.policy_id: none` for the denied request (no policy matched)

## Likely issues to fix

- **Envoy tracing config**: The OpenTelemetry tracer config may need adjusting (e.g. `resource_detectors`, or the `random_sampling` field syntax may differ between Envoy versions). Check Envoy startup logs for config rejection.
- **Tempo readiness**: Tempo may need a moment to initialize. The query script should handle "no traces yet" gracefully (it does).
- **Shadow rules metadata keys**: Verify the exact metadata keys by checking Envoy debug logs (`--log-level debug`). The keys should be `shadow_engine_result` and `shadow_effective_policy_id` per Envoy docs, but confirm they appear in the trace output.
- **custom_tags timing**: custom_tags with metadata source type should resolve at span finalization (after filters have run). If the tags show up as "unknown", it means the metadata wasn't available when the tag was evaluated — investigate and fix.
- **jq parsing in query-traces.sh**: The Tempo trace response format may differ slightly. Adjust the jq queries if needed.

## Constraints

- Keep it simple — no Grafana, no K8s, just Docker Compose + curl
- The repo must be completely standalone — no dependencies on other repos
- README should have copy-pasteable commands that just work

## Context

This demonstrates a pattern relevant to kube-agentic-networking: making Envoy filter decisions (RBAC/authz) visible in traces. The same `custom_tags` mechanism works for the MCP filter's dynamic metadata (`envoy.filters.http.mcp`) to expose MCP method and tool name in traces.
