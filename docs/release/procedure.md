# Release procedure

This is the order of the release, from the feature freeze to the day the repository goes public. A step marked (owner) is the owner's act: it says what to do, what was checked and what to wait for, and nothing in this document or in any script it names carries it out. No script here runs an owner step by itself, and none pushes, tags, publishes, turns the demo's gate off or changes the repository's visibility.

The release is made from a release tree: `ci/release-tree.sh` assembles it from the build branch, and main shows the release tree that step 7 builds with the same scripts, from the head that a green run of `ci.yml` checked, or from a later head that the rule of step 7 allows.

## 1. Feature freeze

Feature freeze: Thursday, December 17, 2026, 8 PM Pacific. A build step not complete with its tests then is cut.

The owner lifted this freeze on December 17, 2026. The code freeze, at the end of this document, is unchanged.

If a step is cut before the code freeze, it has no README text and no bonus row. Planned work survives a cut in this order: health view, second dataset, step 3, soft goods, back-test, MCP server.

## 2. Switch on the steps complete at the freeze

The build branch's `release/steps` holds `0`, and no change to it is made. The release's list goes into the release tree alone:

```sh
bash ci/release-tree.sh <folder> --ref <head> --steps "0 1 2a health-view 3 soft-goods back-test"
```

`<head>` is the reviewed head that step 3 pushes, so that the tree is assembled from the commit the run checks; step 7 says when a later head may stand in for it. The list is the list the online demo runs, with step 0 at its head. `second-dataset` is left out of it because the dataset generator reads that step and nothing else does. A step that is cut is taken out of the list.

Step 1 is switched on here, before the README's task commands are said to answer: the humidity alerts of task 3 are step 1's, so the README's task checks match with the list set.

`ci/release-tree.sh` writes `release/steps` in the tree with one name per line, and it refuses a list that `ci/steps.py` refuses: an unknown name, or `health-view` without step 1. In the tree's `_bmad-output/` and `docs/handoff/` it rewrites an absolute machine path, because the build's records name the machines they ran on. Check the tree with:

```sh
python3 ci/steps.py check <folder>
python3 ci/readme.py check <folder>
bash ci/release-check.sh <folder>
```

`ci/release-check.sh` runs `ci/public-check.sh tree` on the tree. Each of the three prints no FAIL line when the tree is ready.

## 3. Assemble the release tree and run every install tier on it

Push the reviewed head to a new branch named `ci-check/<name>`: on a branch that was pushed before, tier 2's gate compares the head with the earlier push and can leave tier 2 out. `.github/workflows/ci.yml` runs on such a branch and on demand, and on no push to main. The run holds 13 jobs: `static`, `demo-tier1`, `static-checks`, `tier2` (two parts), `tier3`, `release-tree`, `install`, `install-readme (ubuntu-24.04)`, `install-readme (ubuntu-24.04-arm)`, `install-probes`, `install-refusals` and `ipm-install`.

The `release-tree` job assembles the tree, builds the screen and runs `ci/release-check.sh`. Every install job unpacks that tree. The two `install-readme` jobs run the README's install commands on the release tree with the steps of step 2, on an x64 runner and on an arm64 runner. The other install jobs run the tiers on the tree with step 0, as the build branch holds it.

The run is green when every job concludes success with no rerun. Tier 3's disk reading stays below 96 percent; at 96 percent or more, stop and read the job's log before going on.

This release's run was run 50167149289, on December 17, 2026: all 13 jobs concluded success with no rerun, and tier 3's highest disk reading was 95 percent. Its install records are in `docs/rehearsal/50167149289/`. It checked the commit `09336225ca1e0e4976241cfaec471a4fd10f58c1`, which is `<the run's head>` in the rule of step 7. The head that the green run checked is the head that step 7 builds main from, or a later head under the rule that step gives.

## 4. The rehearsals

The hosted rehearsal ran the README's install commands as written on clean GitHub-hosted runners on December 16, 2026. Its machines and times are on [Tested on](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/41-tested-on.md), and its records are in `docs/rehearsal/49778391326/`. The newcomer timing, on the demo script and on the whole guide, is kept by the Contest Planner.

## 5. The demo: a new volume, its tests, then the gate off (owner)

What to do: put the release tree on the demo's host on a new volume with `bash demo/deploy.sh --config <file> --from <folder> update`, where `<folder>` is the release tree of step 2. Then, on a workstation, run `bash demo/tests/all.sh` part by part (`bash demo/tests/all.sh --list` names the parts) and run the demo's release test against the new volume. Each `read -rs` waits for one password and does not show it, so that neither password is on a command line or in the shell's history:

