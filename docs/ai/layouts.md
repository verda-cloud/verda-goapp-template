# Generated layouts (conceptual)

This is a **compressed** view. For file-level detail, see **`requirements.md`** and the **`tmp/`** outputs from **`test/run.sh`**.

## Webapp (`app_type=webapp`)

- **Entry:** `cmd/{{.AppName}}/main.go` → app wiring in `cmd/{{.AppName}}/app/` (`server.go`, `options/options.go`).
- **Implementation:** `internal/{{.AppName}}/server.go` and, depending on `server_type`, `handler/`, `service/`, or proto/API assets.
- **Config:** `configs/{{.AppName}}.yaml` when that path is included for the variant.

### `server_type` (high level)

| Value | Typical focus |
|-------|----------------|
| `gin` | Gin engine, middleware, sample handler. |
| `http` | `net/http` style server (no Gin). |
| `grpc` | gRPC server, protobuf, buf toolchain where present. |
| `grpc-gateway` | gRPC plus HTTP gateway; broader options struct. |

Observability flags and option structs are documented in **`requirements.md`** (search for “Server types”).

## CLI (`app_type=cli`)

- **Entry:** `cmd/{{.AppName}}/main.go` → `NewRootCommand().Execute()`.
- **Commands:** `internal/{{.AppName}}/cmd/` (`cmd.go`, `helper.go`, `version/`, optional `greet/`).
- **Shared:** `internal/{{.AppName}}/options/`, `cmd/util/` (factory, iostreams, templates, helpers).

`with_sample_commands=false` removes the sample `greet` command via **`verda-gen.yaml`** conditionals.

## Makefile and docs

- **`Makefile.tmpl`** — webapp adds `run` target; CLI does not.
- **`README.md.tmpl`** — generated project README; the template repo keeps **no** root `README.md` by design.
