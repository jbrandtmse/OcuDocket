## Tested on

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

Before release, a rehearsal ran this README's install commands as written on clean GitHub-hosted runners, on December 16, 2026 (run 49778391326). Three settings differed from a reader's run: `.env` named the Docker Compose project, the live weather feed was pointed at an address that does not exist, so no call reached the US National Weather Service, and the rehearsal set the list of steps that `release/steps` holds in its copy of the release tree. Its records are in [`docs/rehearsal/49778391326/`](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/49778391326/).

- **Linux on x86_64.** The runner image ubuntu24, version 20261129.29.1, with an Intel Xeon 6975P-C, 2 vCPUs and 8.2 GB of memory. Downloading the two images, 1.9 GB, took 1 min 1 s. With the images present, `./install.sh` took 2 min 38 s, and the decision list was complete 2 min 39 s after the command started. `./reset.sh` gave a usable screen again in 15 s.
- **Linux on aarch64 (arm64).** The runner image ubuntu24-arm64, version 20261213.212.1, with a Neoverse-N2, 2 vCPUs and 8.3 GB of memory. Downloading the two images, 2.1 GB, took 1 min 18 s. With the images present, `./install.sh` took 2 min 43 s, and the decision list was complete 2 min 46 s after the command started. `./reset.sh` gave a usable screen again in 19 s.
- **IPM, on x86_64.** A clean instance of the required image, on the runner image ubuntu24, version 20261129.29.1, with an AMD EPYC 7763, 2 vCPUs and 8.3 GB of memory. Counted from the start of the two IPM steps above, they returned after 1 min 44 s, and `IsReady()` printed 1 after 2 min 30 s, with the decision list complete.

On each runner the four task checks matched this README's figures. On the two Docker runners the guide's route through Approve, the decision log and the four task checks to its finish passed, and the README's next-expiring lot command gave the lot that task check 2 gives.

Release run 50167149289, on December 17, 2026, installed a release tree of version 1.0.0, with the steps this release switches on, by this README's install commands on clean GitHub-hosted runners: Linux on x86_64 and Linux on aarch64 (arm64). Both install jobs passed. Its records are in [`docs/rehearsal/50167149289/`](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/50167149289/). The jobs were `install-readme (ubuntu-24.04)` and `install-readme (ubuntu-24.04-arm)`. As in the rehearsal, `.env` named the Docker Compose project, and the live weather feed was pointed at an address that does not exist, so no call reached the US National Weather Service.

- **Linux on x86_64, release run.** The runner image ubuntu24, version 20261129.29.1, with an AMD EPYC 9V74, 2 vCPUs and 8.3 GB of memory. Downloading the two images, 1.9 GB, took 1 min 37 s. With the images present, `./install.sh` took 3 min 7 s, and the decision list was complete 3 min 9 s after the command started. `./reset.sh` gave a usable screen again in 18 s.
- **Linux on aarch64 (arm64), release run.** The runner image ubuntu24-arm64, version 20261213.212.1, with a Neoverse-V3, 2 vCPUs and 8.3 GB of memory. Downloading the two images, 2.1 GB, took 1 min 21 s. With the images present, `./install.sh` took 2 min 18 s, and the decision list was complete 2 min 19 s after the command started. `./reset.sh` gave a usable screen again in 13 s.

On both of these runners the four task checks matched this README's figures, the guide's route through Approve, the decision log and the four task checks to its finish passed, and the README's next-expiring lot command gave the lot that task check 2 gives.

During development OcuDocket was also installed on a Mac with Apple Silicon. That Mac is not a clean machine, and it is not listed here as tested.
