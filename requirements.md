# verda-goapp-template — Requirements

Template repository for `verdactl generate new`. Scaffolds production-ready Go applications using the [verdastack](https://github.com/verda-cloud/verdagostack) base library.

## Overview

The template generates two fundamentally different app architectures:

| `app_type` | Entry pattern | Lifecycle | Example |
|------------|---------------|-----------|---------|
| **webapp** | `app.NewApp().Run()` | Long-running server with graceful shutdown | apiserver, apigateway |
| **cli** | cobra `NewRootCommand().Execute()` | Execute subcommand and exit | demo-cli, verdactl |

For **webapp**, the user additionally selects a server type from `verdastack/pkg/server`.

> **Out of scope:** The template does **not** generate `docker-compose.yaml`, Tempo/Prometheus/Grafana sidecar configs, or a `Dockerfile` for the observability stack. In-app OTel + metrics remain when `with_observability` is true; add Compose, Helm, or platform tooling in your own repo if you want a bundled stack.

---

## Reference implementations

These existing projects serve as the source of truth for generated code patterns:

| Pattern | Reference |
|---------|-----------|
| Gin webapp | `goapp-demo/cmd/apiserver/` + `internal/apiserver/` |
| HTTP gateway | `goapp-demo/cmd/apigateway/` + `internal/apigateway/` |
| CLI app | `goapp-demo/cmd/demo-cli/` + `internal/demo-cli/` |
| CLI framework (verdactl-style) | `verdactl/internal/verdactl/cmd/` |
| verdastack app lifecycle | `verdastack/pkg/app/` |
| Server types | `verdastack/pkg/server/` |
| Options | `verdastack/pkg/options/` |
| OTel | `verdastack/pkg/otel/` |
| Logging | `verdastack/pkg/log/` |
| Version | `verdastack/pkg/version/` |

---

## Placeholders

These are defined in `verda-gen.yaml` and prompted interactively (or set via `--define`).

### Core placeholders

| Name | Type | Choices | Default | Description |
|------|------|---------|---------|-------------|
| `app_type` | string | `webapp`, `cli` | `webapp` | Application architecture |
| `description` | string | — | `"A new Go service"` | Short project description |
| `with_observability` | bool | — | `true` | Include OTel tracing, Prometheus metrics, observability server |
| `license` | string | `Apache-2.0`, `MIT`, `none` | `Apache-2.0` | License file to include |

### Webapp-only placeholders

Only prompted when `app_type == "webapp"`:

| Name | Type | Choices | Default | Description |
|------|------|---------|---------|-------------|
| `server_type` | string | `gin`, `http`, `grpc`, `grpc-gateway` | `gin` | Server implementation from `verdastack/pkg/server` |

> **Note:** `kratos` is available in verdastack but is an advanced use case. Defer to v2 of the template.

### CLI-only placeholders

Only prompted when `app_type == "cli"`:

| Name | Type | Choices | Default | Description |
|------|------|---------|---------|-------------|
| `with_sample_commands` | bool | — | `true` | Include example subcommands (greet, version) to demonstrate patterns |

---

## Server types — what each generates

All server types use the same verdastack lifecycle:

```
main.go → app.NewApp(name, desc, WithOptions, WithRunFunc, WithOTel) → .Run()
    → ServerOptions.Flags() / Complete() / Validate()
    → Config() → NewServer(ctx) → server.Serve(ctx, srv)
```

### `gin` (default)

The most common choice for REST APIs.

**Generated code uses:**
- `server.NewGinServer(insecureOpts, secureOpts, engine)` → `server.GinServer`
- `*gin.Engine` with middleware (recovery, otelgin, ginmw.Observability)
- `options.InsecureServingOptions` for HTTP listen address
- Optional: `options.SecureServingOptions` for HTTPS

**Options struct:**
```go
type ServerOptions struct {
    HTTP          *options.InsecureServingOptions
    Observability *options.ObservabilityOptions    // if with_observability
    OTel          *otel.OTelOptions                // if with_observability
}
```

**Generated files:**
- `cmd/{{.AppName}}/app/server.go` — `NewApp()` with `WithOptions`, `WithRunFunc`, `WithOTel`
- `cmd/{{.AppName}}/app/options/options.go` — `ServerOptions` implementing `app.NamedFlagSetOptions`
- `internal/{{.AppName}}/server.go` — `Config`, `Server`, `NewServer()`, `Run()`, `newGinEngine()`
- `internal/{{.AppName}}/handler/handler.go` — sample Gin route handler
- `configs/{{.AppName}}.yaml` — default config file

### `http`

For plain `net/http` handlers without Gin.

**Generated code uses:**
- `server.NewHTTPServer(insecureOpts, secureOpts, handler)` → `server.HTTPServer`
- Standard `http.ServeMux` or custom `http.Handler`
- Same options pattern as Gin minus Gin-specific middleware

**Options struct:**
```go
type ServerOptions struct {
    HTTP          *options.InsecureServingOptions
    Observability *options.ObservabilityOptions    // if with_observability
    OTel          *otel.OTelOptions                // if with_observability
}
```

### `grpc`

For gRPC services with protobuf.

**Generated code uses:**
- `server.NewGRPCServer(grpcOpts, tlsOpts, serverOpts, registerBuilder)` → `(*server.GRPCServer, error)`
- `options.GRPCOptions` for listen address
- Optional `options.TLSOptions` for mTLS
- Health check + reflection registered automatically
- gRPC interceptors for OTel (if `with_observability`)

**Options struct:**
```go
type ServerOptions struct {
    GRPC          *options.GRPCOptions
    TLS           *options.TLSOptions              // optional
    Observability *options.ObservabilityOptions     // if with_observability
    OTel          *otel.OTelOptions                 // if with_observability
}
```

**Additional generated files:**
- `api/proto/{{.AppName}}/v1/{{.AppName}}.proto` — sample proto definition
- `internal/{{.AppName}}/service/service.go` — gRPC service implementation
- `buf.yaml` / `buf.gen.yaml` — buf configuration for proto generation

### `grpc-gateway`

For services that expose both gRPC and REST (HTTP→gRPC reverse proxy).

**Generated code uses:**
- `server.NewGRPCServer(...)` → `(*server.GRPCServer, error)` for the gRPC backend
- `server.NewGRPCGatewayServer(insecureOpts, grpcOpts, secureOpts, registerHandler)` → `(*server.GRPCGatewayServer, error)` for the HTTP gateway
- Both servers run concurrently in `Run()`

**Options struct:**
```go
type ServerOptions struct {
    HTTP          *options.InsecureServingOptions   // gateway HTTP listen
    GRPC          *options.GRPCOptions              // gRPC backend listen
    TLS           *options.TLSOptions               // optional
    Observability *options.ObservabilityOptions      // if with_observability
    OTel          *otel.OTelOptions                  // if with_observability
}
```

**Additional generated files:**
- Same proto files as `grpc`
- Gateway handler registration in server.go

---

## CLI app — what gets generated

CLI apps use cobra with the kubectl-style patterns from demo-cli / verdactl.

**Generated code uses:**
- `cobra.Command` tree with `NewRootCommand().Execute()`
- Factory pattern for shared resources
- IOStreams for testable I/O
- CommandGroups for organized help output
- Each subcommand follows `Options` + `Complete/Validate/Run`
- `verdastack/pkg/log` for logging
- `verdastack/pkg/version` for version info
- Viper for config file / env var resolution

**Generated layout:**
```
cmd/{{.AppName}}/
    main.go
internal/{{.AppName}}/
    cmd/
        cmd.go                   # root command + command groups
        helper.go                # viper initConfig
        util/
            factory.go           # Factory interface
            iostreams.go         # IOStreams
            templates.go         # LongDesc(), Examples()
            helpers.go           # CheckErr, UsageErrorf, etc.
            command_groups.go    # CommandGroups, SetUsageTemplate
        version/
            version.go           # version command
        greet/                   # sample command (if with_sample_commands)
            greet.go
    options/
        options.go               # shared root options
```

---

## Directory structure (full template tree)

```
verda-goapp-template/
    verda-gen.yaml                              # template config
    
    # Common files (all app types)
    go.mod.tmpl
    README.md.tmpl
    Makefile.tmpl
    .golangci.yaml
    .gitignore
    LICENSE.tmpl                                # conditional on license != "none"
    configs/{{.AppName}}.yaml.tmpl              # webapp only
    
    # Entry point (differs by app_type)
    cmd/{{.AppName}}/main.go.tmpl               # webapp: app.NewApp().Run()
                                                # cli:    NewRootCommand().Execute()
    
    # Webapp: app wiring
    cmd/{{.AppName}}/app/server.go.tmpl         # NewApp() with options + run func
    cmd/{{.AppName}}/app/options/options.go.tmpl # ServerOptions (varies by server_type)
    
    # Webapp: server implementation
    internal/{{.AppName}}/server.go.tmpl        # Config + Server + NewServer + Run
    internal/{{.AppName}}/handler/handler.go.tmpl   # gin/http: sample HTTP handler
    internal/{{.AppName}}/service/service.go.tmpl   # grpc: sample gRPC service impl
    
    # Webapp: gRPC proto (grpc / grpc-gateway only)
    api/proto/{{.AppName}}/v1/{{.AppName}}.proto.tmpl
    buf.yaml.tmpl
    buf.gen.yaml.tmpl
    
    # CLI: command tree
    internal/{{.AppName}}/cmd/cmd.go.tmpl
    internal/{{.AppName}}/cmd/helper.go.tmpl
    internal/{{.AppName}}/cmd/util/factory.go.tmpl
    internal/{{.AppName}}/cmd/util/iostreams.go.tmpl
    internal/{{.AppName}}/cmd/util/templates.go.tmpl
    internal/{{.AppName}}/cmd/util/helpers.go.tmpl
    internal/{{.AppName}}/cmd/util/command_groups.go.tmpl
    internal/{{.AppName}}/cmd/version/version.go.tmpl
    internal/{{.AppName}}/cmd/greet/greet.go.tmpl       # if with_sample_commands
    internal/{{.AppName}}/options/options.go.tmpl
    
    # Git hooks (copied into generated projects; optional: make hooks.install)
    githooks/
        pre-commit                              # sample pre-commit (go build, vet, golangci-lint, tests)

    # Template-only: verdactl post hook (NOT copied — see verda-gen.yaml ignore)
    hooks/
        post.sh                                 # runs go mod tidy during `verdactl gen new --allow-hooks`
```

---

## Conditional rules

### By `app_type`

| Condition | Ignore |
|-----------|--------|
| `app_type == "cli"` | `cmd/{{.AppName}}/app/`, `internal/{{.AppName}}/server.go.tmpl`, `internal/{{.AppName}}/handler/`, `internal/{{.AppName}}/service/`, `api/`, `buf.yaml.tmpl`, `buf.gen.yaml.tmpl`, `configs/` |
| `app_type == "webapp"` | `internal/{{.AppName}}/cmd/`, `internal/{{.AppName}}/options/` |

### By `server_type` (webapp only)

| Condition | Ignore |
|-----------|--------|
| `server_type == "gin"` | `internal/{{.AppName}}/service/`, `api/`, `buf.yaml.tmpl`, `buf.gen.yaml.tmpl` |
| `server_type == "http"` | `internal/{{.AppName}}/service/`, `internal/{{.AppName}}/handler/`, `api/`, `buf.yaml.tmpl`, `buf.gen.yaml.tmpl` |
| `server_type == "grpc"` | `internal/{{.AppName}}/handler/` |
| `server_type == "grpc-gateway"` | `internal/{{.AppName}}/handler/` |

### By `license`

| Condition | Ignore |
|-----------|--------|
| `license == "none"` | `LICENSE.tmpl` |

### By `with_sample_commands` (cli only)

| Condition | Ignore |
|-----------|--------|
| `with_sample_commands == false` | `internal/{{.AppName}}/cmd/greet/` |

---

## `verda-gen.yaml` (draft)

```yaml
template:
  description: "verdastack Go application template — web services and CLI tools"
  
  exclude:
    - "*.png"
    - "*.woff2"
    - "go.sum"
  
  ignore:
    - "verda-gen.yaml"
    - "hooks/"
    - ".git/"
    - "requirements.md"

placeholders:
  app_type:
    type: string
    prompt: "What type of application?"
    choices: ["webapp", "cli"]
    default: "webapp"
  
  server_type:
    type: string
    prompt: "Which server type? (webapp only)"
    choices: ["gin", "http", "grpc", "grpc-gateway"]
    default: "gin"
  
  description:
    type: string
    prompt: "Short description of your project"
    default: "A new Go service"
  
  with_observability:
    type: bool
    prompt: "Include OpenTelemetry tracing + Prometheus metrics?"
    default: true
  
  with_sample_commands:
    type: bool
    prompt: "Include sample subcommands? (cli only)"
    default: true
  
  license:
    type: string
    prompt: "License"
    choices: ["Apache-2.0", "MIT", "none"]
    default: "Apache-2.0"

conditionals:
  # CLI ignores
  - when: 'app_type == "cli"'
    ignore:
      - "cmd/{{.AppName}}/app/"
      - "internal/{{.AppName}}/server.go.tmpl"
      - "internal/{{.AppName}}/handler/"
      - "internal/{{.AppName}}/service/"
      - "api/"
      - "buf.yaml.tmpl"
      - "buf.gen.yaml.tmpl"
      - "configs/"
  
  # Webapp ignores CLI command tree
  - when: 'app_type == "webapp"'
    ignore:
      - "internal/{{.AppName}}/cmd/"
      - "internal/{{.AppName}}/options/"
  
  # Gin/HTTP: no proto or gRPC service
  - when: 'server_type == "gin"'
    ignore:
      - "internal/{{.AppName}}/service/"
      - "api/"
      - "buf.yaml.tmpl"
      - "buf.gen.yaml.tmpl"
  
  - when: 'server_type == "http"'
    ignore:
      - "internal/{{.AppName}}/service/"
      - "internal/{{.AppName}}/handler/"
      - "api/"
      - "buf.yaml.tmpl"
      - "buf.gen.yaml.tmpl"
  
  # gRPC: no HTTP handler (has gRPC service instead)
  - when: 'server_type == "grpc"'
    ignore:
      - "internal/{{.AppName}}/handler/"
  
  - when: 'server_type == "grpc-gateway"'
    ignore:
      - "internal/{{.AppName}}/handler/"
  
  # License
  - when: 'license == "none"'
    ignore:
      - "LICENSE.tmpl"
  
  # Sample commands (CLI)
  - when: 'with_sample_commands == false'
    ignore:
      - "internal/{{.AppName}}/cmd/greet/"

hooks:
  post:
    - "hooks/post.sh"
```

---

## Template file contents

This section specifies the exact content of every `.tmpl` file. All code is derived from `goapp-demo` (the reference implementation) with hardcoded names replaced by template variables.

### Template engine context

Available in all templates (from `verdactl/internal/generate/template/engine.go`):

```
{{.Module}}         — full Go module path (e.g., "github.com/verda-cloud/billing")
{{.AppName}}        — last segment of module (e.g., "billing")
{{.AppNameSnake}}   — snake_case (e.g., "billing_service")
{{.AppNamePascal}}  — PascalCase (e.g., "BillingService")
{{.AppNameKebab}}   — kebab-case (e.g., "billing-service")
{{.AppNameCamel}}   — camelCase (e.g., "billingService")
{{.GoVersion}}      — detected Go version (e.g., "1.25")
{{.Username}}       — current OS user
{{.Year}}           — current year
{{.Date}}           — current date (YYYY-MM-DD)
{{.Placeholders.app_type}}         — "webapp" or "cli"
{{.Placeholders.server_type}}      — "gin", "http", "grpc", "grpc-gateway"
{{.Placeholders.description}}      — user description string
{{.Placeholders.with_observability}} — true/false
{{.Placeholders.with_sample_commands}} — true/false
```

Template functions: `snakeCase`, `kebabCase`, `pascalCase`, `camelCase`, `titleCase`, `upper`, `lower`, `contains`, `now`.

---

### `go.mod.tmpl`

Based on `goapp-demo/go.mod`. Dependencies vary by app_type and server_type. The `go mod tidy` post-hook resolves the actual `go.sum`, so this only needs the `module` and `go` directives plus direct `require` entries.

```go
module {{.Module}}

go {{.GoVersion}}

require (
	github.com/verda-cloud/verdagostack v1.3.3
{{- if eq .Placeholders.app_type "webapp"}}
{{- if eq .Placeholders.server_type "gin"}}
	github.com/gin-gonic/gin v1.12.0
{{- if .Placeholders.with_observability}}
	go.opentelemetry.io/contrib/instrumentation/github.com/gin-gonic/gin/otelgin v0.60.0
{{- end}}
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}
	google.golang.org/grpc v1.79.3
	google.golang.org/protobuf v1.36.11
{{- if eq .Placeholders.server_type "grpc-gateway"}}
	github.com/grpc-ecosystem/grpc-gateway/v2 v2.28.0
{{- end}}
{{- end}}
{{- end}}
{{- if eq .Placeholders.app_type "cli"}}
	github.com/spf13/cobra v1.10.2
	github.com/spf13/pflag v1.0.10
	github.com/spf13/viper v1.21.0
{{- end}}
)
```

---

### `Makefile.tmpl`

Based on `goapp-demo/Makefile`, simplified to a single binary. Does **not** include `docker compose` / `infra.up` targets (see Overview — observability stack is out of scope for generation).

```makefile
OUTPUT_DIR ?= bin

.PHONY: all build clean lint lint.fix test hooks.install help
{{- if eq .Placeholders.app_type "webapp"}}
.PHONY: run
{{- end}}

## Build -------------------------------------------------------------------

all: build

build: ## Build the binary into bin/
	@echo "Building {{.AppName}} ..."
	@mkdir -p $(OUTPUT_DIR)
	@go build -o $(OUTPUT_DIR)/{{.AppName}} ./cmd/{{.AppName}}/

clean: ## Remove build artifacts
	@rm -rf $(OUTPUT_DIR)
{{- if eq .Placeholders.app_type "webapp"}}

## Run ---------------------------------------------------------------------

run: ## Run the server
	@go run ./cmd/{{.AppName}}/ -c configs/{{.AppName}}.yaml
{{- end}}

## Quality -----------------------------------------------------------------

lint: ## Run golangci-lint on all packages
	@golangci-lint run ./...

lint.fix: ## Run golangci-lint with auto-fix
	@golangci-lint run --fix ./...

test: ## Run all tests
	@go test ./...

## Git Hooks ---------------------------------------------------------------

hooks.install: ## Configure git to use githooks/ as the hooks directory
	@git config core.hooksPath githooks
	@echo "Git hooks installed (githooks/)"

## Help --------------------------------------------------------------------

help: ## Show this help
	@grep -E '^[a-zA-Z_.]+:.*##' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'
```

---

### `README.md.tmpl`

Documents build, run (`make run` for webapp), development targets, and project structure. Does **not** require Docker or document `make infra.up`. When `with_observability` is true and `app_type` is webapp, a short **Observability** paragraph notes in-app OTel/metrics and that teams can add their own Compose/Helm. See the checked-in `README.md.tmpl` for the full template.

---

### `.golangci.yaml`

Copied from `goapp-demo/.golangci.yaml` with the `local-prefixes` templated. This file is **not** `.tmpl`-suffixed because it contains `{{` in Go template syntax that conflicts. Instead, mark it as an **exclude** (copied as-is) and template only the local-prefixes line.

**Alternative:** Name it `.golangci.yaml.tmpl` and use the template engine:

```yaml
version: "2"

run:
  timeout: 5m

linters:
  default: standard
  enable:
    - bodyclose
    - copyloopvar
    - durationcheck
    - errname
    - errorlint
    - exptostd
    - fatcontext
    - goconst
    - gocritic
    - gocyclo
    - godot
    - goprintffuncname
    - gosec
    - mirror
    - misspell
    - modernize
    - nakedret
    - nestif
    - nilerr
    - nilnesserr
    - noctx
    - nolintlint
    - perfsprint
    - prealloc
    - predeclared
    - revive
    - unconvert
    - unparam
    - usestdlibvars
    - wastedassign
    - whitespace

  settings:
    gocritic:
      enabled-tags:
        - diagnostic
        - performance
        - style
    gocyclo:
      min-complexity: 20
    goconst:
      min-len: 3
      min-occurrences: 3
    misspell:
      locale: US
    nakedret:
      max-func-lines: 30
    nestif:
      min-complexity: 5
    revive:
      rules:
        - name: blank-imports
        - name: context-as-argument
        - name: context-keys-type
        - name: dot-imports
        - name: error-return
        - name: error-strings
        - name: error-naming
        - name: exported
          arguments: [checkPrivateReceivers]
        - name: if-return
        - name: increment-decrement
        - name: var-naming
        - name: range
        - name: receiver-naming
        - name: time-naming
        - name: indent-error-flow
        - name: errorf
        - name: empty-block
        - name: superfluous-else
        - name: unreachable-code

  exclusions:
    presets:
      - comments
      - common-false-positives
    rules:
      - path: _test\.go
        linters:
          - gosec
          - goconst
          - gocritic
          - errcheck
      - path: cmd/
        linters:
          - unparam

formatters:
  enable:
    - goimports
  settings:
    goimports:
      local-prefixes:
        - {{.Module}}
```

---

### `cmd/{{.AppName}}/main.go.tmpl`

**Webapp variant** (based on `goapp-demo/cmd/apiserver/main.go`):

```go
{{- if eq .Placeholders.app_type "webapp"}}
package main

import "{{.Module}}/cmd/{{.AppName}}/app"

func main() {
	app.NewApp().Run()
}
{{- else}}
package main

import (
	"fmt"
	"os"

	cmd "{{.Module}}/internal/{{.AppName}}/cmd"
	cmdutil "{{.Module}}/internal/{{.AppName}}/cmd/util"
)

func main() {
	root := cmd.NewRootCommand(cmdutil.NewStdIOStreams())
	if err := root.Execute(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
{{- end}}
```

---

### `cmd/{{.AppName}}/app/server.go.tmpl` (webapp only)

Based on `goapp-demo/cmd/apiserver/app/server.go`:

```go
package app

import (
	"context"
	"fmt"

	"{{.Module}}/cmd/{{.AppName}}/app/options"
	"github.com/verda-cloud/verdagostack/pkg/app"
)

func NewApp() *app.App {
	opts := options.NewServerOptions()
	return app.NewApp("{{.AppName}}", "{{.Placeholders.description}}",
		app.WithOptions(opts),
		app.WithDefaultValidArgs(),
		app.WithRunFunc(run(opts)),
{{- if .Placeholders.with_observability}}
		app.WithOTel(opts.OTel.Initializer()),
{{- end}}
	)
}

func run(opts *options.ServerOptions) app.RunFunc {
	return func(ctx context.Context) error {
		cfg, err := opts.Config()
		if err != nil {
			return fmt.Errorf("failed to build config: %w", err)
		}

		server, err := cfg.NewServer(ctx)
		if err != nil {
			return fmt.Errorf("failed to create server: %w", err)
		}

		return server.Run(ctx)
	}
}
```

---

### `cmd/{{.AppName}}/app/options/options.go.tmpl` (webapp only)

Varies by `server_type`. Based on `goapp-demo/cmd/apiserver/app/options/options.go`.

```go
package options

import (
{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http")}}
	"{{.Module}}/internal/{{.AppName}}"
{{- else if eq .Placeholders.server_type "grpc"}}
	"{{.Module}}/internal/{{.AppName}}"
{{- else if eq .Placeholders.server_type "grpc-gateway"}}
	"{{.Module}}/internal/{{.AppName}}"
{{- end}}
	"github.com/verda-cloud/verdagostack/pkg/app"
	"github.com/verda-cloud/verdagostack/pkg/options"
{{- if .Placeholders.with_observability}}
	"github.com/verda-cloud/verdagostack/pkg/otel"
{{- end}}

	utilerrors "errors"
)

var _ app.NamedFlagSetOptions = (*ServerOptions)(nil)

type ServerOptions struct {
{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http")}}
	HTTP          *options.InsecureServingOptions `json:"http" mapstructure:"http"`
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}
	GRPC          *options.GRPCOptions            `json:"grpc" mapstructure:"grpc"`
{{- end}}
{{- if eq .Placeholders.server_type "grpc-gateway"}}
	HTTP          *options.InsecureServingOptions `json:"http" mapstructure:"http"`
{{- end}}
{{- if .Placeholders.with_observability}}
	Observability *options.ObservabilityOptions   `json:"observability" mapstructure:"observability"`
	OTel          *otel.OTelOptions               `json:"otel" mapstructure:"otel"`
{{- end}}
}

func NewServerOptions() *ServerOptions {
{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http") (eq .Placeholders.server_type "grpc-gateway")}}
	httpOpts := options.NewInsecureServingOptions()
	httpOpts.Addr = ":8080"
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}
	grpcOpts := options.NewGRPCOptions()
	grpcOpts.Addr = ":9090"
{{- end}}
{{- if .Placeholders.with_observability}}

	obsOpts := options.NewObservabilityOptions()
	obsOpts.BindAddress = "0.0.0.0:9091"

	otelOpts := otel.NewOTelOptions()
	otelOpts.ServiceName = "{{.AppName}}"
{{- end}}

	return &ServerOptions{
{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http") (eq .Placeholders.server_type "grpc-gateway")}}
		HTTP:          httpOpts,
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}
		GRPC:          grpcOpts,
{{- end}}
{{- if .Placeholders.with_observability}}
		Observability: obsOpts,
		OTel:          otelOpts,
{{- end}}
	}
}

func (o *ServerOptions) Flags() app.NamedFlagSets {
	var nfs app.NamedFlagSets

{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http") (eq .Placeholders.server_type "grpc-gateway")}}
	o.HTTP.AddFlags(nfs.FlagSet("http"), "http")
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}
	o.GRPC.AddFlags(nfs.FlagSet("grpc"), "grpc")
{{- end}}
{{- if .Placeholders.with_observability}}
	o.Observability.AddFlags(nfs.FlagSet("observability"), "observability")
	o.OTel.AddFlags(nfs.FlagSet("otel"), "otel")
{{- end}}

	return nfs
}

func (o *ServerOptions) Complete() error {
	return nil
}

func (o *ServerOptions) Validate() error {
	var errs []error
{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http") (eq .Placeholders.server_type "grpc-gateway")}}
	errs = append(errs, o.HTTP.Validate()...)
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}
	errs = append(errs, o.GRPC.Validate()...)
{{- end}}
{{- if .Placeholders.with_observability}}
	errs = append(errs, o.Observability.Validate()...)
	errs = append(errs, o.OTel.Validate()...)
{{- end}}
	return utilerrors.Join(errs...)
}

func (o *ServerOptions) Config() (*{{.AppName}}.Config, error) {
	return &{{.AppName}}.Config{
{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http") (eq .Placeholders.server_type "grpc-gateway")}}
		HTTP:          o.HTTP,
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}
		GRPC:          o.GRPC,
{{- end}}
{{- if .Placeholders.with_observability}}
		Observability: o.Observability,
		ServiceName:   o.OTel.ServiceName,
{{- end}}
	}, nil
}
```

> **Note:** The `Config()` method returns `*{{.AppName}}.Config` using the package alias. Since the internal package name matches `{{.AppName}}`, this works as-is. If `AppName` contains hyphens, the Go package name will be the sanitized form; the import alias approach may be needed. See implementation notes below.

---

### `internal/{{.AppName}}/server.go.tmpl` — Gin variant (webapp only)

Based on `goapp-demo/internal/apiserver/server.go`. The template uses `{{if}}` blocks to vary by `server_type`.

```go
package {{snakeCase .AppName}}

import (
	"context"
	"log/slog"
{{- if eq .Placeholders.server_type "gin"}}

	"github.com/gin-gonic/gin"
{{- if .Placeholders.with_observability}}
	"go.opentelemetry.io/contrib/instrumentation/github.com/gin-gonic/gin/otelgin"

	"{{.Module}}/internal/{{.AppName}}/handler"
	ginmw "github.com/verda-cloud/verdagostack/pkg/middleware/gin"
{{- else}}

	"{{.Module}}/internal/{{.AppName}}/handler"
{{- end}}
{{- end}}
{{- if eq .Placeholders.server_type "http"}}
	"net/http"
{{- end}}
	"github.com/verda-cloud/verdagostack/pkg/options"
	"github.com/verda-cloud/verdagostack/pkg/server"
)

// Config holds the runtime configuration built from ServerOptions.
type Config struct {
{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http") (eq .Placeholders.server_type "grpc-gateway")}}
	HTTP          *options.InsecureServingOptions
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}
	GRPC          *options.GRPCOptions
{{- end}}
{{- if .Placeholders.with_observability}}
	Observability *options.ObservabilityOptions
	ServiceName   string
{{- end}}
}

{{- if eq .Placeholders.server_type "gin"}}

// Server is the running {{.AppName}} instance.
type Server struct {
	cfg    *Config
	ginSrv *server.GinServer
}

// NewServer creates a fully wired Server from the Config.
func (c *Config) NewServer(_ context.Context) (*Server, error) {
	engine := newGinEngine({{- if .Placeholders.with_observability}}c.ServiceName{{- end}})

	h := handler.New()
	h.Register(engine)

	ginSrv := server.NewGinServer(c.HTTP, nil, engine)

	return &Server{cfg: c, ginSrv: ginSrv}, nil
}

// Run starts the server and blocks until the context is cancelled.
func (s *Server) Run(ctx context.Context) error {
{{- if .Placeholders.with_observability}}
	go func() {
		if err := s.cfg.Observability.Serve(); err != nil {
			slog.Error("observability server failed", "error", err)
		}
	}()
{{- end}}

	slog.Info("{{.AppName}} listening", "addr", s.cfg.HTTP.Addr)
	return server.Serve(ctx, s.ginSrv)
}

func newGinEngine({{- if .Placeholders.with_observability}}serviceName string{{- end}}) *gin.Engine {
	gin.SetMode(gin.ReleaseMode)
	engine := gin.New()
	engine.Use(gin.Recovery())
{{- if .Placeholders.with_observability}}
	engine.Use(otelgin.Middleware(serviceName))
	engine.Use(ginmw.Observability(
		ginmw.WithSkipMetrics(),
		ginmw.WithTraceInjection(ginmw.InjectBoth),
	))
{{- end}}
	return engine
}
{{- end}}

{{- if eq .Placeholders.server_type "http"}}

// Server is the running {{.AppName}} instance.
type Server struct {
	cfg     *Config
	httpSrv *server.HTTPServer
}

// NewServer creates a fully wired Server from the Config.
func (c *Config) NewServer(_ context.Context) (*Server, error) {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("ok"))
	})
	mux.HandleFunc("GET /api/v1/hello", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"message": "Hello from {{.AppName}}"}`))
	})

	httpSrv := server.NewHTTPServer(c.HTTP, nil, mux)

	return &Server{cfg: c, httpSrv: httpSrv}, nil
}

