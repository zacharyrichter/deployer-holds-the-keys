# What went wrong

Four things: three I found when I looked at what was actually running, and one an upgrade found for me.

## Every container got every setting

Core's compose file passed one settings file to the database, Core and the local agent. The file held Core's session-signing secret, its single sign-on client secret and the webhook secret, plus the agent's settings. The database and the agent never read most of it, but they held all of it. Anyone who could read either container's environment had Core's secrets.

I found it by reading the compose file against what each container needs, then confirmed it by listing each container's environment. I split the file into three, and the database container now gets only its own login. [`check-core.sh`](../files/check-core.sh) fails if a container holds another's settings.

## The agent outside the pipeline was the open one

Four agents were covered by the fleet's standards and docs (three run as stacks, one runs beside Core): terminals off, an allowed address, Core's key pinned. The fifth, on the storage host, doesn't run as a stack. Its environment had terminals enabled and no allowed-address list.

I found it by reading the running container's environment, not a config file. I set both, and checked Core could still reach it. [`check-agent.sh`](../files/check-agent.sh) now covers all five the same way.

## An account nothing used

The users list had a service account left over from setting up the update automation. Nothing in the setup referenced it. I found it by listing the users and asking what each one was for. I deleted it. The users page is in the by-hand checks, so a new account that appears without a reason is noticed.

## An upgrade changed who the agents were

After an upgrade, Core refused two of the agents: it couldn't validate their public keys. The new version expects each agent to generate its own key pair and keep it. The agents had nowhere persistent to keep one, and Core still held the key I had set by hand on each server.

I gave every agent a keys folder on its host, mounted into the container, cleared the old key on each server in Core, and let Core record each agent's new key when it reconnected. Without the folder, every recreate would have produced a new identity, and keeping the agents connected would have meant re-trusting them each time. That habit is the one that would let a swapped agent through, so the key had to be something the agent keeps.
