# Design

## What Core reaches

| Host | Agent address | How Core gets there |
|---|---|---|
| Management host (Core's own) | `https://agent:8120` | The internal network between the containers. The port isn't published on the host |
| App host | `https://10.0.2.4:8120` | One firewall rule: the management host to the agents' port |
| Edge host (internet-facing) | `https://10.0.3.4:8120` | The same rule, plus the host's own firewall rules |
| Monitoring host | `https://10.0.0.8:8120` | Same subnet as the management host, so no firewall between them |
| Storage host | `https://10.0.2.120:8120` | The same rule, to the container's own address |

Every agent has terminals off, TLS on and Core's public key pinned. Each also has its own key pair, kept in a folder on its host and mounted into the container, so recreating the container doesn't change who the agent is. An agent enrolls itself the first time Core connects, and Core stores its public key. Four also list the management host (`10.0.0.6`) as their only allowed address. The agent on the management host has no list, because nothing outside Docker can reach it. The agents that run as stacks are tagged so the automatic deploy never redeploys them.

Three locks sit between a stranger and an agent: the firewall rule, the agent's allowed address and the pinned key. A machine that gets past the first two still can't pass as Core without Core's private key. The check runs both ways: Core rejects an agent whose key doesn't match the one it stored, so a replaced agent isn't trusted just because it answers at the right address.

## Why terminals off isn't the control

Each agent mounts the Docker socket. Anyone who can tell it to deploy a stack can run a container with the host's root directory mounted. Turning terminals off removes the interactive shell, which is a convenience for an attacker and a convenience for me. It doesn't remove the reach. So the controls that matter are the ones in front of Core: who can reach it and who can sign in.

## Who can sign in

| Path | Account | Role |
|---|---|---|
| Identity provider (single sign-on) | One account | Admin |
| Local password | One account | Super admin, for break-glass |

Both accounts are mine. There are no user groups and no service accounts.

The identity provider's application for Core has one binding, to the admins group, with the policy engine set to "any". Core trusts the group audience from the provider.

| Setting | Value |
|---|---|
| Local login | on |
| Single sign-on | on |
| New user registration | off |
| New logins enabled automatically | off |
| Non-admins creating resources | off |
| Every user can read every resource | on |
| Session lifetime | one week |

Core sits behind the reverse proxy, which does no extra sign-in in front of it. Core does its own. The firewall decides who can reach it at all: my devices on the user network and the VPN, and the Git server for the webhook.

The local account exists for one reason. The identity provider runs on a host Core deploys, so if the identity provider is down, single sign-on can't be used to fix it. The local account signs in with a password at the same address.

## What Core holds

| Item | Used for | Copies outside Core's database |
|---|---|---|
| Database password | Core and the database | The compose variables file in a private repo |
| Session-signing secret, single sign-on client secret | Core | Core's settings file in the same repo |
| Core's private key | Proving Core's identity to agents | A keys folder, restored from backup on a rebuild |
| Core's public key | Each agent, to pin it | Each agent's settings |
| Each agent's private key | Proving the agent's identity to Core | The agent's keys folder on its host, and that host's backup. Core keeps only the public key |
| Git account | Reading four stack repos, writing one | None |
| Registry account | Pulling images | None |
| Webhook secret | Checking pushes | Core's settings file, the configuration repo, each repo's webhook |
| One notification token | The alerter | The configuration repo |

The database also holds the Git and registry tokens, so Core's weekly database backup and the host's VM backup hold them too.

Git access is split. The Git account reads the four stack repos and writes only to the repo where Core's daily job commits its own configuration. So a compromised Core can't push to the stack repos, and can't rewrite what is reviewed and merged there.

## The webhook

Each stack repo has a push webhook that posts to a Core endpoint. Core checks the request against the webhook secret, then runs an action that starts one fixed procedure, but only if a pushed commit is the update bot's. The procedure pulls the four repos and deploys the stacks whose files changed, except those tagged as critical or as templates.

The payload decides whether the procedure starts, not what it does. Someone who held the secret could start the procedure. They couldn't choose what it deploys: that is whatever is already in the repos. What the filter and the tags protect is covered in [trust-but-verify](https://github.com/zacharyrichter/trust-but-verify).

## Settings kept on purpose

- **Double-click instead of a confirmation dialog.** Destructive buttons act at once. The two admin accounts are the only ones that can reach them.
- **Every user can read every resource.** With only the two admin accounts, it reaches no one else. It matters only if a non-admin account is ever added.
- **One-week sessions.** A signed-in browser stays signed in for a week.