// Run starts the server and blocks until the context is cancelled.
func (s *Server) Run(ctx context.Context) error {
{{- if .Placeholders.with_observability}}
	go func() {
		if err := s.cfg.Observability.Serve(); err != nil {
			slog.Error("observability server failed", "error", err)
		}
	}()
{{- end}}

	slog.Info("{{.AppName}} listening", "addr", s.cfg.HTTP.Addr)
	return server.Serve(ctx, s.httpSrv)
}
{{- end}}

{{- if eq .Placeholders.server_type "grpc"}}

// Server is the running {{.AppName}} instance.
type Server struct {
	cfg     *Config
	grpcSrv *server.GRPCServer
}

// NewServer creates a fully wired Server from the Config.
func (c *Config) NewServer(_ context.Context) (*Server, error) {
	grpcSrv, err := server.NewGRPCServer(c.GRPC, nil, nil, func() (func(grpc.ServiceRegistrar), string) {
		return func(s grpc.ServiceRegistrar) {
			// Register your gRPC service implementations here.
			// Example: pb.RegisterYourServiceServer(s, &service.Impl{})
		}, "{{.AppName}}"
	})
	if err != nil {
		return nil, err
	}

	return &Server{cfg: c, grpcSrv: grpcSrv}, nil
}

// Run starts the gRPC server and blocks until the context is cancelled.
func (s *Server) Run(ctx context.Context) error {
{{- if .Placeholders.with_observability}}
	go func() {
		if err := s.cfg.Observability.Serve(); err != nil {
			slog.Error("observability server failed", "error", err)
		}
	}()
{{- end}}

	slog.Info("{{.AppName}} gRPC listening", "addr", s.cfg.GRPC.Addr)
	return server.Serve(ctx, s.grpcSrv)
}
{{- end}}

