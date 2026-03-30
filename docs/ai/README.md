# AI knowledge index — verda-goapp-template

Use this table to jump to the right doc or to grep by **keywords** (topic + synonyms).

| Topic | Keywords | Document |
|-------|----------|----------|
| Repo purpose, verdactl, verdastack, not a standalone app | template, scaffold, generate | [overview.md](overview.md) |
| `verda-gen.yaml`, placeholders, `--define`, ignore, exclude, conditionals | prompts, app_type, server_type, webapp, cli | [verda-gen.md](verda-gen.md) |
| Webapp vs CLI, gin, http, grpc, grpc-gateway, folders | main.go, cobra, NewApp, Serve | [layouts.md](layouts.md) |
| `hooks/post.sh`, `VERDA_GEN_OUTPUT_DIR`, `go mod tidy` | post hook, generation | [hooks-and-tooling.md](hooks-and-tooling.md) |
| `test/run.sh`, `tmp/`, smoke tests, verdactl path | VERDACTL, regression | [hooks-and-tooling.md](hooks-and-tooling.md) |
| Full product requirements, deep dives | requirements, specification | [../../requirements.md](../../requirements.md) |

**Quick file map (template root)**

- `verda-gen.yaml` — generation metadata and conditional file sets  
- `requirements.md` — long-form requirements (human + AI reference)  
- `hooks/post.sh` — post-generation hook (not copied to output)  
- `test/run.sh` — smoke generation into `tmp/`  
- `*.tmpl`, `cmd/{{.AppName}}/`, `internal/{{.AppName}}/` — scaffold sources  
