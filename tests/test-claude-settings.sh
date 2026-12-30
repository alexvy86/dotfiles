#!/usr/bin/env bash
# Tests for the template that merges our settings into Claude Code's settings.json.
#
# It only renders the template for files in a temporary folder. It doesn't touch the real settings.
#
# Requires chezmoi. Run from the repo root: bash tests/test-claude-settings.sh
set -uo pipefail

if ! command -v chezmoi >/dev/null 2>&1; then
  echo "chezmoi is not installed."
  exit 77 # Skipped, see scripts/test.ps1
fi

managed="home/.chezmoitemplates/claude-settings.json"
failures=0

work_dir=$(mktemp -d)
trap 'rm -rf "${work_dir}"' EXIT
mkdir -p "${work_dir}/home/.claude"
settings="${work_dir}/home/.claude/settings.json"

# A file with all our settings plus some local ones, which must always be kept.
complete="${work_dir}/complete.json"
{
  sed '$d' "${managed}" | sed '$s/$/,/'
  printf '  "voice": {\n    "mode": "hold",\n    "enabled": true\n  }\n}\n'
} >"${complete}"

# Compares the result for the current ${settings} file with an expected file.
check() {
  local description=$1 expected=$2
  if chezmoi --source "${PWD}" --destination "${work_dir}/home" --persistent-state "${work_dir}/state.boltdb" \
    cat "${settings}" >"${work_dir}/actual.json" && diff "${expected}" "${work_dir}/actual.json"; then
    printf '  ok   %s\n' "${description}"
  else
    printf '  FAIL %s\n' "${description}"
    failures=$((failures + 1))
  fi
}

check "creates the file if it doesn't exist" "${managed}"

echo '{}' >"${settings}"
chezmoi --source "${PWD}" --destination "${work_dir}/home" --persistent-state "${work_dir}/state.boltdb" \
  cat "${settings}" | sort | tr -d ',' >"${work_dir}/filled.txt"
if sort "${managed}" | tr -d ',' | diff - "${work_dir}/filled.txt"; then
  echo "  ok   adds all settings to an empty object"
else
  echo "  FAIL adds all settings to an empty object"
  failures=$((failures + 1))
fi

cp "${complete}" "${settings}"
check "leaves a file with the right values untouched" "${complete}"

grep -v 'Bash(gem ' "${complete}" >"${settings}"
check "restores a missing deny rule without other changes" "${complete}"

sed 's/"defaultMode": "auto"/"defaultMode": "plan"/' "${complete}" >"${settings}"
check "restores a changed value without other changes" "${complete}"

sed 's/"autoUpdatesChannel": "latest"/"autoUpdatesChannel": "stable"/' "${complete}" >"${settings}"
check "restores a changed top-level value without other changes" "${complete}"

# A local permission list must survive when another value inside 'permissions' is restored.
sed -e 's/"defaultMode": "auto"/"defaultMode": "plan"/' \
  -e 's/^  "permissions": {$/&\n    "allow": [\n      "Bash(ls:*)"\n    ],/' "${complete}" >"${settings}"
sed 's/"defaultMode": "plan"/"defaultMode": "auto"/' "${settings}" | sort | tr -d ',' >"${work_dir}/expected.txt"
chezmoi --source "${PWD}" --destination "${work_dir}/home" --persistent-state "${work_dir}/state.boltdb" \
  cat "${settings}" | sort | tr -d ',' >"${work_dir}/actual.txt"
if diff "${work_dir}/expected.txt" "${work_dir}/actual.txt"; then
  echo "  ok   keeps local values next to ours"
else
  echo "  FAIL keeps local values next to ours"
  failures=$((failures + 1))
fi

# Without the usual formatting the text can't be edited in place, so the whole file gets formatted.
tr -d '\n' <"${complete}" | sed -e 's/"defaultMode": "auto"/"defaultMode": "plan"/' >"${settings}"
chezmoi --source "${PWD}" --destination "${work_dir}/home" --persistent-state "${work_dir}/state.boltdb" \
  cat "${settings}" | sort | tr -d ',' >"${work_dir}/actual.txt"
if sort "${complete}" | tr -d ',' | diff - "${work_dir}/actual.txt"; then
  echo "  ok   handles a file in a single line"
else
  echo "  FAIL handles a file in a single line"
  failures=$((failures + 1))
fi

echo
if [[ "${failures}" -gt 0 ]]; then
  echo "${failures} test(s) failed."
  exit 1
fi
echo "All tests passed."