{{- if eq .Placeholders.server_type "grpc-gateway"}}

// Server is the running {{.AppName}} instance.
type Server struct {
	cfg        *Config
	grpcSrv    *server.GRPCServer
	gatewaySrv *server.GRPCGatewayServer
}

// NewServer creates a fully wired Server from the Config.
func (c *Config) NewServer(_ context.Context) (*Server, error) {
	grpcSrv, err := server.NewGRPCServer(c.GRPC, nil, nil, func() (func(grpc.ServiceRegistrar), string) {
		return func(s grpc.ServiceRegistrar) {
			// Register your gRPC service implementations here.
		}, "{{.AppName}}"
	})
	if err != nil {
		return nil, err
	}

	gatewaySrv, err := server.NewGRPCGatewayServer(c.HTTP, c.GRPC, nil, func(mux *runtime.ServeMux, conn *grpc.ClientConn) error {
		// Register your gRPC-Gateway handlers here.
		// Example: return pb.RegisterYourServiceHandler(context.Background(), mux, conn)
		return nil
	})
	if err != nil {
		return nil, err
	}

	return &Server{cfg: c, grpcSrv: grpcSrv, gatewaySrv: gatewaySrv}, nil
}

// Run starts both the gRPC and gateway servers and blocks until the context is cancelled.
func (s *Server) Run(ctx context.Context) error {
{{- if .Placeholders.with_observability}}
	go func() {
		if err := s.cfg.Observability.Serve(); err != nil {
			slog.Error("observability server failed", "error", err)
		}
	}()
{{- end}}

	slog.Info("{{.AppName}} gRPC listening", "addr", s.cfg.GRPC.Addr)
	slog.Info("{{.AppName}} gateway listening", "addr", s.cfg.HTTP.Addr)

	errCh := make(chan error, 2)
	go func() { errCh <- server.Serve(ctx, s.grpcSrv) }()
	go func() { errCh <- server.Serve(ctx, s.gatewaySrv) }()
	return <-errCh
}
{{- end}}
```

---

### `internal/{{.AppName}}/handler/handler.go.tmpl` (gin webapp only)

Simplified sample handler based on `goapp-demo/internal/apiserver/handler/handler.go`. Provides a minimal CRUD example without domain-specific models.

```go
package handler