```sh
read -rs DEMO_GATE_PASSWORD && export DEMO_GATE_PASSWORD
read -rs DEMO_SHIPPED_PASSWORD && export DEMO_SHIPPED_PASSWORD
python3 -I demo/release-test.py https://demo.ocudocket.com
```

When both pass, set `DEMO_GATE=off` in the host's `demo/.env` and recreate the proxy container (the service `caddy` of `demo/compose.yml`) so that it reads the file.

What was checked: each part of `bash demo/tests/all.sh` must print its PASS count from `demo/tests/expected-totals.txt` and no FAIL, and the run ends with `TOTAL` and `failed=0`. The release test prints one line for each check and ends with `failed=0`. Exactly `off` opens the demo to everyone; any other value, or none, keeps the gate on.

Wait: for the owner to say that the new volume is up, the parts agree with their totals and the release test passes, before the gate is turned off. Then open `https://demo.ocudocket.com/` in a browser that holds no cookie of the demo and see the sign-in page with the button "Enter the demo".

## 6. The hour of the demo's daily install

Set `DEMO_INSTALL_HOUR=6` in the deploy configuration before the update of step 5, so that the daily install runs at 06:00 UTC. The value is an hour of the day in UTC, from 0 to 23, and `demo/deploy.sh` sends it to the host with the other settings when it runs `up` or `update`.

## 7. Push the release to main and tag it (owner)

What to do: first run the terms scan on the release tree of step 2, with the Contest Planner's terms file and a hit list that are both outside this repository:

```sh
python3 ci/terms-scan.py --terms <terms file> --out <hit list file> <folder>/_bmad-output <folder>/docs/handoff
```

Before you push, the Contest Planner has ruled on every hit of the terms scan (`ci/terms-scan.py`) over the release tree's `_bmad-output/` and `docs/handoff/`. The scan's terms and its hit list are not part of this repository. Then build main's commit from the release tree of step 2. Make that tree from the head that the green run of step 3 checked, or from a later head. A later head stands in for it when `git diff --name-only --no-renames <the run's head> <head>` lists no path outside `docs/`, `_bmad-output/`, `ci/tests/` and `python/tests/` (documents, run records, tests and build records; `--no-renames` lists a moved file under its old path and its new path), when `git diff <the run's head> <head> -- docs/readme/` changes no line of a command block (the install jobs run the README's install commands as written), and when these pass on that head on your workstation: tier 1 (`bash ci/tests/python-unit.test.sh`), the `ci/release-tree.sh` command of step 2 with its step list (which runs `ci/release-check.sh` on the tree) and the terms scan above. A change to any other path needs a new green run of step 3 first. Run `git fetch origin` first, so that `origin/main` is current. The commit has no parent, so main has a history of one commit.

```sh
bash ci/release-commit.sh <folder> --orphan
```

It prints the commit, the history check's result and the command to push it: `git push --force-with-lease origin refs/release/candidate:refs/heads/main`. That is a forced push, and it replaces main's history with the one commit; it is the owner's act. A history check that did not run to the end is not a clean result. Run the push command, then tag the commit `v1.0.0` and push the tag:

```sh
git tag v1.0.0 refs/release/candidate
git push origin v1.0.0
```

What was checked: the head that the tree was built from is the head that the green run checked, or a later head that passes the rule above. The terms scan of the release tree's `_bmad-output/` and `docs/handoff/` has no hit that the Contest Planner has not ruled on. The commit's tree is the release tree, file for file, with `web/dist/` and `contract/ocudocket-api.json` that `.gitignore` leaves out of the build branch. The bundle is the same bytes that `ci/contract.py bundle` writes for the tree. `ci/steps.py check` and `ci/public-check.sh tree` pass on the tree, and the history check's result for the one commit is printed. The script writes the local ref `refs/release/candidate` and nothing else; it pushes nothing.

Wait: for the owner to push and tag, and for the push to show on the repository's main branch. The README's links to main work once the repository is public.

## 8. Publish the IPM package through the Open Exchange listing (owner)

What to do: publish the package `ocudocket`, version `1.0.0` (the `module.xml` of the tagged commit), through the Open Exchange listing.

What was checked: the `ipm-install` job of the release run installed the release tree, with step 0 as the build branch holds it, with the README's IPM commands on a clean instance of the required image, and its check passed. The IPM install with the release's steps passed in the hosted rehearsal of step 4.

Wait: for the owner to confirm that the package is published. After that, test the published package as the last item under "After the push".

## 9. Release notes (owner)

What to do: create the GitHub release for the tag `v1.0.0`, with the text of `docs/release/notes.md` as its notes.

What was checked: `docs/release/notes.md` lists the release by build step and says how to move from an earlier version. `python/tests/test_release_docs.py` pins its text, and the wording checks of the README's parts read it.

