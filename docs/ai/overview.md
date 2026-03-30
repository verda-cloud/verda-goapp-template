# Overview

**verda-goapp-template** is a **verdactl** template repository. It does not `go build` as a single application at the template root in the same way a normal Go module does; instead, **`verdactl gen new`** processes Go templates and writes a new project tree.

## Stack

- **Runtime patterns** come from **verdastack** (`pkg/app`, `pkg/server`, `pkg/options`, `pkg/otel`, `pkg/log`, etc., depending on choices).
- **Generation** is driven by **`verda-gen.yaml`** plus `*.tmpl` files and directories named with `{{.AppName}}` placeholders.

## Outputs

| `app_type` | Result |
|------------|--------|
| `webapp` | HTTP/gRPC server using verdastack app lifecycle (`NewApp`, `Run`, graceful shutdown). |
| `cli` | Cobra CLI with factory + IOStreams patterns; no `cmd/.../app/` server wiring. |

Reference implementations named in **`requirements.md`** (e.g. goapp-demo, verdactl) are the behavioral north star for generated code.

## Documentation layers

1. **`AGENTS.md`** (repo root) — short agent onboarding.  
2. **`docs/ai/`** — structured, searchable notes (this folder).  
3. **`requirements.md`** — complete requirements and server-type details.  

When in doubt, **`requirements.md`** wins for depth; **`verda-gen.yaml`** wins for what files are actually included or ignored.