import (
	"context"
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/verda-cloud/verdagostack/pkg/ginx"
)

// Handler provides sample REST API endpoints.
type Handler struct{}

// New creates a new Handler.
func New() *Handler {
	return &Handler{}
}

// Register mounts all routes on the given router.
func (h *Handler) Register(r gin.IRouter) {
	v1 := r.Group("/api/v1")
	{
		v1.GET("/healthz", func(c *gin.Context) {
			c.JSON(http.StatusOK, gin.H{"status": "ok"})
		})
		v1.GET("/hello", func(c *gin.Context) { ginx.HandleQueryRequest(c, h.Hello) })
	}
}

// HelloRequest is the query input for the hello endpoint.
type HelloRequest struct {
	Name string `form:"name" json:"name"`
}

// Default sets default values for the request.
func (r *HelloRequest) Default() {
	if r.Name == "" {
		r.Name = "World"
	}
}

// HelloResponse is the response from the hello endpoint.
type HelloResponse struct {
	Message string `json:"message"`
}

// Hello returns a greeting message.
func (h *Handler) Hello(_ context.Context, req *HelloRequest) (*HelloResponse, error) {
	return &HelloResponse{
		Message: "Hello, " + req.Name + "!",
	}, nil
}
```

---

### `configs/{{.AppName}}.yaml.tmpl` (webapp only)

Based on `goapp-demo/configs/apiserver.yaml`:

```yaml
{{- if or (eq .Placeholders.server_type "gin") (eq .Placeholders.server_type "http") (eq .Placeholders.server_type "grpc-gateway")}}
http:
  addr: ":8080"
  timeout: 30s
{{- end}}
{{- if or (eq .Placeholders.server_type "grpc") (eq .Placeholders.server_type "grpc-gateway")}}

