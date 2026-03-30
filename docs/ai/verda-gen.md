# verda-gen.yaml — generation contract

## Role

[`verda-gen.yaml`](../../verda-gen.yaml) is the machine-readable contract for:

- Template **description**
- **exclude** — globs skipped during template processing (e.g. `command_groups.go` handled specially)
- **ignore** — paths **not** copied into generated projects (template-only assets)
- **placeholders** — interactive prompts or `--define` keys
- **conditionals** — `when:` expressions that add **additional** `ignore` globs to trim irrelevant files per choice

## Placeholders (summary)

| Key | Meaning |
|-----|---------|
| `app_type` | `webapp` or `cli` |
| `server_type` | `gin`, `http`, `grpc`, `grpc-gateway` (webapp) |
| `description` | Project description string |
| `with_observability` | OpenTelemetry + Prometheus-style wiring (webapp) |
| `with_sample_commands` | Sample `greet` command (cli) |
| `license` | `Apache-2.0`, `MIT`, or `none` |

Exact defaults and prompts live in the YAML file.

## Conditionals (how paths are trimmed)

- **`app_type == "cli"`** — drops webapp-only trees: `cmd/.../app/`, server/handler/service/proto/configs as listed in the file.
- **`app_type == "webapp"`** — drops CLI command tree under `internal/.../cmd/` and CLI `options/` where applicable.
- **`server_type`** — further removes gin-only, http-only, or grpc stacks (handlers, buf files, etc.) per block in [`verda-gen.yaml`](../../verda-gen.yaml).

When adding a new template path, **update the relevant `conditionals` `ignore` entries** so each combination stays consistent.

## Hooks

`hooks.post` runs **`hooks/post.sh`** after generation (requires `verdactl gen new --allow-hooks` or your tool’s equivalent). See [hooks-and-tooling.md](hooks-and-tooling.md).
