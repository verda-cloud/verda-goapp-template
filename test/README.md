# Template smoke tests

Generates sample projects into **`../tmp/`** (repo root) so you can inspect exactly what `verdactl gen new` produces from this template.

## Prerequisites

- Built `verdactl` binary, either:
  - **Default:** `../verdactl/bin/verdactl` (sibling repo under `verda-clis/`), or
  - **Override:** `export VERDACTL=/path/to/verdactl`

## Run

From the **template repo root** (`verda-goapp-template/`):

```bash
./test/run.sh
```

Or:

```bash
bash test/run.sh
```

## Output

After a successful run you get:

| Directory | What it tests |
|-----------|----------------|
| `tmp/webapp-gin/` | `webapp` + `gin` + observability + MIT license |
| `tmp/webapp-http/` | `webapp` + `http` + no observability + no license file |
| `tmp/cli-tool/` | `cli` + sample `greet` command |
| `tmp/cli-minimal/` | `cli` without `greet` |

The `tmp/` folder is gitignored; it is only for local inspection.

## Note on `go mod tidy`

Generation runs `go mod tidy` automatically. If `github.com/verda-cloud/verdagostack` is not reachable from your machine, you may see warnings—that does not affect the **file tree** written by the template.