grpc:
  addr: ":9090"
{{- end}}
{{- if .Placeholders.with_observability}}

observability:
  bind-address: "0.0.0.0:9091"
  enable-pprof: false

otel:
  mode: "prometheus"
  endpoint: "localhost:4317"
  service-name: "{{.AppName}}"
  insecure: true
{{- end}}

log:
  level: "info"
  format: "console"
```

---

### CLI template files

#### `internal/{{.AppName}}/cmd/cmd.go.tmpl`

Based on `goapp-demo/internal/demo-cli/cmd/cmd.go` and `verdactl/internal/verdactl/cmd/cmd.go`:

```go
package cmd

import (
	"github.com/spf13/cobra"
	"github.com/spf13/viper"

{{- if .Placeholders.with_sample_commands}}
	"{{.Module}}/internal/{{.AppName}}/cmd/greet"
{{- end}}
	cmdutil "{{.Module}}/internal/{{.AppName}}/cmd/util"
	"{{.Module}}/internal/{{.AppName}}/cmd/version"
	clioptions "{{.Module}}/internal/{{.AppName}}/options"
	"github.com/verda-cloud/verdagostack/pkg/log"
)

// NewRootCommand creates the root `{{.AppName}}` cobra command with all subcommands
// organised into logical groups.
func NewRootCommand(ioStreams cmdutil.IOStreams) *cobra.Command {
	opts := clioptions.NewOptions()

	cmd := &cobra.Command{
		Use:   "{{.AppName}}",
		Short: "{{.Placeholders.description}}",
		Long: cmdutil.LongDesc(`
			{{.AppName}} is a command-line tool.

			Configuration is resolved from multiple sources in order of precedence:
			  1. Command-line flags (highest priority)
			  2. Environment variables with {{upper (snakeCase .AppName)}}_ prefix
			  3. Config file: ~/.{{.AppName}}/{{.AppName}}.yaml or --config path
			  4. Built-in defaults`),
		SilenceUsage:  true,
		SilenceErrors: true,
		PersistentPreRunE: func(cmd *cobra.Command, args []string) error {
			opts.Complete()
			if err := opts.Validate(); err != nil {
				return err
			}
			log.Init(opts.Log)
			return nil
		},
	}

	opts.AddFlags(cmd.PersistentFlags())
	_ = viper.BindPFlags(cmd.PersistentFlags())

	cobra.OnInitialize(func() {
		initConfig(viper.GetString(clioptions.FlagConfig))
	})

	f := cmdutil.NewFactory(opts)

	groups := cmdutil.CommandGroups{
{{- if .Placeholders.with_sample_commands}}
		{
			Message: "Basic Commands:",
			Commands: []*cobra.Command{
				greet.NewCmdGreet(f, ioStreams),
			},
		},
{{- end}}
		{
			Message: "Other Commands:",
			Commands: []*cobra.Command{
				version.NewCmdVersion(f, ioStreams),
			},
		},
	}

	groups.Add(cmd)
	cmdutil.SetUsageTemplate(cmd, groups)

	return cmd
}
```

#### `internal/{{.AppName}}/cmd/helper.go.tmpl`

Based on `goapp-demo/internal/demo-cli/cmd/helper.go`:

```go
package cmd

