## Install into your own instance with IPM

If you run your own instance of the Supply Chain Orchestrator Community Edition image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`, you can install OcuDocket into it with the InterSystems Package Manager (IPM) instead of Docker Compose. Use a clean instance of that image. It does not install on plain InterSystems IRIS.

### From the package registry

In the `SC` namespace of an instance that has the package manager, one line installs the package published with the Open Exchange listing:

```text
zpm "install ocudocket"
```

If the package manager has no repository yet, run `zpm "repo -r -n registry -url https://pm.community.intersystems.com/"` first. If the instance has no package manager, do the copy and the two `%SYS` lines of "From this folder" first, then run the line above in place of `zpm "load /tmp/ocudocket"`. What the install does then is the same both ways, and "What the install does" below describes it.

### From this folder

Copy this folder to `/tmp/ocudocket` on the machine that runs the instance. If the instance runs in a container, the folder must be visible inside it at that path.

Open a terminal session in the `%SYS` namespace and run the next two lines. They load the package manager from this folder and map it into the `SC` namespace:

<!-- ci-run: ipm-manager -->
```objectscript
Do $SYSTEM.OBJ.Load("/tmp/ocudocket/docker/ipm/zpm-0.10.10.xml", "ck-d")
Do ##class(%IPM.Main).Shell("enable -map -ns SC -q")
```

Then open a terminal session in the `SC` namespace and run:

<!-- ci-run: ipm-package -->
```objectscript
zpm "load /tmp/ocudocket"
```

### What the install does

The install needs internet access to github.com: it fetches the dataset's files at a pinned commit and checks each file's SHA-256 before it loads anything.

The install ends before OcuDocket is ready: one last step runs in the background after `zpm` returns, and until it has passed, every press is refused and changes nothing. To see whether it has passed, run `Write ##class(OcuDocket.Core.SavedCopy).IsReady()` in the `SC` namespace: it prints 1 once it has, and 0 while it has not. If it keeps printing 0, the install did not finish: install again on a clean instance of the image. `zw ^OcuDocket.Config("afterInstall")` shows `passed` or `failed` and the step's lines; after a failed step, install again on a clean instance of the image. Once it has passed, open `/ocudocket/` on the instance's web server, for example `http://localhost:52773/ocudocket/`, and sign in with the account `sam` and the password `ocudocket`.

The IPM install has no saved copy and no reset. To start again, install on a clean instance of the image. The MCP server is a separate, optional piece that this package does not install.

<details>
<summary>What the install loads and checks, its stop messages, and the weather feed</summary>

The install loads the supplied dataset and the bill of materials, and checks every row count against the dataset's manifest. The terminal shows one line starting with `CHECK` for each of the 17 tables that matches. It compares the reference figures before it reports done: it works out each figure that the files under `expected/` give for the dataset and the as-of date, and the terminal shows one more line starting with `CHECK` for each figure that matches.

On an instance that already holds the supplied dataset, or its main tables without the bill of materials, it loads only what is missing and replaces or deletes nothing. For example, if the product's own loader filled the main tables but not the bill of materials, it loads the bill of materials only.

Any other state stops the install with this message, and nothing is installed:

> This instance already holds data other than the supplied dataset, so OcuDocket was not installed. Install OcuDocket on a clean instance of the required image, containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3.

The message names the first table that does not match. A table that differs from the manifest after the load also stops the install, with a message that names the table, its file and both row counts.

If a file cannot be fetched, or differs from the manifest, the install stops with a message that names the file, and nothing is installed.

A figure that differs from the files under `expected/` stops the install with a message that names the first figure that differs and says to install on a clean instance of the required image. An instance that held data before the install, with no reference figures to compare it with, stops in the same way.

Once OcuDocket is ready, its live weather feed asks the US National Weather Service for the warehouse's forecast and latest readings every 10 minutes by default. The install reads the weather source from the environment variable `OCUDOCKET_WEATHER_SOURCE` of the session that runs `zpm`; with that variable set to an empty value, the feed makes no call.

</details>