Wait: for the owner to confirm that the release is created.

## 10. Submit the listing (owner)

What to do: submit the Open Exchange listing with the text that the Contest Planner supplies, placed word for word. Before it goes in, run `python3 ci/listing-check.py <file>` on the text.

What was checked: `ci/listing-check.py` passes when the text holds the README's TL;DR (`docs/readme/01-tldr.md`) word for word and the demo's address `https://demo.ocudocket.com/`, and no bracketed review marker is left.

Wait: for the owner to confirm that the listing is submitted.

## 11. The contest application (owner)

What to do: submit the entry in the contest application, with the address of the repository, the listing and the demo's address as the Contest Planner gives them.

What was checked: the demo's address is the one in the README, the listing and `docs/release/notes.md`, and the listing check of step 10 passed.

Wait: for the owner to confirm that the application is in.

## 12. The last check, then the hand-over

Run the last check on the release tree and on the history that will be public:

```sh
bash ci/public-check.sh tree <folder>
bash ci/public-check.sh history <repository> origin/main
python3 ci/terms-scan.py --terms <terms file> --out <hit list file> <folder>/_bmad-output <folder>/docs/handoff
```

The tree passes when no FAIL line is printed: no machine path, no secret form, no reference source and no `irislib/` or `irissys/` path. `ci/release-commit.sh` ran the history check on the candidate; run it again on `origin/main` after the push. A FAIL line names the file, the line and the earliest commit that holds it.

The terms scan, which step 7 runs before the push, lists each place where a term of the Contest Planner's list appears in the records that the release tree carries, as a Markdown table in the `--out` file. It prints counts and nothing else: no term, no line of a file and no file name. It refuses an `--out` file inside a scanned folder or inside a git repository, and it writes nothing then. The terms file and the hit list stay outside this repository, and the Contest Planner rules on every hit before the push of step 7.

Main's history is the commit that step 7 pushed, whose tree is the release tree that the terms scan and `ci/public-check.sh tree` read, and any README commit of the last section made since. Every other branch of the repository holds the build's records as they were written, before the release tree rewrote them, and step 13 deletes those branches before the repository goes public.

The scheduled demo check, `.github/workflows/demo-check.yml`, runs from the default branch. After the push, run it once by hand on main and confirm that it passes. It needs the repository secret `DEMO_GATE_PASSWORD`.

Then hand over to the Contest Planner's pre-flip list. The list is kept outside this repository and is run by the Contest Planner; this document does not copy it.

## 13. Back up the repository and delete the branches other than main (owner)

What to do: make a local mirror backup of the repository, outside this repository, and then delete every remote branch except main: the `ci-check/` branches, the `rehearsal/` branches, the epic branch and the feature branch.

```sh
git clone --mirror <repository address> <backup folder>
git ls-remote --heads origin
git push origin --delete <branch> <branch> <branch>
```

Name each branch of the list that is not `refs/heads/main` after `--delete`, without its `refs/heads/` prefix, and delete them in as many pushes as you like. Deleting branches is the owner's act: no script here does it. Keep the backup folder, which holds every branch and every tag, and never push it.

What was checked: the list of branches comes from `git ls-remote --heads origin`, not from memory. Before any branch is deleted, the backup holds every branch of that list (`git --git-dir <backup folder> for-each-ref refs/heads` lists them). Run `git ls-remote --heads origin` again after the deletions: it lists `refs/heads/main` and no other branch. `gh pr list --state all` lists no pull request, because a pull request keeps its commits after its branch is deleted.

Wait: for the owner to say that the backup is made and that `git ls-remote --heads origin` lists main alone.

## 14. Make the repository public (owner)

What to do: run `git ls-remote --heads --tags origin` again, just before the change, and confirm that it lists `refs/heads/main` and `refs/tags/v1.0.0` and nothing else. Then change the repository's visibility to public.

What was checked: the last check of step 12 passed on the tree and on main's history, the branches other than main are deleted (step 13), and the Contest Planner's pre-flip list is done.

Wait: for the owner to confirm the change and for the Contest Planner to report that the pre-flip list is complete.

## 15. Run the workflow on main, if you choose (owner)

What to do: once the repository is public, decide whether to run `.github/workflows/ci.yml` on main. The workflow runs on a push to a `ci-check/` branch and on demand (`workflow_dispatch`); a push to main starts no workflow. Whether to start it on main is the owner's choice; the release does not wait for it.

What was checked: hosted minutes for a public repository are free, so a run on main costs none. The run of step 3 is the check of the release. Some jobs of the workflow check the build branch's rules: the static checks need `release/steps` to be the single line 0 and the screen's build and the contract bundle to be untracked, and some tests of the tier and install jobs expect what step 0 alone shows. The release tree carries a steps list, the build and the bundle, so a run on main can report those jobs red.