import (
	"os"
	"path/filepath"
	"strings"

	"github.com/spf13/cobra"
	"github.com/spf13/viper"
)

const defaultConfigName = "{{.AppName}}"

// initConfig sets up viper to read configuration from file, environment
// variables, and flags (in ascending priority order).
func initConfig(cfgFile string) {
	if cfgFile != "" {
		viper.SetConfigFile(cfgFile)
	} else {
		home, err := os.UserHomeDir()
		cobra.CheckErr(err)

		viper.AddConfigPath(filepath.Join(home, ".{{.AppName}}"))
		viper.AddConfigPath(".")
		viper.SetConfigType("yaml")
		viper.SetConfigName(defaultConfigName)
	}

	viper.AutomaticEnv()
	viper.SetEnvPrefix("{{upper (snakeCase .AppName)}}")

	replacer := strings.NewReplacer(".", "_", "-", "_")
	viper.SetEnvKeyReplacer(replacer)

	_ = viper.ReadInConfig()
}
```

#### `internal/{{.AppName}}/cmd/util/factory.go.tmpl`

Simplified from `goapp-demo/internal/demo-cli/cmd/util/factory.go`. The demo-cli Factory has domain-specific methods (ServerAddr, HTTPClient, Login, Token). The template provides a minimal Factory wrapping Options, like `verdactl`:

```go
package util

import (
	clioptions "{{.Module}}/internal/{{.AppName}}/options"
)

// Factory provides shared resources that are created once in the root command
// and passed down to every subcommand.
type Factory interface {
	Options() *clioptions.Options
}

type factoryImpl struct {
	opts *clioptions.Options
}

// NewFactory creates a Factory from the given Options.
func NewFactory(opts *clioptions.Options) Factory {
	return &factoryImpl{opts: opts}
}

func (f *factoryImpl) Options() *clioptions.Options {
	return f.opts
}
```

#### `internal/{{.AppName}}/cmd/util/iostreams.go.tmpl`

Identical pattern from both `goapp-demo` and `verdactl`:

```go
package util

import (
	"io"
	"os"
)

// IOStreams provides the standard names for iostreams, making it easy to
// test commands that read/write to stdin, stdout, and stderr.
type IOStreams struct {
	In     io.Reader
	Out    io.Writer
	ErrOut io.Writer
}

// NewStdIOStreams returns an IOStreams wired to os.Stdin, os.Stdout, and os.Stderr.
func NewStdIOStreams() IOStreams {
	return IOStreams{
		In:     os.Stdin,
		Out:    os.Stdout,
		ErrOut: os.Stderr,
	}
}
```

#### `internal/{{.AppName}}/cmd/util/templates.go.tmpl`

Identical pattern from both `goapp-demo` and `verdactl`:

```go
package util

import "strings"

const indentation = "  "

// LongDesc normalises a command's long description.
func LongDesc(s string) string {
	if len(s) == 0 {
		return s
	}
	return strings.TrimSpace(dedent(s))
}

// Examples normalises a command's examples with consistent 2-space indentation.
func Examples(s string) string {
	if len(s) == 0 {
		return s
	}
	trimmed := strings.TrimSpace(dedent(s))
	lines := strings.Split(trimmed, "\n")
	indented := make([]string, len(lines))
	for i, line := range lines {
		if strings.TrimSpace(line) == "" {
			indented[i] = ""
		} else {
			indented[i] = indentation + strings.TrimSpace(line)
		}
	}
	return strings.Join(indented, "\n")
}

func dedent(s string) string {
	lines := strings.Split(s, "\n")

	minIndent := -1
	for _, line := range lines {
		if strings.TrimSpace(line) == "" {
			continue
		}
		indent := len(line) - len(strings.TrimLeft(line, " \t"))
		if minIndent < 0 || indent < minIndent {
			minIndent = indent
		}
	}
	if minIndent <= 0 {
		return s
	}

	result := make([]string, len(lines))
	for i, line := range lines {
		if strings.TrimSpace(line) == "" {
			result[i] = ""
		} else if len(line) >= minIndent {
			result[i] = line[minIndent:]
		} else {
			result[i] = line
		}
	}
	return strings.Join(result, "\n")
}
```

#### `internal/{{.AppName}}/cmd/util/helpers.go.tmpl`

Identical pattern from both `goapp-demo` and `verdactl`:

```go
package util

import (
	"fmt"
	"io"
	"os"
	"strings"

	"github.com/spf13/cobra"
)

// CheckErr prints a user-friendly error to stderr and exits with code 1.
func CheckErr(err error) {
	if err == nil {
		return
	}
	fmt.Fprintf(os.Stderr, "error: %v\n", err)
	os.Exit(1)
}

