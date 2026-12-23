## Install

OcuDocket runs only on InterSystems Supply Chain Orchestrator. You need Docker with Docker Compose, and a free host port. The install uses the Supply Chain Orchestrator Community Edition image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`; Docker fetches it on the first install when it is not already there. The install needs internet access to github.com: it fetches the supplied dataset's 17 files from the contest's GitHub repository at a pinned commit (from github.com and raw.githubusercontent.com), and checks each file's SHA-256 against the dataset's manifest before it loads anything.

Get the repository:

```text
git clone https://github.com/jbrandtmse/OcuDocket.git
cd OcuDocket
```

Then run this in the repository's folder:

<!-- ci-run: install -->
```sh
./install.sh
```

The script checks that Docker runs, picks a free host port once (52773, or the next free one) and pins it in `.env`, starts OcuDocket, waits until it is healthy and prints the address, for example `http://localhost:52773/ocudocket/`. The first start restarts the container once, on purpose; the script keeps waiting. The ports are published on 127.0.0.1, so the address opens on the machine that runs Docker; from another machine, use an SSH tunnel to the port.

With the images already there, the command took between 2 min 18 s and 3 min 7 s in four installs on clean GitHub-hosted runners, on Linux x86_64 and arm64 ([the records of those installs](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/41-tested-on.md)).

On a machine without the two images, the install also fetches them, which took between 1 min 1 s and 1 min 37 s more on those runners. During development OcuDocket was also installed on a Mac with Apple Silicon. That install is not among the recorded ones. Windows through WSL 2 is not tested.

Sign in with the account `sam` and the password `ocudocket`.

The script also builds and starts Apache Superset. The four tasks and the Bonus Table do not rest on it, so for a quick look you can install without it: see the options.

<details>
<summary>Options: install without Superset, another account, port or as-of date, and the weather feed</summary>

`./install.sh` also builds and starts Apache Superset, on a second host port, after it has started OcuDocket. If Superset cannot be built or does not become healthy, the script still prints OcuDocket's address and OcuDocket runs, but the script ends with exit code 1. To install without Superset, put the line `COMPOSE_PROFILES=` in `.env` before the first install. See [Superset](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/15-superset.md).

To use another account name, password, as-of date or port, create a file named `.env` in the repository's folder before you install, with the lines you want to change:

```text
OCUDOCKET_USER=sam
OCUDOCKET_PASSWORD=ocudocket
OCUDOCKET_AS_OF=2026-12-11
#OCUDOCKET_WEB_PORT=52773
```

`.env.example` lists these values and more that you can set. The as-of date is set at install only; the default is Friday, December 11, 2026.

An install with a later as-of date works from the same data: the dataset cannot know what arrived or shipped after its snapshot date, Friday, December 11, 2026.

OcuDocket's live weather feed asks the US National Weather Service for the warehouse's forecast and latest readings every 10 minutes by default. To install without it, put the line `OCUDOCKET_WEATHER_SOURCE=` in `.env` before you install; the feed then makes no call.

</details>

### With no bash

Where there is no bash, run this in the repository's folder:

<!-- ci-run: no-bash -->
```sh
docker compose up -d
```

When `docker compose ps` shows the container as healthy, open `http://localhost:52773/ocudocket/`. This path uses port 52773 and does not pick another one.

### Try a warehouse task

Once you are signed in, try a warehouse task: with the guide on, open "Warehouse dashboard" under "The four tasks" on the home view. Task check 4 sets this README's figure for each KPI of task 4 beside its figure now. "Five minutes as Sam" walks the same task after a decision.
