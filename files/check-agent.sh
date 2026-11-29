#!/usr/bin/env bash
# check-agent.sh <container> <allowed-ip|none>
#
# Run as root on a host that runs a Komodo Periphery agent (needs the docker CLI).
# Reads the running container's environment, which is what the agent actually
# started with, and checks four things:
#   1. remote terminals are disabled
#   2. Core's public key is pinned
#   3. the allowed-IP list is what you expect ("none" means no list is set)
#   4. no Core setting (KOMODO_*) reached the container
# Secret values are never printed.
#
# Exit status: 0 all pass, 1 at least one check failed, 2 the container can't be read.

set -u

container="${1:?usage: check-agent.sh <container> <allowed-ip|none>}"
expect_ips="${2:?usage: check-agent.sh <container> <allowed-ip|none>}"

env_out="$(docker exec "$container" env 2>/dev/null)" || {
  echo "FAIL  $container: cannot read its environment (is it running, and are you root?)"
  exit 2
}

failed=0
pass() { echo "PASS  $container: $1"; }
fail() { echo "FAIL  $container: $1"; failed=$((failed + 1)); }
value() { printf '%s\n' "$env_out" | sed -n "s/^$1=//p" | head -n 1; }

if [ "$(value PERIPHERY_DISABLE_TERMINALS)" = "true" ]; then
  pass "terminals disabled"
else
  fail "terminals are not disabled"
fi

if [ -n "$(value PERIPHERY_CORE_PUBLIC_KEYS)" ]; then
  pass "Core's public key is pinned"
else
  fail "no Core public key is pinned"
fi

actual_ips="$(value PERIPHERY_ALLOWED_IPS)"
if [ "$expect_ips" = "none" ]; then
  if [ -z "$actual_ips" ]; then
    pass "no allowed-IP list, as expected"
  else
    fail "an allowed-IP list is set ($actual_ips) but none was expected"
  fi
else
  if [ "$actual_ips" = "$expect_ips" ]; then
    pass "allowed IPs are $actual_ips"
  else
    fail "allowed IPs are '${actual_ips:-unset}', expected '$expect_ips'"
  fi
fi

if printf '%s\n' "$env_out" | grep -q '^KOMODO_'; then
  fail "holds Core settings (KOMODO_* variables)"
else
  pass "holds no Core settings"
fi

echo
if [ "$failed" -eq 0 ]; then
  echo "all checks passed"
  exit 0
fi
echo "$failed check(s) failed"
exit 1