// UsageErrorf creates a formatted usage error that hints the user to run --help.
func UsageErrorf(cmd *cobra.Command, format string, args ...any) error {
	msg := fmt.Sprintf(format, args...)
	return fmt.Errorf("%s\nSee '%s --help' for help and examples", msg, cmd.CommandPath())
}

// DefaultSubCommandRun prints help when a parent command is invoked without a subcommand.
func DefaultSubCommandRun(out io.Writer) func(c *cobra.Command, args []string) {
	return func(c *cobra.Command, args []string) {
		c.SetOut(out)
		c.SetErr(out)
		RequireNoArguments(c, args)
		_ = c.Help()
	}
}

// RequireNoArguments prints a usage error and exits if extra arguments are present.
func RequireNoArguments(c *cobra.Command, args []string) {
	if len(args) > 0 {
		CheckErr(UsageErrorf(c, "unknown command %q", strings.Join(args, " ")))
	}
}
```

#### `internal/{{.AppName}}/cmd/util/command_groups.go.tmpl`

Identical pattern from both `goapp-demo` and `verdactl`:

```go
package util

import (
	"fmt"
	"strings"

	"github.com/spf13/cobra"
)

// CommandGroup represents a logical group of subcommands with a heading message.
type CommandGroup struct {
	Message  string
	Commands []*cobra.Command
}

// CommandGroups is an ordered list of command groups.
type CommandGroups []CommandGroup

// Add registers every command in each group as a subcommand of c.
func (g CommandGroups) Add(c *cobra.Command) {
	for _, group := range g {
		c.AddCommand(group.Commands...)
	}
}

// Has returns true if c belongs to any group.
func (g CommandGroups) Has(c *cobra.Command) bool {
	for _, group := range g {
		for _, cmd := range group.Commands {
			if cmd == c {
				return true
			}
		}
	}
	return false
}

const defaultUsageTemplate = `Usage:{{if .Runnable}}
  {{.UseLine}}{{end}}{{if .HasAvailableSubCommands}}
  {{.CommandPath}} [command]{{end}}{{if gt (len .Aliases) 0}}

Aliases:
  {{.NameAndAliases}}{{end}}{{if .HasExample}}

Examples:
{{.Example}}{{end}}{{if .HasAvailableSubCommands}}

Available Commands:{{range .Commands}}{{if (or .IsAvailableCommand (eq .Name "help"))}}
  {{rpad .Name .NamePadding }} {{.Short}}{{end}}{{end}}{{end}}{{if .HasAvailableLocalFlags}}

Flags:
{{.LocalFlags.FlagUsages | trimTrailingWhitespaces}}{{end}}{{if .HasAvailableInheritedFlags}}

Global Flags:
{{.InheritedFlags.FlagUsages | trimTrailingWhitespaces}}{{end}}{{if .HasHelpSubCommands}}

Additional help topics:{{range .Commands}}{{if .IsAdditionalHelpTopicCommand}}
  {{rpad .CommandPath .CommandPathPadding}} {{.Short}}{{end}}{{end}}{{end}}{{if .HasAvailableSubCommands}}

Use "{{.CommandPath}} [command] --help" for more information about a command.{{end}}
`

// SetUsageTemplate configures a grouped usage template on the root command.
func SetUsageTemplate(cmd *cobra.Command, groups CommandGroups) {
	var b strings.Builder
	b.WriteString("Usage:\n  {{.CommandPath}} [command]\n\n")

	for _, group := range groups {
		b.WriteString(group.Message)
		b.WriteString("\n")
		for _, c := range group.Commands {
			b.WriteString(fmt.Sprintf("  %-18s %s\n", c.Name(), c.Short))
		}
		b.WriteString("\n")
	}

	b.WriteString("Flags:\n{{.LocalFlags.FlagUsages | trimTrailingWhitespaces}}\n\n")
	b.WriteString("Use \"{{.CommandPath}} [command] --help\" for more information about a command.\n")

	cmd.SetUsageTemplate(b.String())
	resetChildTemplates(cmd)
}

func resetChildTemplates(parent *cobra.Command) {
	for _, c := range parent.Commands() {
		c.SetUsageTemplate(defaultUsageTemplate)
		resetChildTemplates(c)
	}
}
```

> **Implementation note:** The `command_groups.go.tmpl` file contains `{{.CommandPath}}` and similar cobra template expressions. These must NOT be processed by the verdactl template engine. Solutions: (1) use `{{"{{"}}.CommandPath{{"}}"}}` escaping, (2) add the file to `exclude` so it's copied as-is, or (3) use raw delimiters. **Recommended:** add to `exclude` list in `verda-gen.yaml` since this file has no template variables.

#### `internal/{{.AppName}}/cmd/version/version.go.tmpl`

Based on `goapp-demo/internal/demo-cli/cmd/version/version.go`:

```go
package version

import (
	"fmt"

	"github.com/spf13/cobra"

	cmdutil "{{.Module}}/internal/{{.AppName}}/cmd/util"
	"github.com/verda-cloud/verdagostack/pkg/version"
)

// NewCmdVersion creates the version cobra command.
func NewCmdVersion(f cmdutil.Factory, ioStreams cmdutil.IOStreams) *cobra.Command {
	return &cobra.Command{
		Use:   "version",
		Short: "Print the version information",
		Long:  cmdutil.LongDesc("Print the build and version information for {{.AppName}}."),
		Run: func(cmd *cobra.Command, args []string) {
			fmt.Fprintln(ioStreams.Out, version.Get().ToJSON())
		},
	}
}
```

#### `internal/{{.AppName}}/cmd/_each_subcommands/{{.Item.name}}.go.tmpl`

Used for every CLI subcommand defined via the `subcommands` list placeholder.
The generated command demonstrates the current verdastack TUI pattern:
flags can pre-fill values, while the Bubble Tea wizard prompts for anything
missing and supports rewinding without turning wizard-collected values into
permanent presets.

```go
package {{.Item.name}}

import (
	"context"
	"fmt"
	"strings"

	"github.com/spf13/cobra"

	cmdutil "{{.Module}}/internal/{{.AppName}}/cmd/util"
	"github.com/verda-cloud/verdagostack/pkg/tui"
	"github.com/verda-cloud/verdagostack/pkg/tui/wizard"
)

// Options holds the configuration for the {{.Item.name}} command.
type Options struct {
	prompter tui.Prompter
	status   tui.Status
	cmdutil.IOStreams

	Name string

	nameSet bool
}

// NewOptions returns Options with sensible defaults.
func NewOptions(ioStreams cmdutil.IOStreams) *Options {
	return &Options{IOStreams: ioStreams}
}

// NewCmd{{pascalCase .Item.name}} creates the {{.Item.name}} cobra command.
func NewCmd{{pascalCase .Item.name}}(f cmdutil.Factory, ioStreams cmdutil.IOStreams) *cobra.Command {
	o := NewOptions(ioStreams)

	cmd := &cobra.Command{
		Use:   "{{.Item.name}}",
		Short: "{{.Item.description}}",
		Long:  cmdutil.LongDesc(`{{.Item.description}}`),
		Example: cmdutil.Examples(`
			# Run interactively; wizard prompts for missing values
			{{$.AppName}} {{.Item.name}}

			# Provide flags to skip wizard steps
			{{$.AppName}} {{.Item.name}} --name "World"`),
		RunE: func(cmd *cobra.Command, args []string) error {
			if err := o.Complete(f, cmd, args); err != nil {
				return err
			}
			if err := o.Validate(); err != nil {
				return err
			}
			return o.Run(cmd.Context())
		},
	}

	cmd.Flags().StringVar(&o.Name, "name", "", "name to greet")

	return cmd
}