Wait: for the owner to say whether the run is started. If it is, wait for every job to finish and read each result before relying on it.

## After the push

Once main holds the release and the repository is public, open the README's links to main, among them the link to the contract bundle `contract/ocudocket-api.json`. Then install the published package on a clean container of the required image and end with the check of the `ipm-install` job (`bash ci/install-tier.sh --tree <folder> --ipm`). The commands that install from the published listing are written once the owner has published the package: the README's IPM commands load the package from a folder. IPM has no reset: install again on a clean instance of the image.

## Demo deploys after the release

Once main holds the release, every later deploy or redeploy of the demo uses the commit of main or the tag `v1.0.0`, from a fresh clone of the repository. The deploy names the tag with `--ref`, and after step 13 a fresh clone holds main and the tag and no build branch, so a deploy never uses a commit of a build branch.

```sh
git clone <repository address> <clone folder>
cd <clone folder>
bash demo/deploy.sh --config <file> --ref v1.0.0 up
```

`demo/deploy.sh` assembles the tree to deploy with `ci/release-tree.sh` from the `--ref` it is given. Built from the tag, that tree is the release tree of step 7, file for file, and `ci/release-check.sh` passes on it; a README commit of the last section changes README files and nothing else. When its package is the one that step 5 put on the host, the command is `up`: it copies the tree to the host, restarts the proxy and the gateway, and writes the label. `update` puts a package that differs from the host's on a new volume, and it refuses the package the host already runs. The package digest reads every file under `python/`, its tests included, so when step 5 put a tree from an earlier head on the host and a file under `python/` changed before the head of step 7, `up` stops with one line that names `update`: run the command with `update` then. The deploy's label is `v1.0.0` when the ref is the tag `v1.0.0`.

## The public release and the code freeze

The public release is the owner's call: a weekday if everything is complete and green, otherwise Saturday, December 19, with Sunday, December 20, in reserve.

Code freeze: Sunday, December 20, 2026, 11:59 PM Eastern (8:59 PM Pacific). Nothing is released after it.

After the code freeze, commits to the README, for the survey, article and video rows of the bonus table, continue until December 27, and they change nothing else.

A later commit to the README is the owner's act, and it goes onto main's present history: main keeps its one release commit and gains the new commit after it. The commits are the survey, article and video rows of the bonus table. Make each one in a fresh clone of main, never in a clone of a build branch, and build it from a copy of the clone's files in a new folder outside the clone:

```sh
git clone <repository address> <clone folder>
cd <clone folder>
# change a README part under docs/readme/ and the same lines of README.md, and nothing else
git status --short
git add docs/readme/<part> README.md
git checkout-index -a --prefix=<tree folder>/
python3 ci/readme.py check <tree folder>
python3 ci/terms-scan.py --terms <terms file> --out <hit list file> <tree folder>/_bmad-output <tree folder>/docs/handoff
bash ci/release-commit.sh <tree folder> --onto origin/main
```

`git status --short` lists the changed README files and no other. The tree comes from the clone: main's commit is the release tree, file for file, with the screen's build and the contract bundle that `.gitignore` leaves out of the build branch, and `git checkout-index` copies every file of the clone's index, the change included, into `<tree folder>`, which is the `<tree>` of the script. The tree is never the clone's own folder: the script commits every file of its `<tree>`, and the Python that its checks run leaves compiled files (`__pycache__/`) in the clone, which `git status` does not list. The mirror backup of step 13 is not used: it has no work tree, and nothing is pushed from it. The Contest Planner rules on a hit of the terms scan before the push, as in step 7. No `git fetch origin` runs between the clone and the script: `origin/main` is then the commit that the clone checked out, and the script makes it the new commit's one parent. It runs `ci/steps.py check` and `ci/public-check.sh tree` on the folder, and it refuses, with a message, when either fails, or when the build or the bundle is missing or the bundle is not what `ci/contract.py bundle` writes for the folder. It writes the local ref `refs/release/candidate`, prints the result of the history check and prints the push command; it pushes nothing. A history check that did not run to the end is not a clean result: the script prints no push command then. Then push, as a normal push:

```sh
git push origin refs/release/candidate:refs/heads/main
```

The push is not forced, and it is the owner's act. It is refused when main has moved since the clone, so it never takes out a commit pushed from another clone; make the commit again in a fresh clone. After the push, run `ci/public-check.sh history <repository> origin/main` as in step 12.

The IPM and Online Demo rows are not made by this route alone: placing them also changes `python/tests/test_readme_whole_entry.py`, which lists the two rows as not yet placed and fails when either is in the table.
