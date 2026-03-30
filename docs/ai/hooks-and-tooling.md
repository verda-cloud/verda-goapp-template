# Hooks and tooling

## Post-generation hook

**File:** [`hooks/post.sh`](../../hooks/post.sh)

- Runs in the generated output directory (`cd "$VERDA_GEN_OUTPUT_DIR"`).
- Executes **`go mod tidy`** when `go.mod` exists.
- Listed under **`verda-gen.yaml`** `hooks.post`; the entire **`hooks/`** tree is in **`template.ignore`**, so it is **not** part of generated repos.

Generated applications should use **`githooks/`** + `make hooks.install` for git hooks (see `README.md.tmpl`).

## Smoke tests

**File:** [`test/run.sh`](../../test/run.sh)

- Invokes **`verdactl gen new`** with `--path` pointing at this template and writes to **`tmp/<name>/`**.
- Expects **`verdactl`** at `../verdactl/bin/verdactl` by default, or **`VERDACTL`** env override, or `verdactl` on `PATH`.
- **`test/`** and **`tmp/`** are in **`template.ignore`** — they never ship to end users’ generated projects.

Typical outputs (see [`test/README.md`](../../test/README.md)):

| Directory | Exercises |
|-----------|-----------|
| `tmp/webapp-gin` | webapp + gin + observability + MIT |
| `tmp/webapp-http` | webapp + http + no observability + no license file |
| `tmp/cli-tool` | cli + sample commands |
| `tmp/cli-minimal` | cli without greet |

## Local development tip

After editing templates, run **`./test/run.sh`** and inspect **`tmp/`** to verify rendering. The folder is gitignored.