// Complete derives fields from Factory and command context.
func (o *Options) Complete(f cmdutil.Factory, cmd *cobra.Command, _ []string) error {
	o.prompter = f.Prompter()
	o.status = f.Status()
	o.nameSet = cmd.Flags().Changed("name")
	return nil
}

// Validate checks that options are consistent.
func (o *Options) Validate() error {
	return nil
}

// Run executes the {{.Item.name}} logic.
func (o *Options) Run(ctx context.Context) error {
	flow := &wizard.Flow{
		Name: "{{.Item.name}}",
		Steps: []wizard.Step{
			{
				Name:        "name",
				Description: "What is your name?",
				Prompt:      wizard.TextInputPrompt,
				Required:    true,
				Default:     func(_ map[string]any) any { return "World" },
				Validate: func(v any) error {
					if strings.TrimSpace(v.(string)) == "" {
						return fmt.Errorf("name must not be empty")
					}
					return nil
				},
				Setter: func(v any) { o.Name = v.(string) },
				Resetter: func() {
					if !o.nameSet {
						o.Name = ""
					}
				},
				IsSet: func() bool { return o.nameSet },
				Value: func() any { return o.Name },
			},
		},
	}

	engine := wizard.NewEngine(o.prompter, o.status)
	if err := engine.Run(ctx, flow); err != nil {
		return err
	}

	fmt.Fprintf(o.Out, "Hello, %s!\n", o.Name)
	return nil
}
```

#### `internal/{{.AppName}}/options/options.go.tmpl`

Simplified from `goapp-demo/internal/demo-cli/options/options.go`. Removes domain-specific fields (Server, Timeout, UserOptions) — the generated CLI starts minimal:

```go
package options

import (
	"github.com/spf13/pflag"
	"github.com/spf13/viper"

	"github.com/verda-cloud/verdagostack/pkg/log"
)

const FlagConfig = "config"

// Options holds the shared CLI configuration that is resolved once in the
// root command and made available to all subcommands through the Factory.
type Options struct {
	Config string

	Log *log.Options
}

// NewOptions returns Options with sensible defaults.
func NewOptions() *Options {
	logOpts := log.NewOptions()
	logOpts.EnableColor = true

	return &Options{
		Log: logOpts,
	}
}

// AddFlags binds the shared flags to the given flag set.
func (o *Options) AddFlags(fs *pflag.FlagSet) {
	fs.StringVar(&o.Config, FlagConfig, o.Config, "Path to a {{.AppName}} config file (YAML)")
	o.Log.AddFlags(fs)
}

// Complete fills in zero-value fields from viper (config file / env).
func (o *Options) Complete() {
	if o.Config == "" {
		o.Config = viper.GetString(FlagConfig)
	}
}

// Validate checks that the options are consistent.
func (o *Options) Validate() error {
	return nil
}
```

---

### Observability (in-app only)

Docker Compose, Tempo, Prometheus, and Grafana **are not** generated. See the Overview note. Reference layouts for a manual stack: `goapp-demo/docker-compose.yaml` and `goapp-demo/build/docker/`.

---

### `hooks/post.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

cd "$VERDA_GEN_OUTPUT_DIR"

if [ -f go.mod ]; then
    echo "Running go mod tidy..."
    go mod tidy
fi
```

---

## Implementation notes

### Cobra template syntax conflicts

Several CLI utility files contain Go `text/template` syntax that cobra uses at runtime (e.g., `{{.CommandPath}}`, `{{.UseLine}}`). These conflict with the verdactl template engine which also uses `{{}}` delimiters.

**Files affected:**
- `command_groups.go.tmpl` — contains `defaultUsageTemplate` and `SetUsageTemplate` with cobra placeholders

**Solutions (pick one):**
1. **Escape** cobra's `{{` as `{{"{{"}}`  and `}}` as `{{"}}"}}` — verbose but works
2. **Exclude** these files in `verda-gen.yaml`'s `exclude` list so they pass through the template engine unchanged, then don't use `.tmpl` suffix — but then `{{.Module}}` import paths won't be substituted
3. **Split** the files: put static content (no verdactl vars) in excluded files, and only template the parts that need `{{.Module}}`

**Recommended approach:** Use escaping for cobra template literals. In the affected files, replace every cobra `{{` with `{{"{{"}}`  and `}}` with `{{"}}"}}`. This is the approach cargo-generate and similar tools use. Example:

```go
// In command_groups.go.tmpl
const defaultUsageTemplate = `Usage:{{"{{" -}} if .Runnable {{"}}"}}
  {{"{{"}}.UseLine{{"}}"}}{{"{{" -}} end {{"}}"}}...`
```

### Package naming with hyphens

If `AppName` contains hyphens (e.g., `billing-service`), Go package names can't use hyphens. The `internal/{{.AppName}}/` directory path will contain the hyphen, but the `package` declaration must use the sanitized form. Use `{{snakeCase .AppName}}` for package names within hyphenated directories:

```go
// In internal/billing-service/server.go
package billing_service  // not package billing-service
```

The templates above use `{{snakeCase .AppName}}` for this. For the options `Config()` return type, this means the import alias must match. The `options.go.tmpl` references `{{.AppName}}.Config` — when `AppName` has hyphens, this should be `{{snakeCase .AppName}}.Config` or use an explicit import alias.

### README triple-backtick escaping

The `README.md.tmpl` contains markdown code blocks with triple backticks. Since Go templates don't have special handling for backticks inside template strings, the template file itself just contains the literal backticks — they pass through the template engine fine as long as they aren't inside `{{}}` delimiters.

---

## Dependencies by app type

### All apps
- `github.com/verda-cloud/verdagostack` (log, version)

### Webapp (common)
- `github.com/verda-cloud/verdagostack` (app, options, server)

### Webapp + `gin`
- `github.com/gin-gonic/gin`
- `go.opentelemetry.io/contrib/instrumentation/github.com/gin-gonic/gin/otelgin` (if observability)

### Webapp + `grpc` / `grpc-gateway`
- `google.golang.org/grpc`
- `google.golang.org/protobuf`
- `github.com/grpc-ecosystem/grpc-gateway/v2` (grpc-gateway only)
- `buf.build/gen/go/...` (generated protobuf stubs)

### CLI
- `github.com/spf13/cobra`
- `github.com/spf13/viper`
- `github.com/spf13/pflag`

---

## Implementation priority

### Phase 1 — core scaffolding
1. `verda-gen.yaml` with all placeholders and conditionals
2. `go.mod.tmpl`, `Makefile.tmpl`, `README.md.tmpl`, `.gitignore`, `.golangci.yaml`
3. Gin webapp (the most common path): `main.go`, `app/server.go`, `app/options/options.go`, `internal/server.go`, `internal/handler/handler.go`, `configs/`

### Phase 2 — CLI support
4. CLI app: `main.go`, `cmd/cmd.go`, `cmd/helper.go`, `cmd/util/*`, `options/options.go`, `cmd/version/version.go`
5. Sample commands (greet) with `with_sample_commands` toggle

### Phase 3 — additional server types
6. Plain HTTP server variant
7. gRPC server variant (proto files, buf config, service impl)
8. gRPC-Gateway variant (dual server, gateway handler)

### Phase 4 — extras
9. License templates
10. Post-generation hooks
11. (Optional, manual) Docker / Compose / Helm for observability — not generated by the template
