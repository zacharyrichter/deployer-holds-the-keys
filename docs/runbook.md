# Runbook

## Add an agent

1. **Start the agent on the new host by hand**, with terminals off, TLS on, Core's public key pinned (the same value the other agents use), the management host as its only allowed address, and a keys folder on the host mounted into the container, so the agent's own key pair survives a recreate. If it runs as a stack, tag it so the automatic deploy skips it.
2. **Add the host to the firewall alias** the agents' rule uses.
3. **Add the server in Core**, at `https://<address>:8120`. The agent enrolls when Core first connects, and Core stores its public key.
4. **Run [`check-agent.sh`](../files/check-agent.sh)** on the host. An agent that fails any line isn't done.

## Replace a secret

- **Single sign-on client secret:** create the new secret in the identity provider, put it in Core's settings file, recreate Core, sign in through single sign-on to test, then commit the file.
- **Session-signing secret:** change it in Core's settings file and recreate Core. Everyone is signed out.
- **Webhook secret:** change it in the action and in each repo's webhook. Pushes between the two changes won't deploy.

Recreate Core with `up -d`, not `down`: other stacks share the networks Core's file creates.

## Add a user

Create the account. For single sign-on, put the person in the admins group. Then enable the account in Core: new users are off until someone enables them. Every user can read every resource, so check that is acceptable first.

## Sign in with the break-glass account

Use it when the identity provider is down. Sign in with the local account at the same address, fix the identity provider, then sign out. If you used it for anything else, say so in the history of the private doc.

## Change Core's settings

1. Edit the file of the container that reads the setting. The compose variables file is only for Compose's own `${...}`; no container reads it.
2. Recreate with `up -d`.
3. Run [`check-core.sh`](../files/check-core.sh), and confirm you can still sign in.
4. Commit the change to the private repo.

## An agent's key changed

A rebuilt host, or an agent recreated without its keys folder, comes back with a new key pair, and Core refuses it. Clear the public key stored on that server in Core; the new key is recorded when the agent reconnects. Do this only when you know why the key changed. An unexpected change is exactly what the check is there to catch.

## Retire an agent

Remove the server in Core, remove the host from the firewall alias, stop the agent.
