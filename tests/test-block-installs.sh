#!/usr/bin/env bash
# Tests for the Claude Code hook that blocks system-wide installs.
#
# The commands below are only passed to the hook as text. None of them are executed.
#
# Run from the repo root: bash tests/test-block-installs.sh
set -uo pipefail

hook="home/dot_claude/hooks/block-installs.sh"
failures=0

# A 'jq' that always fails makes the hook fall back to the raw JSON payload,
# which is what happens on machines without jq.
stub_dir=$(mktemp -d)
results_dir=$(mktemp -d)
trap 'rm -rf "${stub_dir}" "${results_dir}"' EXIT
printf '#!/bin/sh\nexit 1\n' >"${stub_dir}/jq"
chmod +x "${stub_dir}/jq"

run_case() {
  local path=$1 expected=$2 command=$3 payload status actual
  # The description must never cause a block.
  payload="{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"${command}\",\"description\":\"Not a \\\"brew install jq\\\" command\"}}"
  printf '%s' "${payload}" | PATH="${path}" bash "${hook}" >/dev/null 2>&1
  status=$?
  case "${status}" in
    0) actual=allow ;;
    2) actual=block ;;
    *) actual="exit code ${status}" ;;
  esac
  if [[ "${actual}" == "${expected}" ]]; then
    printf '  ok   %s: %s\n' "${expected}" "${command}"
  else
    printf '  FAIL expected %s, got %s: %s\n' "${expected}" "${actual}" "${command}"
  fi
}

run_cases() {
  local mode=$1 path=$2 expected command count=0
  echo "Mode: ${mode}"
  # Starting processes is slow on Windows, so run several cases at a time. Each one writes to its own file
  # to show the results in order.
  # In the cases, '\n' is a JSON-escaped newline.
  while IFS='|' read -r expected command; do
    run_case "${path}" "${expected}" "${command}" >"${results_dir}/$(printf '%03d' "${count}")" &
    count=$((count + 1))
    if ((count % 8 == 0)); then wait; fi
  done <<'EOF'
block|scoop install jq
block|winget install --id Foo.Bar
block|winget.exe install Foo.Bar
block|sudo apt-get install -y jq
block|apt-get -y install jq
block|apt-get -o Foo=bar install jq
block|cd /tmp\nscoop install jq
block|cd /tmp && brew install jq
block|apk add jq
block|pacman -S jq
block|pacman -Syu jq
block|cargo install ripgrep
block|go install example.com/tool@latest
block|uv tool install ruff
block|npm install -g foo
block|npm install foo -g
block|npm -g install foo
block|npm install --location=global foo
block|pnpm add --global foo
block|yarn global add foo
block|pip install requests
block|sudo pip install requests
block|Install-Module Foo
block|dotnet tool install foo
allow|pnpm install
allow|npm install
allow|pnpm add node-gyp
allow|npm install color-graph
allow|pnpm install && git log -g
allow|cargo add serde
allow|uv add requests
allow|pacman -Ss jq
allow|apt-get update
allow|winget list --upgrade-available
allow|.venv/bin/pip install requests
allow|echo \"hello\"
block|echo \"hello\" && brew install jq
EOF
  wait
  cat "${results_dir}"/*
  failures=$((failures + $(cat "${results_dir}"/* | grep -c '^  FAIL')))
  rm "${results_dir:?}"/*
}

if command -v jq >/dev/null 2>&1; then
  run_cases "command parsed with jq" "${PATH}"
else
  echo "Mode: command parsed with jq -- skipped, jq is not installed"
fi
run_cases "raw payload" "${stub_dir}:${PATH}"

echo
if [[ "${failures}" -gt 0 ]]; then
  echo "${failures} case(s) failed."
  exit 1
fi
echo "All cases passed."
