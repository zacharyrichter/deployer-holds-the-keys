# deployer-holds-the-keys

**The tool that deploys to every host can run anything as root on all of them. So the work isn't hardening the tool. It's controlling who can reach it, who can sign in to it, and what each part of it is allowed to hold.**

One Komodo Core deploys Docker stacks to five hosts. Each host runs a Periphery agent that mounts the Docker socket. Whoever controls Core can start any container, including one that mounts the host's disk, on all five. This repo is how that reach is bounded, and the two scripts that check the result.

```
 my devices ──443──▶ reverse proxy ──▶ Core ──▶ database
 Git server ──443──▶ (push webhook)      │  └──▶ local agent (internal network only)
                                         │
                  one host, one port, one direction
                                         ▼
   agent: app host   agent: edge host   agent: monitoring host   agent: storage host
   each one:  terminals off · Core's public key pinned · its own key kept on the host
              allowed address = the management host

   check-core.sh    each container holds only its own settings; sign-in settings are still locked
   check-agent.sh   terminals off, key pinned, allowed address as expected, no Core settings inside
```

## The ideas that matter

1. **Reach is root, so the controls are on who becomes an admin.** Turning the agents' terminals off removes the remote shell. It doesn't stop an admin deploying a stack that mounts the host's disk. So the real controls sit in front of Core, not on the agents.
2. **Core connects out; agents never connect in to Core.** The firewall allows only the management host to the agents' port. Each agent also lists that host as its only allowed address and pins Core's public key, so a different machine can't pose as Core, even from the right address. It works the other way too: each agent has its own key pair, and Core accepts an agent only with the key it recorded when that agent enrolled. The agent on Core's own host isn't published at all.
3. **Sign-in is the identity provider's, for admins only.** Core's single sign-on is bound to one group. Registration is off, a new user isn't enabled until I do it, and non-admins can't create resources.
4. **Two ways in don't go through the identity provider, and both are deliberate.** A local break-glass account exists because the identity provider runs on a host Core deploys. A push webhook exists so approved changes deploy on their own, and it can only start one fixed procedure.
5. **Each container holds only its own settings.** Core's secrets used to reach the database and the agent because one file was passed to all three. Now there are three files, and a script fails if that drifts.
6. **Git access is read-only except for one repository.** Core can read the repos it deploys from. It can write only to the repo where it records its own configuration.
7. **Check what is running.** Both scripts read the running containers' environments, which is what the software actually started with, not what a file says.

## What's here

| Path | What it is |
|---|---|
| [`docs/design.md`](docs/design.md) | What Core reaches, who can sign in, what Core holds and where the copies are, the webhook, the settings kept on purpose |
| [`docs/runbook.md`](docs/runbook.md) | Adding an agent, replacing a secret, adding a user, the break-glass sign-in, an agent whose key changed, retiring an agent |
| [`docs/verification.md`](docs/verification.md) | The two scripts with expected output, and the checks that are done by hand |
| [`docs/what-went-wrong.md`](docs/what-went-wrong.md) | Four things I found when I looked at what was actually running, or when an upgrade broke it |
| [`files/check-core.sh`](files/check-core.sh) | Run on Core's host: each container holds only its own settings, and sign-in settings are as set |
| [`files/check-agent.sh`](files/check-agent.sh) | Run on a host with an agent: terminals off, key pinned, allowed address, no Core settings |

## Limits

- **A Core admin is root on every host.** The design makes becoming one hard. It doesn't make it harmless.
- **The break-glass account sidesteps the identity provider.** It signs in with a password at the same address. It exists so a broken identity provider can be fixed, and it's the weakest of the ways in.
- **The secrets are in private Git repositories.** Core's settings files, the webhook secret and a notification token are committed, so a rebuild starts from them. That is accepted, and it means the Git server is part of what protects them.
- **Double-click, not a confirmation dialog.** Buttons act at once. Only the two admin accounts can reach them.
- **The scripts see only what they're run against.** Users, Git and registry accounts and the identity provider's binding are checked by hand ([`docs/verification.md`](docs/verification.md)).

## Related

- [trust-but-verify](https://github.com/zacharyrichter/trust-but-verify): the gating on what the webhook is allowed to deploy automatically.
- [air-gap-the-keys](https://github.com/zacharyrichter/air-gap-the-keys): the management zone Core lives in.
- [same-rules-every-zone](https://github.com/zacharyrichter/same-rules-every-zone): the firewall rules that decide who reaches Core and the agents.
- [no-open-doors](https://github.com/zacharyrichter/no-open-doors): the internet-facing host, which runs one of the agents.
- [diff-is-the-audit](https://github.com/zacharyrichter/diff-is-the-audit): the fleet standard for the agents, which this repo explains and checks.

Everything here is sanitized: the domain is `example.net`, addresses are `10.0.x.x`, and hosts are named by role.

MIT licensed. See [`LICENSE`](LICENSE).
