# Verification

Both scripts read the running containers' environments, so they check what the software started with. Neither prints a secret value. Run them as root on the host.

## Core's host

```bash
sudo bash files/check-core.sh
```

Expected:

```
PASS  core-db holds no KOMODO_* variables
PASS  core-db holds no PERIPHERY_* variables
PASS  core holds no PERIPHERY_* variables
PASS  agent holds no KOMODO_* variables
PASS  core: KOMODO_OIDC_ENABLED=true
PASS  core: KOMODO_DISABLE_USER_REGISTRATION=true
PASS  core: KOMODO_ENABLE_NEW_USERS=false
PASS  core: KOMODO_DISABLE_NON_ADMIN_CREATE=true

all checks passed
```

The container names default to the ones in the compose file and can be overridden with `DB_CONTAINER`, `CORE_CONTAINER` and `AGENT_CONTAINER`. A `FAIL` line says which container holds a setting it shouldn't, or which sign-in setting changed.

## Each agent

```bash
sudo bash files/check-agent.sh <container> <allowed-address|none>
```

The second argument is the allowed address the agent should have. `none` means no list is set, which is right for the agent on Core's host.

```bash
sudo bash files/check-agent.sh agent none          # on Core's host
sudo bash files/check-agent.sh agent 10.0.0.6      # on every other agent
```

Expected:

```
PASS  agent: terminals disabled
PASS  agent: Core's public key is pinned
PASS  agent: allowed IPs are 10.0.0.6
PASS  agent: holds no Core settings

all checks passed
```

## By hand

| Check | Where | Expected |
|---|---|---|
| Servers connected | Core's server list | Every server shows connected |
| Users | Core's users page | Exactly the two admin accounts, no service accounts |
| Git and registry accounts | Core's providers page | One Git account and one registry account |
| Sign-in binding | The identity provider's application for Core, bindings tab | One binding, the admins group |
| Webhook | Each stack repo's webhook list | The push webhook, delivering without errors |
| Firewall | The firewall's rule counters | The agents' rule counts traffic only from the management host |
