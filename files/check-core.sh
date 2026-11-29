#!/usr/bin/env bash
# check-core.sh
#
# Run as root on the host that runs Komodo Core, its database and its local agent
# (needs the docker CLI). Reads each running container's environment and checks:
#   - each container holds only its own settings
#       database: no KOMODO_* and no PERIPHERY_*
#       Core:     no PERIPHERY_*
#       agent:    no KOMODO_*
#   - Core's sign-in settings: single sign-on on, registration off, new users not
#     auto-enabled, non-admins can't create resources
# Secret values are never printed.
#
# Container names default to komodo-mongo, komodo-core and komodo-periphery.
# Override with DB_CONTAINER, CORE_CONTAINER and AGENT_CONTAINER.
#
# Exit status: 0 all pass, 1 at least one check failed, 2 a container can't be read.

set -u

db="${DB_CONTAINER:-komodo-mongo}"
core="${CORE_CONTAINER:-komodo-core}"
agent="${AGENT_CONTAINER:-komodo-periphery}"

failed=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; failed=$((failed + 1)); }

read_env() {
  docker exec "$1" env 2>/dev/null || {
    echo "FAIL  $1: cannot read its environment (is it running, and are you root?)" >&2
    exit 2
  }
}

# holds_none <label> <env> <prefix>...
holds_none() {
  local label="$1" env_out="$2" prefix
  shift 2
  for prefix in "$@"; do
    if printf '%s\n' "$env_out" | grep -q "^${prefix}"; then
      fail "$label holds ${prefix}* variables"
    else
      pass "$label holds no ${prefix}* variables"
    fi
  done
}

db_env="$(read_env "$db")" || exit 2
core_env="$(read_env "$core")" || exit 2
agent_env="$(read_env "$agent")" || exit 2

holds_none "$db" "$db_env" KOMODO_ PERIPHERY_
holds_none "$core" "$core_env" PERIPHERY_
holds_none "$agent" "$agent_env" KOMODO_

value() { printf '%s\n' "$core_env" | sed -n "s/^$1=//p" | head -n 1; }

expect() {
  local name="$1" want="$2" got
  got="$(value "$name")"
  if [ "$got" = "$want" ]; then
    pass "$core: $name=$want"
  else
    fail "$core: $name is '${got:-unset}', expected '$want'"
  fi
}

expect KOMODO_OIDC_ENABLED true
expect KOMODO_DISABLE_USER_REGISTRATION true
expect KOMODO_ENABLE_NEW_USERS false
expect KOMODO_DISABLE_NON_ADMIN_CREATE true

echo
if [ "$failed" -eq 0 ]; then
  echo "all checks passed"
  exit 0
fi
echo "$failed check(s) failed"
exit 1
