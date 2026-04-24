# AI agent guide — verda-goapp-template

This repository is a **verdactl project template** (not a runnable Go app by itself). It renders into production-style Go applications using [verdastack](https://github.com/verda-cloud/verdagostack) when users run `verdactl gen new` (or equivalent).

## Start here

| Goal | Read |
|------|------|
| Full spec (placeholders, server types, CLI layout) | [`requirements.md`](requirements.md) |
| Searchable topic index and keywords | [`docs/ai/README.md`](docs/ai/README.md) |
| Generation config (prompts, ignores, conditionals) | [`verda-gen.yaml`](verda-gen.yaml) |
| Post-generate hook (`go mod tidy`) | [`hooks/post.sh`](hooks/post.sh) |

## Mental model

1. **Source of truth for scaffolding** — Files under `cmd/{{.AppName}}/`, `internal/{{.AppName}}/`, etc. use Go template syntax (`.tmpl` files and text/template conditionals).
2. **Two app architectures** — `app_type=webapp` (long-running server, `app.NewApp().Run()`) vs `app_type=cli` (cobra, exit after command).
3. **Webapp server variants** — `server_type`: `gin`, `http`, `grpc`, `grpc-gateway` (see `verda-gen.yaml` `conditionals` for which paths are omitted).
4. **Not shipped with generated apps** — `verda-gen.yaml` lists `ignore`: `verda-gen.yaml`, `hooks/`, `requirements.md`, `test/`, `tmp/`. The `hooks/` directory is only for verdactl; generated repos use `githooks/` for git hooks.

## Editing templates safely

- Prefer changing **`.tmpl` files** and **`verda-gen.yaml`** together when adding/removing paths.
- **`command_groups.go`** is excluded from template processing (`exclude` in `verda-gen.yaml`) — copy changes manually if that file must stay in sync across variants.
- After changes, run **`./test/run.sh`** from the template root (needs `verdactl`) to refresh `tmp/*` sample outputs and catch render errors.

## Conventions

- Placeholders are defined in `verda-gen.yaml` under `placeholders:`; users can pass `--define key=value`.
- Generated module path comes from `--module` (see `go.mod.tmpl`).
- Sample generated trees for local inspection: `tmp/webapp-gin`, `tmp/webapp-http`, `tmp/cli-tool`, `tmp/cli-minimal` (from `test/run.sh`; gitignored).

## Do not assume

- The root `README.md` documents **this template repo** for humans; `README.md.tmpl` is the README rendered into generated projects. Don't confuse the two.
- **grpc / grpc-gateway** assets may be described in `requirements.md` even if not every file exists yet in a given branch; trust `verda-gen.yaml` + glob under this repo for what is actually present.

For a structured keyword → document map, use [`docs/ai/README.md`](docs/ai/README.md).
