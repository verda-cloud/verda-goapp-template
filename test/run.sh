#!/usr/bin/env bash
# Smoke-test verda-goapp-template by running verdactl gen new into ../tmp/
# Usage: from repo root: ./test/run.sh
#        or:            bash test/run.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
OUT_ROOT="${TEMPLATE_ROOT}/tmp"

# Default: sibling verdactl checkout (verda-clis/verdactl)
DEFAULT_VERDACTL="${TEMPLATE_ROOT}/../verdactl/bin/verdactl"
VERDACTL="${VERDACTL:-}"
if [[ -z "${VERDACTL}" ]]; then
	if [[ -x "${DEFAULT_VERDACTL}" ]]; then
		VERDACTL="${DEFAULT_VERDACTL}"
	else
		VERDACTL="$(command -v verdactl 2>/dev/null || true)"
	fi
fi

if [[ -z "${VERDACTL}" || ! -x "${VERDACTL}" ]]; then
	echo "error: verdactl not found. Build it: (cd ../verdactl && go build -o bin/verdactl ./cmd/verdactl/)"
	echo "       Or set VERDACTL=/path/to/verdactl"
	exit 1
fi

echo "Using verdactl: ${VERDACTL}"
echo "Template:       ${TEMPLATE_ROOT}"
echo "Output:         ${OUT_ROOT}"
echo ""

rm -rf "${OUT_ROOT}"
mkdir -p "${OUT_ROOT}"

run_gen() {
	local name="$1"
	shift
	echo "=== ${name} ==="
	"${VERDACTL}" gen new \
		--path "${TEMPLATE_ROOT}" \
		--module "example.com/${name}" \
		--output "${OUT_ROOT}/${name}" \
		--silent \
		--vcs none \
		"$@"
	echo ""
}

# Webapp + Gin + observability
run_gen "webapp-gin" \
	--define app_type=webapp \
	--define server_type=gin \
	--define "description=Smoke test (gin webapp)" \
	--define with_observability=true \
	--define license=MIT

# Webapp + HTTP, no observability (exercises conditionals)
run_gen "webapp-http" \
	--define app_type=webapp \
	--define server_type=http \
	--define "description=Smoke test (plain HTTP)" \
	--define with_observability=false \
	--define license=none

# CLI + sample commands
run_gen "cli-tool" \
	--define app_type=cli \
	--define "description=Smoke test (CLI)" \
	--define with_sample_commands=true \
	--define license=Apache-2.0

# CLI without greet
run_gen "cli-minimal" \
	--define app_type=cli \
	--define "description=Smoke test (CLI, no samples)" \
	--define with_sample_commands=false \
	--define license=Apache-2.0

echo "Done. Inspect generated trees under:"
echo "  ${OUT_ROOT}/"
find "${OUT_ROOT}" -maxdepth 2 -type d | sort | sed 's/^/  /'
