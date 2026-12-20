# Deferred Work Ledger

See _bmad/custom/skill-rules.md Rule 15 (entry grammar) and Rule 17 (the drain).

### DW-1: Record the x64 install time, CI-runner restore time and CI job times from the first GitHub Actions run of ci.yml
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: the workflow runs only on push/PR to main or manual dispatch; a run spends the owner's Actions minutes on a private repo
- 2026-11-30T23:17:02Z status=decision-pending owner=burndown by=spec_gate note=human=run .github/workflows/ci.yml once (workflow_dispatch or the first merge to main) and paste the install_seconds/reset_seconds into addendum.md
- 2026-12-01T09:44:44Z occurrence=1-9-the-supplied-dataset-loads-with-checked-row-counts-and-the-i
- 2026-12-01T22:54:04Z occurrence=1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst note=static job (10 min) now runs web.test.sh (npm ci, ng test, two production builds): 7 s locally with packages installed
- 2026-12-03T02:42:18Z status=dropped by=unattended note=action_item:epic-1-retro-item-1-a-1-run-the-first-github-actions-workflo

### DW-2: A failed capture or restore keeps its flag; after-start writes neither ready nor failed, so install.sh/reset.sh wait out 600s/300s with no reason (also an empty or unknown flag verb)
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: docker/before-start.sh keeps the flag on capture/restore FAILED; docker/after-start.sh does nothing while a flag exists
- 2026-11-30T23:51:15Z status=routed owner=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=harvest note=Story 1.3 hardens capture/restore and forced-failure copies are its scope
- 2026-12-01T05:32:37Z status=resolved-by:1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=adjudication note=before-start writes a plain failed line on every failed-copy path and keeps the flag; reset.sh prints it and exits 1; pinned by failure-chain.test.sh and install-tier --down/--stack checks (CR real runs 5-6 s to failure)

### DW-3: Test classes and test doubles ship in the OcuDocket package and every saved copy
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: low | fix-risk: med | footprint: in-story
- evidence: module.xml Resource OcuDocket.PKG and the Dockerfile COPY src/ load OcuDocket.Test.* (8 test classes, ConfigEnv, SavedCopyFolder) into every install; the install tier runs them in place
- 2026-12-01T00:40:29Z status=wontfix-accepted owner=1-1-install-ocudocket-with-one-command-and-read-its-status-call by=cr note=reopen_if=a published package (IPM or Open Exchange) must not carry OcuDocket.Test, or a test class changes demo state

### DW-4: ClockTest reads the platform clock directly to check Clock.Now
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: low | fix-risk: low | footprint: in-story
- evidence: OcuDocket.Test.Core.ClockTest compares Now() with two independent UTC clock reads; AD-3 says a CI scan fails on any other clock read
- 2026-12-01T00:40:29Z status=by-design owner=1-1-install-ocudocket-with-one-command-and-read-its-status-call by=cr note=the clock test needs an independent clock; Story 1.12 clock scan must exempt OcuDocket.Test.Core.ClockTest

### DW-5: install.sh prints the .env account even after the volume was installed with another one
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Once saved/ exists the installer never runs again, so an OCUDOCKET_USER changed after install is printed but does not exist
- 2026-12-01T00:40:29Z status=wontfix-accepted owner=1-1-install-ocudocket-with-one-command-and-read-its-status-call by=cr note=reopen_if=a reader reports install.sh printing an account that cannot sign in after editing .env

### DW-6: ci-run marker names in docs/readme are not tied to the blocks the install tier runs
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: low | fix-risk: med | footprint: in-story
- evidence: install-tier.sh runs only install, reset and no-bash; a new marked block passes static-checks and is never run
- 2026-12-01T00:40:29Z status=wontfix-accepted owner=1-1-install-ocudocket-with-one-command-and-read-its-status-call by=cr note=reopen_if=a docs/readme block is marked ci-run with a name other than install, reset or no-bash

### DW-7: ci.yml has no concurrency group, so two pushes to main run two install jobs
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Each push to main starts a 25-minute install job; Actions minutes are an owner decision (U-2, DW-1)
- 2026-12-01T00:40:29Z status=wontfix-accepted owner=1-1-install-ocudocket-with-one-command-and-read-its-status-call by=cr note=reopen_if=two install jobs on main overlap and the owner asks to save Actions minutes

### DW-8: install.sh, reset.sh and install-tier.sh repeat the same helper functions
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: low | fix-risk: med | footprint: in-story
- evidence: secs_of, read_service, die, the cd to the script folder and port_taken are copied between the host scripts; the shell tests copy the fake docker
- 2026-12-01T00:40:29Z status=wontfix-accepted owner=1-1-install-ocudocket-with-one-command-and-read-its-status-call by=cr note=reopen_if=a third host script (ci/stack.sh, Story 1.3) copies them, or a fix lands in one copy only
- 2026-12-01T05:30:38Z occurrence=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap
- 2026-12-01T05:32:37Z occurrence=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=adjudication note=ci/stack.sh copies die/secs_of/read_service because install.sh and reset.sh must run standalone from the README; copy kept

### DW-9: Container hooks use OCUDOCKET_DURABLE and OCUDOCKET_SESSION_SCRIPT, which .env can reach
- source: spec-1-1-install-ocudocket-with-one-command-and-read-its-status-call.md | severity: low | fix-risk: low | footprint: in-story
- evidence: docker/*.sh read these test-only values; compose env_file passes .env into the container, outside the one Config reader
- 2026-12-01T00:40:29Z status=wontfix-accepted owner=1-1-install-ocudocket-with-one-command-and-read-its-status-call by=cr note=reopen_if=a convention scan for OCUDOCKET_ reads outside OcuDocket.Core.Config flags docker/*.sh

### DW-10: An internal (500) answer records its cause nowhere: the router and both ReportHttpStatusCode overrides drop the status or exception
- source: spec-1-2-plain-words-and-one-error-shape-the-text-catalogs-the-contra.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Router.OnPreDispatch maps an error status or exception to internal and Area/Router ReportHttpStatusCode ignore pSC; nothing calls Log()
- 2026-12-01T02:09:17Z status=wontfix-accepted owner=1-2-plain-words-and-one-error-shape-the-text-catalogs-the-contra by=cr note=reopen_if=a 500 internal answer in CI, smoke or on the demo whose cause the instance's logs cannot show
- 2026-12-01T22:54:04Z occurrence=1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst note=ScreenFiles OnPreDispatch Catch and ReportHttpStatusCode drop the cause too; a failure mid-stream keeps the 200 already sent
- 2026-12-13T15:50:11Z occurrence=33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=spec_gate note=reopen_if_met:_DW-503's_500_internal_in_CI_had_a_cause_the_instance's_logs_could_not_show_(Bridge.Invoke's_stale-package_refusal_is_not_logged);_the_runner_routes_the_reopen_question_to_the_burn-down_gate_(product_code:_Router.OnPreDispatch)
- 2026-12-15T21:29:56Z status=wontfix-accepted owner=burndown by=merge_gate note=reopen_condition_met_once(DW-503's_500_internal_2026-12-13);its_cause_was_found_and_fixed_by_33-7;no_500_internal_on_hosted_runs_2-4;stays_accepted,reopen_on_the_next_unexplained_500

### DW-11: Run the 36-hour saved-copy age check and the oldest-copy-before-release check (ci/saved-copy-age.sh)
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: the 36-hour run cannot finish inside a story; the release-time check can only run near December 20
- 2026-12-01T02:26:37Z status=decision-pending owner=burndown by=spec_gate note=human=read ci/saved-copy-age.sh status after 36 h (the lead starts the stack after the Story 1.3 commit) and run the oldest-copy check before release
- 2026-12-01T05:32:37Z note=the 36-hour stack is NOT started by the run (DW-12 ruling); run ci/saved-copy-age.sh start when no build lanes are running, read check after 36 h (TMPDIR is cleared after ~3 days; set OCD_STACK_ROOT), and run the oldest-copy check before release
- 2026-12-03T02:42:18Z status=dropped by=unattended note=action_item:epic-1-retro-item-2-a-2-run-the-36-hour-saved-copy-age-check

### DW-12: The stack cap of four is under pressure: the 36-hour age stack holds a place, and README install-tier stacks count but never wait
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: med | fix-risk: med | footprint: in-story
- evidence: ci/stack.sh counts every ocd-* project (OCD_STACK_CAP=4); the age stack lives 36 h or more; install.sh (AD-23 README exception) never waits; with four epics an up can wait 300 s and fail
- 2026-12-01T05:30:44Z status=decision-pending owner=burndown by=cr note=raise OCD_STACK_CAP if memory allows, leave the age stack out of the count, or start it while fewer lanes run
- 2026-12-01T05:32:37Z status=dropped by=spec_gate note=superseded: decided (unattended ruling) the lead does not start the 36-hour age stack while parallel lanes run; DW-11 (human) runs it when stack places are free, so the cap of four is not held by it

### DW-13: An install or reload failure's failed line carries the installer's %Status text (ERROR # text from IRIS)
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: low | fix-risk: med | footprint: in-story
- evidence: docker/after-start.sh refuse "OcuDocket could not be installed: <reason>"; the reason is built in after-start.cos from GetErrorText
- 2026-12-01T05:30:48Z status=by-design owner=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=cr note=Story 1.1's AC prints the installer's message; the 1.3 Code Map reuses after-start.cos unchanged
- 2026-12-02T22:34:01Z occurrence=1-14-the-install-compares-the-reference-figures-before-it-reports

### DW-14: The install tier writes the flag restore through a variable, which the static check for a second writer cannot see
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: low | fix-risk: low | footprint: in-story
- evidence: ci/install-tier.sh --stack dw2_case writes the flag text from a variable on its own throwaway stack; ci/static-checks.sh section 6 matches only a literal restore
- 2026-12-01T05:30:52Z status=by-design owner=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=cr note=a test makes the state reset.sh refuses to create; AD-12's single writer governs the product's restore path

### DW-15: ci/stack.sh up on an existing stack that is not healthy keeps its source, and a failed install there is retried on a new volume
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: low | fix-risk: med | footprint: in-story
- evidence: ci/stack.sh up: an existing listed project runs ./install.sh in its folder and ignores --from/--ref; on failure the retry runs down -v
- 2026-12-01T05:30:56Z status=by-design owner=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=cr note=AD-17: new code reaches a captured stack only through reload; the spec Install stops row replaces the volume

### DW-16: On the IPM path an installEnded record from an earlier run stays while Install() runs again or after it fails, so IsReady() answers 1
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Installer.Install() writes installEnded last and nothing clears it at the start of a later run
- 2026-12-01T05:31:00Z status=wontfix-accepted owner=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=cr note=reopen_if=IsReady() answers 1 during or after a repeat IPM Install() (Story 1.9 repeat install, read by 1.12)
- 2026-12-04T09:20:47Z occurrence=3-0-epic-2-deferred-cleanup

### DW-17: ci/saved-copy-age.sh's in-instance report runs in no test, and a failed task query reads as not found
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: low | fix-risk: low | footprint: in-story
- evidence: saved-copy-age.test.sh fakes the session; report() writes not found when %ExecDirect fails without reading %SQLCODE
- 2026-12-01T05:31:05Z status=wontfix-accepted owner=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=cr note=reopen_if=the 36-hour check prints not found for SC_MasterTask or SC_SCDailyTask, or misses a count line

### DW-18: install.sh reads any failed: on a re-run that recreates the container its first poll can print the previous run's line
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: install.sh reads /durable/ocudocket/failed with no freshness test (reset.sh has one); before-start removes it only once the new container starts
- 2026-12-01T05:31:08Z status=wontfix-accepted owner=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=cr note=reopen_if=install.sh prints a previous run's failed line after .env was fixed (the install tier's custom stack shows it)
- 2026-12-01T09:44:44Z occurrence=1-9-the-supplied-dataset-loads-with-checked-row-counts-and-the-i

### DW-19: ci/stack.sh down exits 0 and leaves the compose project when the stack folder is gone
- source: spec-1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap.md | severity: low | fix-risk: med | footprint: in-story
- evidence: remove_project returns 0 when the folder has no docker-compose.yml, so a TMPDIR clean-up leaves the containers and volume, still counted by the cap
- 2026-12-01T05:31:13Z status=wontfix-accepted owner=1-3-restores-and-stacks-that-are-safe-to-repeat-the-hardened-cap by=cr note=reopen_if=ci/stack.sh ls lists an ocd-* project whose folder under OCD_STACK_ROOT is gone

### DW-20: README IPM part: three wording gaps (exactly the dataset vs only what is missing; a failed check stops in the same way; no account named)
- source: spec-1-9-the-supplied-dataset-loads-with-checked-row-counts-and-the-i.md | severity: low | fix-risk: low | footprint: in-story
- evidence: docs/readme/40-ipm.md: 'already holds exactly the dataset, it loads only what is missing'; a failed check gives CheckFailedMessage, not the quoted text; the IPM part never names sam/ocudocket
- 2026-12-01T09:44:44Z status=decision-pending owner=burndown by=cr note=human=approve a public-text rewording of 40-ipm.md (pinned phrases kept); reviewer may not change approved public text unattended
- 2026-12-01T09:46:49Z status=routed owner=1-14-the-install-compares-the-reference-figures-before-it-reports by=adjudication note=decided (not owner-only: the README IPM part is veto-window text already decided under U-7); reword docs/readme/40-ipm.md so it claims only what the product does: the failed-check message is CheckFailedMessage, and name the shared account; Story 1.14 checks the README against the same answers
- 2026-12-01T19:33:17Z occurrence=1-11-the-product-adapter-one-service-account-the-data-api-client
- 2026-12-02T22:53:54Z status=resolved-by:1-14-the-install-compares-the-reference-figures-before-it-reports by=adjudication note=docs/readme/40-ipm.md reworded to claim only what the product does (no 'exactly'; the stop is described; sam/ocudocket named); static check fails on 'exactly' (lead mutation red)

### DW-21: install-tier.sh in_bare repeats ci/stack.sh's bare-stack compose addressing (compose_env)
- source: spec-1-9-the-supplied-dataset-loads-with-checked-row-counts-and-the-i.md | severity: low | fix-risk: med | footprint: in-story
- evidence: ci/install-tier.sh in_bare sets COMPOSE_FILE=ci/bare-compose.yml, COMPOSE_PROJECT_NAME and COMPOSE_ENV_FILES as compose_env in ci/stack.sh does; stack.sh has no shell exec verb
- 2026-12-01T09:44:44Z status=wontfix-accepted owner=1-9-the-supplied-dataset-loads-with-checked-row-counts-and-the-i by=cr note=reopen_if=ci/stack.sh changes how it addresses a bare stack and the --ipm loaded/other preconditions fail
- 2026-12-02T15:02:02Z occurrence=1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups

### DW-22: Bridge arguments parse JSON floats, so a fractional money argument would reach the rules as a float
- source: spec-1-10-the-python-packages-the-bridge-and-plug-ins-found-by-convent.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Bridge.Invoke json.loads the argument list; to_plain refuses floats only in results; no caller passes a fraction yet
- 2026-12-01T15:45:58Z status=wontfix-accepted owner=1-10-the-python-packages-the-bridge-and-plug-ins-found-by-convent by=harvest note=reopen_if=any bridge caller passes a fractional or money argument (first likely in Epic 2)

### DW-23: A bridge result larger than the ObjectScript string limit answers 'the Python side did not answer'
- source: spec-1-10-the-python-packages-the-bridge-and-plug-ins-found-by-convent.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Invoke returns the JSON as one string; no function returns more than a few kB today
- 2026-12-01T15:45:58Z status=wontfix-accepted owner=1-10-the-python-packages-the-bridge-and-plug-ins-found-by-convent by=harvest note=reopen_if=a bridge function or tool can return more than 1 MB (an all-rows answer)

### DW-24: The tables reader's default query has no executed value-type assertion (str or None values, column names)
- source: spec-1-10-the-python-packages-the-bridge-and-plug-ins-found-by-convent.md | severity: low | fix-risk: low | footprint: in-story
- evidence: tier 1 uses a fake query; --rules checks counts and structure only
- 2026-12-01T15:45:58Z status=wontfix-accepted owner=1-10-the-python-packages-the-bridge-and-plug-ins-found-by-convent by=harvest note=reopen_if=a story reads typed values through ocudocket_io.tables (first rules story in Epic 2)
- 2026-12-03T15:33:49Z status=resolved-by:2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=adjudication note=reopen_if met by Story 2.2: the tables reader now maps typed values to the CSV headers and ReadersTest compares every mapped cell and figure over both readers on a real instance

### DW-25: The three-callers license test has no positive control showing its sampler can see a license-unit rise
- source: spec-1-11-the-product-adapter-one-service-account-the-data-api-client.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: deferred by the 1.11 implement review; unverified
- 2026-12-01T18:45:20Z status=routed owner=1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost by=harvest note=Story 1.13 measures what a sign-in costs in license units; give the sampler a positive control there
- 2026-12-01T19:33:17Z occurrence=1-11-the-product-adapter-one-service-account-the-data-api-client
- 2026-12-01T22:05:03Z occurrence=1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst note=flake: the default install-tier run failed 2 of 10 runs on DataApiTest's three-callers license-unit test; failing assertion not captured
- 2026-12-01T22:54:04Z occurrence=1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst note=--screen license-unit sampler: a UseSession=1 ScreenFiles mutant also stayed at lu 1/1/1 (4 samples); no positive control
- 2026-12-02T04:11:57Z occurrence=1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta note=the 20-sign-in license row reads LUConsumed() after each sign-in; its only mutation lowers the bound
- 2026-12-02T20:00:11Z status=resolved-by:1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost by=adjudication note=every license-unit sampler starts with a positive control (a page session in the install tier, a held License.Login job in DataApiTest) that must read a rise
- 2026-12-03T08:05:43Z occurrence=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone note=flake? DataApiTest failed once in tier 2 (2.5 review, a mutated tree that changed only a later class); method not captured
- 2026-12-04T03:29:40Z occurrence=epic-2-final-head note=flake: DataApiTest failed in the tier2 job of hosted run 47256506112 on ci-check/epic2-run-4 (9117c61); one rerun of the failed job passed on the same head

### DW-26: %Ens_Portal:U on OcuDocket_User (and the shared demo account) may reach Interoperability portal pages beyond the five the adapter check refuses; the credentials page first
- source: spec-1-11-the-product-adapter-one-service-account-the-data-api-client.md | severity: high | fix-risk: low | footprint: in-story
- evidence: deferred unverified by the 1.11 implement review; could expose Ens credentials (the service account password) to the shared demo account
- 2026-12-01T18:45:20Z status=open owner=1-11-the-product-adapter-one-service-account-the-data-api-client by=harvest note=code review must probe it on a stack now
- 2026-12-01T19:35:47Z status=resolved-by:1-11-the-product-adapter-one-service-account-the-data-api-client by=adjudication note=CR probe on a stack as sam: credentials pages 403, no SQL route, password kept in SCSECONDARY which sam cannot open; --adapter now requires 403 on the credentials page (mutation %Ens_Credentials:R went red)

### DW-27: A first install refused after the declarations ran (a declaration failing after the custom objects, or a loader fault) can leave ocudocket_service, SC.Data.OcuSetting and its records
- source: spec-1-11-the-product-adapter-one-service-account-the-data-api-client.md | severity: med | fix-risk: high | footprint: in-story
- evidence: Installer.Install runs RunDeclarations before Dataset.Load; the product writes custom objects and records from its own process, outside IPM's rollback, and has no custom-object delete (E-103); U-10 named only the loader fault
- 2026-12-01T19:33:17Z status=escalated owner=burndown by=cr note=owner: accept the wider U-10 limit (E-107 and section 3 now say it) or change AD-12's order; spec Always unmet
- 2026-12-03T02:42:18Z status=decision-pending owner=burndown by=unattended note=inbox=U-34
- 2026-12-03T18:10:16Z status=routed owner=2-9-a-later-install-completes-partly-written-seed-records-and-a by=owner note=U-34_(a)_wider_U-10_limit_accepted;AD-12_order_stands;R-17_completion_AC
- 2026-12-03T22:58:31Z status=resolved-by:2-9-a-later-install-completes-partly-written-seed-records-and-a by=adjudication note=U-34 delivered: SeedDeclaration.Apply completes a partly written set when every held record is the file's with the file's values; any other state still stops; a first install refused after the declarations began names what may remain

### DW-28: The instance's 90-day inactivity limit may disable ocudocket_service (and the demo account) on a long-running demo restored from an older capture
- source: spec-1-11-the-product-adapter-one-service-account-the-data-api-client.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Security.System InactiveLimit=90 and AccountNeverExpires=0 for ocudocket_service and sam on a stack; whether a restore brings back an old last-login time is unmeasured (unverified)
- 2026-12-01T19:33:17Z status=routed owner=1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost by=cr note=measure on the demo setting; AccountNeverExpires on the service account is a privileges veto item
- 2026-12-02T20:00:11Z status=wontfix-accepted by=adjudication note=measured (E-12x): a restore brings back an older last-sign-in time and 91 inactive days disable an account at sign-in, but every installer run sets Enabled 1; reopen_if=the demo serves one capture for more than 90 days without an installer run

### DW-29: The demo account's portal resource opens portal pages beyond the dashboards; none shows or reads the service credential (probed)
- source: spec-1-11-the-product-adapter-one-service-account-the-data-api-client.md | severity: low | fix-risk: med | footprint: in-story
- evidence: a page sweep as sam through /csp/sc: the credentials and message-contents pages 403, no SQL privilege, the password unreadable by the role; other pages render
- 2026-12-01T19:33:17Z status=wontfix-accepted owner=1-11-the-product-adapter-one-service-account-the-data-api-client by=cr note=reopen_if=a page an OcuDocket_User account opens shows the credential, changes data or runs code

### DW-30: ci/stack.sh session pipes through tr -d '\r', which stops on invalid UTF-8 bytes in a UTF-8 locale on macOS and cuts the session output short
- source: spec-1-11-the-product-adapter-one-service-account-the-data-api-client.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: found by the 1.11 code review; worked around with LC_ALL=C
- 2026-12-01T19:35:47Z status=routed owner=1-12-one-command-at-a-time-the-context-the-clock-the-change-item by=adjudication note=two-way door: run that tr under LC_ALL=C; Story 1.12 drives instance sessions
- 2026-12-02T09:43:14Z status=resolved-by:1-12-one-command-at-a-time-the-context-the-clock-the-change-item by=adjudication note=ci/stack.sh runs both tr -d CR under LC_ALL=C; stack-sh.test.sh session case starts its own stack and sends byte 0377 (red on macOS without the fix)

### DW-31: Matrix rows OPTIONS->405 and dot-dot->index.html cannot hold at the instance (platform answers anonymous OPTIONS 401; web server answers 404 to dot-dot first)
- source: spec-1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst.md | severity: med | fix-risk: low | footprint: in-story
- evidence: class-level ScreenFilesTest pins 405 and the index answer; --screen accepts the platform answers and rejects any instance file
- 2026-12-01T22:05:03Z status=by-design owner=1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst by=harvest note=spec rows restated by the lead (Rule 5 tier 1): at the instance the platform's 401/404 stand; the class pins 405/index

### DW-32: flake: the screen's answers carry no Content-Security-Policy, frame-ancestors/X-Frame-Options or Referrer-Policy header
- source: spec-1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: ScreenFiles sends only Cache-Control and nosniff; Story 1.7 will hold a token in script memory
- 2026-12-01T22:05:03Z status=routed owner=1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta by=harvest note=add CSP, frame-ancestors (or X-Frame-Options DENY) and Referrer-Policy no-referrer to OcuDocket.Api.ScreenFiles answers, with a test
- 2026-12-01T22:05:10Z note=summary prefix 'flake:' is a filing typo; this is a missing-security-headers finding, not a flaky test
- 2026-12-02T04:27:10Z status=resolved-by:1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta by=adjudication note=ScreenFiles.SecurityHeaders on Serve and Answer (CSP script-src self, X-Frame-Options DENY, Referrer-Policy no-referrer); pinned by ScreenFilesTest and install-tier --screen (66 PASS); mutation SecurityHeaders not called from Answer -> ScreenFilesTest red

### DW-33: install.sh run from a source checkout without a built web/dist/ fails at the Dockerfile's COPY web/dist/ with Docker's own not-found message
- source: spec-1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst.md | severity: med | fix-risk: med | footprint: in-story
- evidence: only ci/release-tree.sh builds web/dist/; the README install runs from the release tree
- 2026-12-01T22:05:03Z status=open owner=1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst by=harvest note=code review decides: build the screen inside the image, or a plain message pointing at the release tree
- 2026-12-01T22:54:04Z status=resolved-by:1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst by=cr note=install.sh stops before any change when web/dist/index.html is missing and names ci/release-tree.sh; install-sh.test.sh pins it

### DW-34: The generated getStatus return type has data optional because contract/status.json does not mark the inline data property required
- source: spec-1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst.md | severity: low | fix-risk: low | footprint: in-story
- evidence: web/src/generated client from contract/status.json
- 2026-12-01T22:05:03Z status=open owner=1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst by=harvest note=two-way door: mark data required in contract/status.json
- 2026-12-01T22:54:04Z status=resolved-by:1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst by=cr note=contract/status.json 200 requires data: getStatus is Envelope & { data: StatusPayload }; contract-content and generators tests pin it

### DW-35: Committed names use the British spelling licence (web/licence-exceptions.json and its licence key, web/tools/licences.mjs, the npm script licences and its output prefix) against the owner-fixed US spelling
- source: spec-1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: the spec's Tasks and the U-6 wording name these files, so a rename is a spec and ruling text change; every prose line already says license
- 2026-12-01T22:54:19Z status=decision-pending owner=burndown by=cr note=owner decides: rename to license-exceptions.json, licenses.mjs and npm run licenses, or record the names as an exception
- 2026-12-03T02:42:18Z status=routed owner=2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=unattended note=rename_licence_names_to_license_owner_fixed_US_spelling_veto_U-36
- 2026-12-03T10:31:33Z owner=2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=lead note=split from Story 2.1 at its plan (decide, product default 4); decision unchanged (veto U-36)
- 2026-12-03T13:42:02Z status=resolved-by:2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=adjudication note=license-exceptions.json, licenses.mjs, npm script licenses, prefix licenses: and callers renamed; static check 9 fails on the British spelling outside _bmad-output, _bmad and .claude (owner-only residue DW-103)

### DW-36: No AD or story says how the release tree becomes the repository a juror clones: the build branch can never hold web/dist (static check 3) and its README.md is a title only
- source: spec-1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: FR-32 says from the repository with one command; AD-18 says the release tree carries the bundle and the build branch does not; the release procedure only says make the repository public
- 2026-12-01T22:54:19Z status=decision-pending owner=burndown by=cr note=architectural weight (AD-18): owner decides, e.g. the public default branch is the release tree that CI commits; lead mirrors into spine Deferred
- 2026-12-03T02:42:18Z status=decision-pending owner=burndown by=unattended note=inbox=U-35
- 2026-12-03T06:59:22Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=owner note=U-35_(a)_public_default_branch_is_the_release_tree_CI_assembles;nothing_lands_on_main_except_the_owner-approved_release_step;spine_Deferred_row
- 2026-12-17T08:31:33Z occurrence=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked
- 2026-12-17T09:04:16Z occurrence=Planner_ruling_2026-12-17:publish_contract/ocudocket-api.json_in_the_release_tree(Story_30.22_does_the_tree_and_check;30.5_the_rest)
- 2026-12-17T13:40:49Z occurrence=Story_30.22_did_the_tree_part(release-check_refuses_a_tree_without_a_valid_3.1_bundle;30-api.md_'in_this_repository');30.5_must:(a)publish_contract/ocudocket-api.json_on_main(git_add_-f_or_drop_.gitignore:43);(b)static-checks.sh:92(and_:95-96_for_web/dist)_fail_on_a_tracked_ignored_file,_and_static-checks.test.sh:121_case_depends_on_the_ignore_line;ci.yml_runs_static_checks_on_push_to_main;(c)confirm_the_main_link_resolves_once_public
- 2026-12-18T01:35:52Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=Part_A:ci/release-commit.sh_force-adds_contract/ocudocket-api.json_and_web/dist_into_main's_commit;release-check_refuses_a_tree_without_the_bundle;static-checks.sh:94_keeps_the_build_branch_clean;the_push_is_owner_step_7

### DW-37: ci/release-check.sh names the three build-only packages itself instead of reading web/licence-exceptions.json
- source: spec-1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst.md | severity: low | fix-risk: low | footprint: in-story
- evidence: the exception list is closed by owner ruling U-6 and pinned exact by checks.test.mjs; a new exception is an owner-only change whose story would edit both
- 2026-12-01T22:54:19Z status=wontfix-accepted owner=1-4-sam-s-screen-built-by-four-generators-and-served-by-the-inst by=cr note=reopen_if=web/licence-exceptions.json names a package that is not caniuse-lite, lightningcss* or lru-cache

### DW-38: The rendered sizes of ocu-icon's size classes are not pinned by any test
- source: spec-1-5-the-screen-s-look-tokens-light-and-dark-fonts-icons-and-the.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: ocu-icon has no consumer in Story 1.5; the production build drops lucide
- 2026-12-01T23:54:02Z status=routed owner=1-6-the-shared-components-the-shell-owns by=harvest note=Story 1.6 is the first real consumer of ocu-icon: pin the rendered sizes there
- 2026-12-01T23:54:07Z note=the implement stage graded this medium; filed low by the lead in error — treat as medium
- 2026-12-02T01:40:53Z status=resolved-by:1-6-the-shared-components-the-shell-owns by=adjudication note=gallery Chromium test pins ocu-icon at 18/20/24 px and twice that with a 32 px root

### DW-39: The tab title is a literal in web/src/index.html, not a Shell catalog entry (AD-15 reading)
- source: spec-1-5-the-screen-s-look-tokens-light-and-dark-fonts-icons-and-the.md | severity: low | fix-risk: med | footprint: in-story
- evidence: index.html holds <title>OcuDocket: Decision list for Supply Chain Orchestrator</title>; spec 1.5 Tasks and spec 1.4 fix the static title there; the strings generator writes only src/generated
- 2026-12-02T00:19:47Z status=by-design owner=1-5-the-screen-s-look-tokens-light-and-dark-fonts-icons-and-the by=cr note=static host page, not an Angular template; wording ruled at U-14; reopens only through a spec amendment

### DW-40: A notice, failure notice or progress line inserted with its text already in its role=status host may not be announced by a screen reader
- source: spec-1-6-the-shared-components-the-shell-owns.md | severity: med | fix-risk: med | footprint: in-story
- evidence: result-notice, failure-notice and progress-line hosts carry role=status and are inserted with their content; AC6 and EXPERIENCE need announcement; unverified on AT
- 2026-12-02T01:39:02Z status=decision-pending owner=burndown by=cr note=human=screen reader check that an inserted notice is announced; if not, a shell-owned live region or CDK LiveAnnouncer
- 2026-12-03T02:42:18Z status=dropped by=unattended note=action_item:epic-1-retro-item-15-check-with-a-screen-reader-that-a-notice
- 2026-12-13T10:53:40Z status=routed owner=34-2-list-the-notices-inserted-with-their-text-already-in-their-l by=owner note=Planner_audit_2026-12-13:reopened;list_every_such_notice,cheap_fixes_only,no_README_screen-reader_claim
- 2026-12-13T23:55:12Z status=resolved-by:34-2-list-the-notices-inserted-with-their-text-already-in-their-l by=adjudication note=the_list_(21_rows_plus_notes_A,B)_in_the_spec;rows_2,3_fixed_(acbdcfa8+review_patches);status-regions.spec.ts+browser/sign-in.spec.ts_DW-40+browser/decision-list.spec.ts_red_on_baseline;not-cheap_rows_listed_with_reasons;no_README_claim

### DW-41: After a sign-in, an address no route matches makes Router.initialNavigation() throw NG04002 (app.routes.ts has no wildcard): a console error and the hash reset to #/
- source: spec-1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: QA observed NG04002 and #/ after signing in on #/anything; root.component.ts starts the router at the first sign-in and withHome() has no ** route
- 2026-12-02T04:11:57Z status=routed owner=1-8-the-app-frame-a-header-with-the-as-of-date-the-banner-slot-v by=cr note=1.8's AC: an address that leads nowhere opens the home view with banner 3; add the wildcard and handle the error there
- 2026-12-02T04:22:04Z status=routed owner=1-8-the-app-frame-a-header-with-the-as-of-date-the-banner-slot-v by=cr note=Chromium: after it the hash is #/, ocu-home is absent (only the bar shows), one NG04002 console error
- 2026-12-02T07:11:57Z status=resolved-by:1-8-the-app-frame-a-header-with-the-as-of-date-the-banner-slot-v by=adjudication note=app.routes.ts last route ** redirects home with banner 3 (Frame.notAvailable); pinned by tier 1 frame.spec, the gallery harness and browser frame.spec not-found test (no NG04002); mutation wildcard removed -> frame.spec not-found red

### DW-42: Duplicate Tab copies sessionStorage, so two tabs hold one refresh token; the second refresh ends the sign-in in both (E-68)
- source: spec-1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta.md | severity: med | fix-risk: high | footprint: in-story
- evidence: session.ts keeps the pair in sessionStorage, which Chrome's Duplicate Tab copies; access tokens last 60 s (module.xml), so with 1.8's polling both tabs refresh within a minute
- 2026-12-02T04:11:57Z status=escalated owner=burndown by=cr note=fix-risk high: needs a way to tell a duplicated tab from a reload; credential handling is a veto-window category
- 2026-12-03T02:42:18Z status=wontfix-accepted by=unattended note=reopen_if=a_test_or_report_shows_a_sign-in_ended_by_a_duplicated_tab_veto_U-36

### DW-43: A refused logout (access token expired) is treated as done with no refresh, so the platform keeps that refresh token valid until its 900 s timeout
- source: spec-1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta.md | severity: low | fix-risk: med | footprint: in-story
- evidence: ShellApi.send returns on a 401 from /logout; AD-16 says the shell refreshes on a 401 from any call but the sign-in
- 2026-12-02T04:11:57Z status=by-design owner=1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta by=cr note=spec task: a 401 from /logout is done; the lead's Rule 20 session row should state it (security posture note)

### DW-44: No automated check that no OcuDocket class overrides the platform's login or token handling (AC 5, second clause)
- source: spec-1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: no check in ci/layers.py, ci/static-checks.sh or the tests; holds by inspection of the diff
- 2026-12-02T04:11:57Z status=wontfix-accepted owner=1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta by=cr note=reopen_if=a class under src/OcuDocket defines a login or token endpoint or overrides the platform's login on a %CSP.REST subclass

### DW-45: Story 19.4's criterion 'once OcuDocket answers, the tab is still signed in on the same view' after reset.sh on a local stack cannot hold: a restore ends the old tokens (addendum E-114); amend it to the demo/local split ruled for Story 1.8 (U-22)
- source: spec-1-8-the-app-frame-a-header-with-the-as-of-date-the-banner-slot-v.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: E-114: after a restore the old access and refresh tokens answer 401; Story 1.8 AC and UX-DR114 amended under U-22
- 2026-12-02T04:53:59Z status=routed owner=19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=lead note=orchestrator routes the AC bullet to Story 19.4 post-merge (Rule 17 1b)
- 2026-12-13T07:44:13Z status=resolved-by:19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=adjudication note=AC 1 amended to the demo/local split (U-22) and pinned by guide-route-reset.spec.ts (local sign-in sentence then same view and banner 2) and guide-route-demo.spec.ts (demo tab stays signed in)

### DW-46: The browser and harness spec files of Story 1.8 copy the style, box, px and front-matter helpers and watch/requireEnvironment instead of sharing one helper module
- source: spec-1-8-the-app-frame-a-header-with-the-as-of-date-the-banner-slot-v.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: web/browser/frame.spec.ts and web/components/frame.spec.ts repeat helpers of shared-components.spec.ts, look.spec.ts and sign-in.spec.ts; the spec's stated reason is that frame.spec.ts follows look.spec.ts
- 2026-12-02T07:10:23Z status=wontfix-accepted owner=1-8-the-app-frame-a-header-with-the-as-of-date-the-banner-slot-v by=cr note=reopen_if=a later story's spec file adds another copy of the style/box/px or watch helpers
- 2026-12-02T19:42:01Z occurrence=1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost
- 2026-12-02T19:42:01Z status=wontfix-accepted owner=1-8-the-app-frame-a-header-with-the-as-of-date-the-banner-slot-v by=cr note=reopen_if=a spec copies style/box/px/front-matter helpers again; the watch core is shared (browser/watch.ts)
- 2026-12-05T07:51:23Z occurrence=5-3-show-the-on-time-figures-on-a-fresh-install-rebuilt-by-every

### DW-47: flake: install tier's 20-token-sign-in license row read peak 2 (before 1) once, then peak 1 on an unchanged rerun; something else took a license unit during sampling (inference: a lingering session from the browser run's 2-s status polling)
- source: spec-1-8-the-app-frame-a-header-with-the-as-of-date-the-banner-slot-v.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: lead smoke 1.8: FAIL license units before 1 peak 2; rerun on the same tree 93 PASS peak 1
- 2026-12-02T07:19:19Z status=routed owner=1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost by=lead note=1.13 owns the license-unit tests (DW-25 positive control); make the row robust (settle before sampling, or attribute the extra unit)
- 2026-12-02T20:00:11Z status=resolved-by:1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost by=adjudication note=each license row settles (three equal readings) before sampling and attributes every unit by holder; a row fails only on a unit held by the account under test; tier-checks.test.sh pins settle and attribution

### DW-48: Test classes copy the save-and-restore hook of ^OcuDocket.State and ^OcuDocket.Clock instead of sharing one
- source: spec-1-12-one-command-at-a-time-the-context-the-clock-the-change-item.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: Identical OnBeforeOneTest/OnAfterOneTest Merge-Kill blocks: ^OcuDocket.State in StatusTest, StateVersionTest, StateTest; ^OcuDocket.Clock in ClockTest, ContextTest; 6 older classes do the same for ^OcuDocket.Config
- 2026-12-02T09:40:58Z status=wontfix-accepted owner=1-12-one-command-at-a-time-the-context-the-clock-the-change-item by=cr note=reopen_if=a test class leaves ^OcuDocket.State, Clock or Config changed after it runs (a copy of the hook drifted)
- 2026-12-05T02:15:11Z occurrence=3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=cr note=WithdrawTest and FailTest copy ReconcileTest's fixture hooks (Load, Reset, Guard); no shared TestCase base
- 2026-12-05T11:33:56Z occurrence=9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and by=cr note=CandidateDeclarationsTest copies the setting and config save-and-restore hooks of StepOneDeclarationsTest

### DW-49: The Docker path's RESULT FAILED line for a failing step after the install (docker/after-start.cos) has no test
- source: spec-1-17-one-command-at-a-time-the-change-item-the-command-base-press.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: default run and --changes check only success lines; a failed-candidate run needs a second stack (reload restores the saved copy first)
- 2026-12-02T12:09:07Z status=routed owner=1-14-the-install-compares-the-reference-figures-before-it-reports by=harvest note=1.14 adds the reference-figure check to the same after-install report; pin the RESULT FAILED path there
- 2026-12-02T22:53:54Z status=resolved-by:1-14-the-install-compares-the-reference-figures-before-it-reports by=adjudication note=--stops run 2 uses a failing install-time command and pins the RESULT FAILED line, the failed marker and the missing capture; passes in both orders

### DW-50: ci/install-tier.sh --changes copies the per-block session helper (changes_lines, a third copy of rules_lines and adapter_lines) and the job-count snippet appears three times in the tier
- source: spec-1-17-one-command-at-a-time-the-change-item-the-command-base-press.md | severity: low | fix-risk: low | footprint: in-story
- evidence: changes_lines equals rules_lines and adapter_lines byte for byte; the EnumerateJobStatus count is in jobs_count, remains and the --ipm clean case; one top-level helper would rename 25 call sites across three tiers
- 2026-12-02T12:49:48Z status=wontfix-accepted owner=1-17-one-command-at-a-time-the-change-item-the-command-base-press by=cr note=reopen_if=a fourth install-tier block defines its own copy of the session helper or of the job-count snippet
- 2026-12-02T19:42:01Z occurrence=1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost
- 2026-12-02T19:42:01Z status=wontfix-accepted owner=1-17-one-command-at-a-time-the-change-item-the-command-base-press by=cr note=reopen_if=a fourth copy of the job-count snippet; the session helper is shared (session_lines)

### DW-51: The spine's Datasets, Bare stacks and Declarations rows and its ocudocket_io lines still describe the committed CSV copy and a read-only dataset gate
- source: spec-1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: ARCHITECTURE-SPINE.md l.550 'holding its files unchanged', l.551 four --ipm cases, l.555 'read-only gates ... writes nothing', l.42/675; 1.16 fetches into ocudocket/fetched/
- 2026-12-02T15:02:02Z status=routed owner=burndown by=cr note=Rule 20: the lead amends these with the spec's Dataset files row in its bookkeeping commit
- 2026-12-02T15:16:45Z status=resolved-by:1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups by=adjudication note=lead rewrote the spine rows at commit time: Python I/O, the source tree line, Datasets, Bare stacks (six --ipm cases), Declarations (fetch gate), plus a new Dataset files row; lint ok

### DW-52: The CI step 'The IPM install, its four cases' runs six --ipm cases since Story 1.16
- source: spec-1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: .github/workflows/ci.yml:136 runs install-tier --ipm with no case names; the default list is clean hash unreachable manifest loaded other
- 2026-12-02T15:02:02Z status=wontfix-accepted owner=1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups by=cr note=reopen_if=the next edit of .github/workflows/ci.yml keeps the step name 'its four cases'
- 2026-12-02T19:42:01Z status=resolved-by:1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost owner=1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost by=cr note=ci.yml names the step 'its six cases'

### DW-53: An unsafe manifest's refusal text reads 'The dataset manifest cannot be fetched from: ...' and lacks the 'OcuDocket was not installed:' start
- source: spec-1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups.md | severity: low | fix-risk: low | footprint: in-story
- evidence: dataset_fetch._refuse raises ManifestError; Bridge.Call and Dataset.Fetch pass it through; only a manifest that fails ci/dataset.py check reaches it
- 2026-12-02T15:02:02Z status=wontfix-accepted owner=1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups by=cr note=reopen_if=an install shows 'The dataset manifest cannot be fetched from:' to a user, or the owner words that text

### DW-54: The host-cache path rule is copied in ci/dataset.py:cache_folder and python/tests/dataset_cache.py:cache_folder
- source: spec-1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups.md | severity: low | fix-risk: low | footprint: in-story
- evidence: both read OCD_DATASET_CACHE, else XDG_CACHE_HOME or ~/.cache, then ocudocket/dataset/<commit>; stated reason: a drift fails loudly
- 2026-12-02T15:02:02Z status=wontfix-accepted owner=1-16-the-install-fetches-the-supplied-dataset-from-its-pinned-ups by=cr note=reopen_if=the cache path rule changes in one of the two cache_folder functions and not the other

### DW-55: A page session's license unit is taken away by a token or Basic call for the same account from the same address; whether a dashboard's page session keeps working after that is untested (E-122)
- source: spec-1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: E-122: page session of sam (units 2) then one Bearer status call as sam read 1
- 2026-12-02T18:54:33Z status=routed owner=burndown by=harvest note=meets Epic 4/8 dashboards: a screen's token calls and a dashboard's page session sharing an account and address
- 2026-12-03T02:08:06Z status=routed owner=8-3-open-iris-bi-dashboards-whose-figures-agree-with-the-tiles by=burndown note=overflow: the dashboards story is where a screen's token calls and a dashboard's page session first share an account and address; test the page session after a token call (E-122)
- 2026-12-03T10:51:30Z occurrence=18-4-run-the-host-check-restore-when-due-start-when-stopped
- 2026-12-05T14:14:45Z status=resolved-by:8-3-open-iris-bi-dashboards-whose-figures-agree-with-the-tiles by=adjudication note=E-133_measured_the_direct-address_case(dashboards.spec.ts_DW-55_sequence,fresh_and_after_reset);the_held-unit_case_(a_session_that_holds_a_unit)_continues_as_DW-251_routed_to_18-8

### DW-56: A page session's unit sometimes stays 300 s as type Grace after sign-out, sometimes goes within 2 s; cause not found
- source: spec-1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost.md | severity: low | fix-risk: low | footprint: in-story
- evidence: lu_control_held_seconds 2 in some runs, -1 (Grace) in others, same tree and host; the control has its own account
- 2026-12-02T18:54:33Z status=wontfix-accepted owner=1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost by=harvest note=reopen_if=a license row's verdict ever depends on the control account's unit, or a demo capacity test counts Grace units

### DW-57: No run fails a first demo install after the shared account exists, so the cleanup on that path (Installer.Install error path with no earlier install, DemoSetting.Remove) is checked only by a source-text test
- source: spec-1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: the tier's failure row is a repeat run where Remove is not called; deleting the Remove call turns no row red
- 2026-12-02T18:54:33Z status=routed owner=1-15-the-status-call-is-complete-every-test-tier-runs-and-the-sig by=harvest note=needs a second throwaway stack that fails a first install after EnsureShared
- 2026-12-02T19:42:01Z occurrence=1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost
- 2026-12-02T19:42:01Z status=routed owner=1-15-the-status-call-is-complete-every-test-tier-runs-and-the-sig by=cr note=the same path now also clears the password rule (veto 8); pin both on the second stack
- 2026-12-03T01:48:59Z status=resolved-by:1-15-the-status-call-is-complete-every-test-tier-runs-and-the-sig by=adjudication note=--demo part 2 fails a first install after the shared account exists on a second throwaway stack; red when DemoSetting.Remove, LiftRule or ServiceAccount.Remove is deleted; requires the probe's own error text

### DW-58: Older planning text and the handoff still say why the demo's two security settings exist or call the shipped accounts blocked (AC 9 'any file of the repository')
- source: spec-1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: addendum E-64, E-65 and the section 5 row give the reason; the spine's AD-16 Prevents line; reconcile-prd.md:225, review-update-second-pass.md:143, upstream-changes.md:73, reconcile-handoff.md:160 and docs/handoff line 135 say blocked; AR-106 cites E-64/E-65
- 2026-12-02T19:41:50Z status=decision-pending owner=burndown by=cr note=owner: reword those records, or confirm AR-106's no-detail level is enough for planning records
- 2026-12-03T02:42:18Z status=routed owner=2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=unattended note=reword_planning_records_and_handoff_to_AR-106_level_AD-16_line_left_to_owner_veto_U-36
- 2026-12-03T05:12:32Z occurrence=18-1-put-the-proxy-in-front-with-its-allow-list-and-the-password note=spec-18-1 Review_Triage_Log and Review_Findings discuss the proxy's limits; reword to AR-106 level with the rest before the repository goes public
- 2026-12-03T23:15:03Z occurrence=18-6-tell-the-owner-from-outside-when-the-demo-is-down note=spec-18-6 Review Triage Log names the proxy container's user and blind spots of the weather and signal checks; reword with the rest before the repository goes public
- 2026-12-03T10:31:33Z owner=2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=lead note=split from Story 2.1 at its plan (decide, product default 4); decision unchanged (veto U-36)
- 2026-12-03T13:42:02Z status=resolved-by:2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=adjudication note=seven planning records and the handoff L135 reworded to AR-106's level; tier-checks.test.sh scans them for the reason pattern; AD-16 Prevents line untouched

### DW-59: Under the demo setting Secure and Listed still leave out the local account's name, so OCUDOCKET_USER naming a shipped account, or a sam left by a local install, keeps a known password off the rule
- source: spec-1-13-the-demo-setting-inside-the-instance-and-what-a-sign-in-cost.md | severity: med | fix-risk: low | footprint: in-story
- evidence: DemoSetting.Secure and Listed pass Config.UserName() to Covered although no local account is made under the demo setting (EnsureUser is skipped, veto 3)
- 2026-12-02T19:41:50Z status=decision-pending owner=burndown by=cr note=security posture (veto window): recommend passing an empty local name under the demo setting
- 2026-12-03T02:42:18Z status=routed owner=2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=unattended note=pass_empty_local_name_under_demo_setting_veto_U-36
- 2026-12-03T10:31:33Z owner=2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=lead note=split from Story 2.1 at its plan (decide, product default 4); decision unchanged (veto U-36)
- 2026-12-03T13:42:02Z status=resolved-by:2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=adjudication note=DemoSetting.Secure and Listed pass an empty local name; DemoSettingTest method and --demo local-account step (51 PASS)

### DW-60: The IPM README part's bill-of-materials-only example and 'each figure that the files under expected/ give' hold only once expected files ship for loaded plug-ins
- source: spec-1-14-the-install-compares-the-reference-figures-before-it-reports.md | severity: med | fix-risk: med | footprint: in-story
- evidence: docs/readme/40-ipm.md:24-36; the shipped expected/ holds only .gitkeep, so a held instance stops at CheckFigures (--ipm unchecked), and only loaded plug-ins' files are read
- 2026-12-02T22:33:54Z status=by-design owner=1-14-the-install-compares-the-reference-figures-before-it-reports by=cr note=spec DW-20 text ruled under U-32; next paragraph states the stop; true once Epic 2 ships expected/supplied files (AD-21)

### DW-61: A repeat IPM install after a settings command stops on the figure comparison: CompareFigures works figures from the current settings, expected/ holds the default-settings answers
- source: spec-1-14-the-install-compares-the-reference-figures-before-it-reports.md | severity: med | fix-risk: high | footprint: in-story
- evidence: Installer.CompareFigures loads Context (settings from SC_Data.OcuSetting); the spec row 'Reload or repeat run' compares again; a setting-dependent figure then differs; Docker reload restores first
- 2026-12-02T22:33:59Z status=decision-pending owner=burndown by=cr note=product call: compare with the declared defaults, skip the comparison on a repeat run, or accept the stop
- 2026-12-03T02:42:18Z status=routed owner=2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=unattended note=repeat_install_compares_against_declared_defaults_veto_U-36
- 2026-12-03T11:44:20Z status=resolved-by:2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=adjudication note=Figures.CompareFigures works figures with SettingDeclaration.Defaults(); --ipm loaded runs a repeat install after minimum-days 14 and passes (8087cb1)

### DW-62: 16 of the 31 pinned seams have no per-seam mutant in ci/tests/signature.test.sh
- source: spec-1-15-the-status-call-is-complete-every-test-tier-runs-and-the-sig.md | severity: low | fix-risk: low | footprint: in-story
- evidence: implement review: signature.test.sh breaks one seam per group, not per seam
- 2026-12-03T01:08:59Z status=open owner=1-15-the-status-call-is-complete-every-test-tier-runs-and-the-sig by=harvest note=close at adjudication if code review adds them; else wontfix-accepted with a probe
- 2026-12-03T01:48:59Z status=resolved-by:1-15-the-status-call-is-complete-every-test-tier-runs-and-the-sig by=adjudication note=QA added one mutant per seam for the 16 missing (signature.test.sh 43 PASS); lead Clock.Now rename mutation red

### DW-63: AD-26 spine hygiene: the Conventions rows Epic 1 added (Commands and presses, Clock and context, Datasets/Dataset files, Expected answers, Declarations, Screen build and serving, Screen security headers, Sign-in and session, Demo setting, App frame) carry as-built detail that belongs in the addendum; and the Confirm table still holds rows that now have results in addendum section 6
- source: spec-1-15-the-status-call-is-complete-every-test-tier-runs-and-the-sig.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: 1.15 spec, Spine audit for the lead items 3 and 5 (each row's proposed addendum home listed there)
- 2026-12-03T01:48:58Z status=routed owner=2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=lead note=overflow from the Epic 1 burn-down: move the as-built detail to the named E-rows, keep each row's rule in one or two sentences; move settled Confirm rows out
- 2026-12-13T10:52:16Z status=resolved-by:2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=owner note=Planner_audit_2026-12-13he_resolved-by_line_of_2026-12-03T11:44:20Z_was_filed_under_DW-143;it_is_DW-63's(eleven_Conventions_rows_trimmed,detail_moved_to_named_E-rows)

### DW-74: Probe whether the dashboard viewer's broker path accepts a free MDX query from the shared demo account (inference from reading the viewer); the proxy cannot see a query inside a passed broker POST
- source: spec-18-1-put-the-proxy-in-front-with-its-allow-list-and-the-password.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: plan stage 18.1 irislib reading: the viewer pivot takes an MDX string set from the browser; not probed
- 2026-12-03T03:10:49Z status=routed owner=18-7-prove-from-outside-that-no-account-the-image-ships-can-get-i by=spec_gate note=probe from outside as the shared account; if a free query runs, escalate (AC 2 of Story 18.1 lists a free query among refused things)
- 2026-12-04T07:14:37Z status=escalated owner=burndown by=cr note=no-route is inconclusive: step 2 could not build its table; a working probe must stay out of the public tree
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):stay_as_routed_with_the_recorded_recommendation;plan_addresses_or_declines;owner-only_parts_stay_with_the_owner
- 2026-12-10T00:14:11Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:45Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=broker_allow-list_over_19_recorded_request_states(demo/broker-states.json,caddy/broker-states.caddy);re-review_2_found_no_query-shaping_path;demo-broker-query_141_PASS,proxy.test.sh_all_740,E-261

### DW-77: Whether outside names resolve from the instance's internal network depends on the demo host's Docker Engine version, which is not yet known
- source: spec-18-1-put-the-proxy-in-front-with-its-allow-list-and-the-password.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: The tests check addresses only. Docker Engine 26.0 and later do not forward outside names from an internal network; the build Mac runs 29.9.3. The host's engine is known only at Story 18.2.
- 2026-12-03T05:07:27Z status=routed owner=18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th by=cr note=unverified (maybe-false): record the host's Docker Engine version at deploy; add a name-lookup row if it is older than 26.0
- 2026-12-03T20:08:52Z status=resolved-by:18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th by=adjudication note=the host's Docker Engine is 29.10.1 (not below 26.0), recorded in E-150/E-151; the deploy refuses an Engine below 26.0

### DW-80: A daily-install marker left behind by a daily install that died keeps every page under /ocudocket/ on the long form, with no expiry
- source: spec-18-3-serve-the-starting-fresh-pages-and-the-dashboards-busy-page.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: demo/caddy/Caddyfile tests demo/state/daily-install on every request and the marker wins; nothing in demo/ clears or ages it
- 2026-12-03T06:56:25Z status=routed owner=18-5-install-the-demo-again-once-a-day-on-a-new-volume by=harvest note=Story 18.5's host check removes the marker on every exit path (success, failure, timeout, roll-back), with a test for each
- 2026-12-03T16:49:54Z status=resolved-by:18-5-install-the-demo-again-once-a-day-on-a-new-volume by=adjudication note=closed by delivered code in demo/host-check.sh with tier-1 cases in ci/tests/demo-host-check.test.sh (18.5 code review verified each)

### DW-81: For about 0.6 s of each restart a page under /ocudocket/ gets the instance's own 500 (E-136), not the short starting-fresh page
- source: spec-18-3-serve-the-starting-fresh-pages-and-the-dashboards-busy-page.md | severity: med | fix-risk: low | footprint: in-story
- evidence: E-136 and the code-review run saw the screen answer 500 from 1.5 to 2.1 s of ./reset.sh. The page route matches 502, 503 and 504 only, and the spec's I/O matrix passes a 500 unchanged, while AD-24 serves the page while the instance restarts.
- 2026-12-03T07:37:04Z status=decision-pending owner=burndown by=cr note=decide: count an upstream 500 on a page path as restarting (an API path keeps it), or keep; recommend count
- 2026-12-03T20:08:52Z occurrence=18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th note=live server: the page answered the instance's 500 for about 1 s during a restore (E-151)
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):stay_as_routed_with_the_recorded_recommendation;plan_addresses_or_declines;owner-only_parts_stay_with_the_owner
- 2026-12-10T00:14:11Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:45Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=@down_500_on_the_page_route_only;demo-burndown-files_30_PASS,proxy.test.sh_DW-81_rows

### DW-82: The demo's Docker tests (demo/tests/proxy.test.sh with pages.spec.mjs, demo/tests/stack.test.sh with fresh.spec.mjs) run in no CI workflow
- source: spec-18-3-serve-the-starting-fresh-pages-and-the-dashboards-busy-page.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: .github/workflows/ci.yml runs ci/tests/*.test.sh, the tiers and the installs only. proxy.test.sh needs Docker and caddy:2.11.9 and no IRIS (611 cases in 108 s); Story 18.1 ruled that the lead runs it by hand.
- 2026-12-03T07:37:04Z status=escalated owner=burndown by=cr note=decision sheet: a CI job for proxy.test.sh once merged, or the lead's local runs as Story 18.1 ruled
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):stay_as_routed_with_the_recorded_recommendation;plan_addresses_or_declines;owner-only_parts_stay_with_the_owner
- 2026-12-10T00:14:11Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T06:02:25Z occurrence=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures
- 2026-12-10T07:05:45Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=demo/tests/all.sh_part_by_part_with_expected-totals.txt;recorded_local_run_in_the_addendum;demo-burndown-files_pins_the_parts

### DW-83: A GET or HEAD under /ocudocket/ whose api segment differs in letter case takes the page route, and the instance matches web application paths in any letter case
- source: spec-18-3-serve-the-starting-fresh-pages-and-the-dashboards-busy-page.md | severity: low | fix-risk: med | footprint: in-story
- evidence: On slot B, /API/atelier/ and /api/ATELIER/ answered 401 as /api/atelier/ did. The proxy's API exclusions and its API route match the lowercase prefix only, as in Story 18.1.
- 2026-12-03T07:37:04Z status=wontfix-theoretical owner=18-3-serve-the-starting-fresh-pages-and-the-dashboards-busy-page by=cr note=real if an API client uses another letter case; the contract, the screen and the outside checks use /ocudocket/api

### DW-88: Host-side alerts of the demo's host check (free space, suspended task, timers, heartbeat, a missing container) land only in the host file demo/log/alerts.log; nothing yet carries them to the owner
- source: spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: 18.4 spec gate ruling (U-42): alerts.log is the one host-side means; the owner's channel is Story 18.6's choice
- 2026-12-03T07:58:28Z status=routed owner=18-6-tell-the-owner-from-outside-when-the-demo-is-down by=spec_gate note=18.6 picks the owner's alert channel and makes host alerts reach it too (for example the host check sends through the same channel, or the outside job reads a non-secret alert flag)
- 2026-12-04T01:17:29Z status=resolved-by:18-6-tell-the-owner-from-outside-when-the-demo-is-down by=adjudication note=host alerts reach the scheduled outside job through the cookie-only /_demo/outside.json as ALERT host-alerts <n> active; the failed workflow run is the owner's channel (confirmed at the owner's first run, DW-120)

### DW-90: A host-check run that hangs on a docker call keeps the lock; later runs only log skip, with no alert
- source: spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: demo/host-check.sh take_lock returns skip while the holder lives; no docker call has a timeout
- 2026-12-03T09:59:08Z status=routed owner=18-5-install-the-demo-again-once-a-day-on-a-new-volume by=harvest note=give docker calls a timeout or alert on a lock held past a limit; 18.5 extends this script
- 2026-12-03T10:51:30Z occurrence=18-4-run-the-host-check-restore-when-due-start-when-stopped
- 2026-12-03T10:51:30Z status=routed owner=18-5-install-the-demo-again-once-a-day-on-a-new-volume by=cr note=also a stale lock whose PID a live deploy-user process takes after a reboot or a SIGKILL mid-run
- 2026-12-03T16:49:54Z status=resolved-by:18-5-install-the-demo-again-once-a-day-on-a-new-volume by=adjudication note=closed by delivered code in demo/host-check.sh with tier-1 cases in ci/tests/demo-host-check.test.sh (18.5 code review verified each)

### DW-91: A restore that keeps failing runs reset.sh, and so restarts the instance, every minute
- source: spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: demo/host-check.sh main runs restore_instance on every run while due; the restore alert is raised once, restarts are not limited
- 2026-12-03T09:59:08Z status=routed owner=18-5-install-the-demo-again-once-a-day-on-a-new-volume by=harvest note=add a back-off after a failed restore (a retry interval is an implementation detail: decide); 18.5 extends this script
- 2026-12-03T16:49:54Z status=resolved-by:18-5-install-the-demo-again-once-a-day-on-a-new-volume by=adjudication note=closed by delivered code in demo/host-check.sh with tier-1 cases in ci/tests/demo-host-check.test.sh (18.5 code review verified each)

### DW-92: When the status call does not answer within 60 s after a start, the post-check of that start never runs
- source: spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: main runs the post-check only in the run that started or restored; a marker in demo/state is needed to run it on a later run
- 2026-12-03T09:59:08Z status=routed owner=18-5-install-the-demo-again-once-a-day-on-a-new-volume by=harvest note=persist a pending post-check marker and run it on the next run; 18.5 extends this script
- 2026-12-03T10:51:30Z occurrence=18-4-run-the-host-check-restore-when-due-start-when-stopped
- 2026-12-03T10:51:30Z status=routed owner=18-5-install-the-demo-again-once-a-day-on-a-new-volume by=cr note=also a start whose restore failed in that run, and a restore whose answer was unconfirmed (none, or no new number)
- 2026-12-03T16:49:54Z status=resolved-by:18-5-install-the-demo-again-once-a-day-on-a-new-volume by=adjudication note=closed by delivered code in demo/host-check.sh with tier-1 cases in ci/tests/demo-host-check.test.sh (18.5 code review verified each)

### DW-95: The host check's Bearer token is the Authorization header argument of wget inside the proxy container for the length of one local call (AC 7; Always: secrets reach wget on stdin)
- source: spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md | severity: med | fix-risk: high | footprint: in-story
- evidence: The busybox 1.37.0 wget of caddy:2.11.9 takes a header only as an argument. The sign-in body now goes by --post-file /dev/stdin; the token cannot. The token is the shared account's, which sign-in.json publishes, and it is signed out in the same run.
- 2026-12-03T10:48:06Z status=escalated owner=burndown by=cr note=keeping it off every command line needs a raw HTTP client in the proxy container; else scope AC 7 to the docker command
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):stay_as_routed_with_the_recorded_recommendation;plan_addresses_or_declines;owner-only_parts_stay_with_the_owner
- 2026-12-10T00:14:11Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:45Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=host-check_status_and_logout_over_nc_with_the_request_on_stdin;demo-host-check_test_logs_no_argv_holding_the_token

### DW-96: A container that stays running and unhealthy, restarting or paused raises no host alert; each run logs starting
- source: spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md | severity: med | fix-risk: low | footprint: in-story
- evidence: The matrix row Starting (running and not healthy, or restarting) gives starting and nothing else. Since code review the free space is still read while the container runs.
- 2026-12-03T10:48:13Z status=by-design owner=18-4-run-the-host-check-restore-when-due-start-when-stopped by=cr note=spec-bound (matrix row Starting); Story 18.6's outside check alerts when the demo does not answer

### DW-97: The host check's post-check sessions (iris session, up to about 30 in the heartbeat wait) and its per-minute Bearer call from the proxy's address are not in the license-unit measurement
- source: spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: E-105: a terminal session held one unit. E-122: a token call of an account from an address takes that account's page unit there; visitors' dashboards reach the instance from the proxy's address as the shared account.
- 2026-12-03T10:48:13Z status=routed owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=cr note=measure with the host check running: units during a post-check, and its alerts when all 8 units are held
- 2026-12-03T22:33:55Z occurrence=18-6-tell-the-owner-from-outside-when-the-demo-is-down note=the scheduled outside job also signs in as the shared account through the proxy every 15 minutes; count its token call too
- 2026-12-04T07:14:37Z occurrence=18-7-prove-from-outside-that-no-account-the-image-ships-can-get-i
- 2026-12-06T07:57:31Z status=resolved-by:18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=adjudication note=capacity.test.sh_hostcheck_part_counts_the_host_check_post-check_and_Bearer_call_and_the_outside_job_sign-in(E-238_local);live_figures_at_the_lead_smoke

### DW-98: Two spec-forced copies of Epic 1 code: secs_of, read_service and the script-folder logic of reset.sh in demo/host-check.sh, and the press probes of ci/install-tier.sh in demo/tests/host-check.test.sh
- source: spec-18-4-run-the-host-check-restore-when-due-start-when-stopped.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: reset.sh and ci/install-tier.sh are Epic 1's and read-only to Epic 18; the spec's Code Map and Design Notes record both copies and why.
- 2026-12-03T10:48:13Z status=wontfix-accepted owner=18-4-run-the-host-check-restore-when-due-start-when-stopped by=cr note=reopen_if=git log -L shows secs_of or read_service of reset.sh changed while demo/host-check.sh keeps the old copy

### DW-100: Live re-checks that wait for the first deploy: time the daily install on the demo server and set DEMO_INSTALL_MINUTES ({n}) from it (Story 18.5's AC, moved by U-44); re-check the restart seconds on the live demo (18.3, E-136); install the host check's cron line and record the server's free space, cron and docker group (18.4, E-138..E-142)
- source: spec-18-5-install-the-demo-again-once-a-day-on-a-new-volume.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: 18.5 spec gate ruling U-44 (veto); stories 18.3-18.5 measured on local stacks only
- 2026-12-03T11:23:01Z status=routed owner=18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th by=spec_gate note=Story 18.2's deploy runs each live re-check and records it in the addendum; moved AC of 18.5: the measured time sets {n} and is recorded with the story
- 2026-12-03T20:08:52Z status=resolved-by:18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th by=adjudication note=lead's live smoke E-151: daily install 141 s sets DEMO_INSTALL_MINUTES=3; restart and crash re-checks; cron installed; free space, docker group and Compose interpolation recorded

### DW-112: The daily install clears the alert install once its step-1 checks pass, so a failing install logs CLEARED then ALERT install each day, and an earlier-volume-left alert is cleared while the volume stays
- source: spec-18-5-install-the-demo-again-once-a-day-on-a-new-volume.md | severity: low | fix-risk: low | footprint: in-story
- evidence: demo/host-check.sh daily_install calls pass install after the host-copy and space checks, before the stop; stack fallback (b) pins ALERT, CLEARED, ALERT; one key re-alerts a new day's reason only by clearing first
- 2026-12-03T16:27:09Z status=wontfix-accepted owner=18-5-install-the-demo-again-once-a-day-on-a-new-volume by=cr note=reopen_if=Story 18.6 sends a CLEARED install and an ALERT install from one host-check run

### DW-113: root_env in demo/host-check.sh is a line-for-line copy of install.sh's env_value (Rule 2), forced: install.sh is outside Epic 18's footprint and cannot be sourced
- source: spec-18-5-install-the-demo-again-once-a-day-on-a-new-volume.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: demo/host-check.sh root_env (13 lines) matches install.sh:65-79 env_value; the spec's Code Map names env_value as the reading rule; tier-1 daily-dataset-name pins the check's reading
- 2026-12-03T16:27:09Z status=wontfix-accepted owner=18-5-install-the-demo-again-once-a-day-on-a-new-volume by=cr note=reopen_if=git log -p install.sh shows a change inside env_value()

### DW-114: A code update onto the running demo needs a new volume: the 18.2 deploy refuses different code on a running demo and changes nothing
- source: spec-18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: 18.2 plan: deploy.sh refuses when the deployed code differs; only demo/ files re-sync
- 2026-12-03T17:11:51Z status=routed owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=spec_gate note=Story 18.8 (the first story that deploys Epic 8's dashboards) adds the update path, for example the daily install's new-volume switch run on demand
- 2026-12-06T07:57:31Z status=resolved-by:18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=adjudication note=deploy.sh_update+deploy-host.sh+host-check.sh_--install-now_put_new_code_on_a_new_volume_with_fall-back;deploy.test.sh_update_and_update-fallback_on_real_Compose

### DW-118: A first deploy with no old project (DEMO_DEPLOY_OLD empty) is not exercised by any test
- source: spec-18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th.md | severity: low | fix-risk: low | footprint: in-story
- evidence: every tier-1 case and the stack test set DEMO_DEPLOY_OLD; the skip branches (home, certificate copy, old stop) never run
- 2026-12-03T19:03:39Z status=open owner=18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th by=harvest note=QA adds a tier-1 case with DEMO_DEPLOY_OLD empty
- 2026-12-03T19:53:50Z status=resolved-by:18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th by=adjudication note=QA's eight first-deploy cases in ci/tests/demo-deploy.test.sh pass; the home-guard mutation turns them red (18.2 code review)

### DW-119: The server restart's return time is not measured: a reboot needs sudo or the provider, both excluded for agents
- source: spec-18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: E-151: Docker enabled at boot and unless-stopped on all three containers; no reboot performed
- 2026-12-03T20:08:52Z status=decision-pending owner=burndown by=smoke note=human=reboot the demo server once at a quiet time; the host check log (demo/log/host-check.log) and Sam's screen give the return time
- 2026-12-05T23:14:16Z status=resolved-by:18-2-get-the-owner-s-approval-of-the-server-s-price-then-bring-th by=owner note=reboot_23s_coming_soon,27s_iris_healthy,outside_check_pass;Planner_rebooted_via_provider_2026-12-04T08:49:32Z;times_in_E-223(was_E-151)

### DW-120: One-time owner steps to switch on the scheduled outside check (Story 18.6): create the repository secret DEMO_GATE_PASSWORD (the host's gate password), land .github/workflows/demo-check.yml on the default branch, run demo-check once by hand and confirm the failure notice arrives
- source: spec-18-6-tell-the-owner-from-outside-when-the-demo-is-down.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: a scheduled workflow runs only from the default branch; setting a secret is a repository-settings change (owner-only)
- 2026-12-03T20:26:14Z status=decision-pending owner=burndown by=spec_gate note=human=create the secret, land the workflow on main, run it once; expect saved-copy alerts while the daily install hour is empty
- 2026-12-05T23:14:16Z by=lead note=secret_set_2026-12-04;main_landing_and_cadence_wait_for_owner
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):stay_as_routed_with_the_recorded_recommendation;plan_addresses_or_declines;owner-only_parts_stay_with_the_owner
- 2026-12-10T00:14:11Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:21Z status=decision-pending owner=burndown by=burndown note=human=owner:land_demo-check.yml_on_main_with_its_cadence_and_run_it_once;name_DEMO_INSTALL_HOUR(secret_set_2026-12-04);declined_by_18.9_as_owner-only
- 2026-12-13T08:10:05Z status=dropped by=merge_gate note=action_item:epic-18-retro-item-182-switch-on-the-scheduled-outside-check-de(human:owner_switches_on_demo-check.yml)

### DW-125: The reading-age half of the stale-weather alert: the outside job reads the newest good live reading and alerts when it is older than a limit (moved from Story 18.6 by U-49)
- source: spec-18-6-tell-the-owner-from-outside-when-the-demo-is-down.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: contract/ has no humidity call yet and the status payload is closed; the gateway-log half is built in 18.6
- 2026-12-03T22:33:55Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=harvest note=extend demo/outside-check.py once Epic 7's humidity call exists; set and record the limit
- 2026-12-10T06:47:24Z status=resolved-by:18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=adjudication note=outside-check.py_reading_check(limit_3600s,E-253);ci/tests/demo-outside-figures.test.sh;live_PASS_reading_2026-12-10(E-257);residual_semantics_DW-539

### DW-126: The demo host check's tier-1 hygiene row 'the run's stdout is not the lines it logged' failed twice at random (an extra output line, not captured); unverified
- source: spec-18-6-tell-the-owner-from-outside-when-the-demo-is-down.md | severity: med | fix-risk: med | footprint: in-story
- evidence: lock-after-failure (full suite, four review layers running) and signal-inspect-hang (host-signal section) each failed the row once in about 13 runs; 10 instrumented section runs and 75 looped hang cases did not repeat it
- 2026-12-04T01:10:23Z status=routed owner=burndown by=cr note=unverified (maybe-false); settle by printing the run's output and the log tail when the row fails, then fix the source
- 2026-12-04T03:35:45Z occurrence=18-6-tell-the-owner-from-outside-when-the-demo-is-down
- 2026-12-04T04:03:34Z status=resolved-by:18-6-tell-the-owner-from-outside-when-the-demo-is-down by=adjudication note=rework 2 guard (444ff7a + review patches); the lead's fresh check that failed 3 of 3 now passes forward and reverse; rows print the stray line if it ever returns

### DW-141: demo/tests/release.test.sh defines its own session() helper, a near-copy of the one in demo/tests/host-check.test.sh, with no stated reason
- source: spec-18-7-prove-from-outside-that-no-account-the-image-ships-can-get-i.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: release.test.sh L75-77 and host-check.test.sh L190-192 hold the same cd-to-stack docker compose exec iris session pipe; overlay.sh, which both could share, has none
- 2026-12-04T07:14:37Z status=wontfix-accepted owner=18-7-prove-from-outside-that-no-account-the-image-ships-can-get-i by=cr note=reopen_if=a third stack test under demo/tests defines the same session helper

### DW-142: release-test.py cannot tell a wrong DEMO_SHIPPED_PASSWORD from a refusal: a mistyped value makes shipped-sign-in and shipped-change pass with nothing shown
- source: spec-18-7-prove-from-outside-that-no-account-the-image-ships-can-get-i.md | severity: med | fix-risk: med | footprint: in-story
- evidence: no account that keeps the value signs in through the proxy (CSPSystem keeps it and is refused on every passed path), so there is no outside control; R1 fixes the input as the environment only
- 2026-12-04T07:14:37Z status=by-design owner=18-7-prove-from-outside-that-no-account-the-image-ships-can-get-i by=cr note=smoke: check the value on the host first (CheckPassword on CSPSystem in an iris session, as release.test.sh does)

### DW-143: The release test's docstring names where the platform defines the shipped password, and E-156 lists CheckPassword per image account and that CSPSystem keeps the value under the demo setting
- source: spec-18-7-prove-from-outside-that-no-account-the-image-ships-can-get-i.md | severity: low | fix-risk: low | footprint: in-story
- evidence: the spec's Tasks require the docstring pointer and E-156's per-account bits; the lead kept them at the spec gate (R1-R4, veto U-58); E-119 already says CSPSystem is left as shipped
- 2026-12-04T07:14:37Z status=by-design owner=18-7-prove-from-outside-that-no-account-the-image-ships-can-get-i by=cr note=spec-bound (R1-R4); reopens only through a spec amendment of that public text
- 2026-12-03T11:44:20Z status=resolved-by:2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=adjudication note=eleven Conventions rows trimmed to their rules, detail moved to named addendum rows (E-127, E-128 new), settled Confirm rows and the DW-61 Deferred row removed; addendum.test.sh caps rows at 500 chars; lint_spine ok; review restored lost facts
- 2026-12-13T10:52:16Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=owner note=Planner_audit_2026-12-13he_2026-12-03T11:44:20Z_resolved-by_line_above_belongs_to_DW-63;reword_release-test.py_docstring+addendum_E-119,E-156,E-228_to_state_only_the_result,before_going_public
- 2026-12-18T01:35:52Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=Part_A:demo/release-test.py_entry_states_only_the_variable(pinned_in_demo-files.test.sh);addendum_rows_reworded

### DW-64: R-5: uninstall then install again counts as a repeat (installEnded survives uninstall; first-install cleanup and held gate skipped)
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: Installer.cls earlier from ^OcuDocket.Config(installEnded); module.xml has only Compile and Activate invokes
- 2026-12-03T02:51:57Z status=wontfix-accepted owner=2-0-epic-1-deferred-cleanup by=x0 note=reopen_if=an uninstall-then-install install-tier case, or a documented juror path, uses zpm uninstall before a reinstall

### DW-65: R-6: the after-install job can run for an install that was rolled back
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: AfterInstallJob does not check that the install it was scheduled for is the one recorded (plausible)
- 2026-12-03T02:51:57Z status=wontfix-accepted owner=2-0-epic-1-deferred-cleanup by=x0 note=reopen_if=a test or report shows install-time commands sent after a refused IPM install

### DW-66: R-8: the bridge reuses already-imported plug-in modules after a repeat install copies new files
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Bridge.Invoke clears finder caches but not sys.modules
- 2026-12-03T02:51:57Z status=routed owner=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=x0 note=Story 2.5 AC
- 2026-12-03T08:08:16Z status=resolved-by:2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=adjudication note=Bridge stamp: a process that imported under an earlier stamp refuses with a restart message, nothing reloads (ruling A); BridgeTest single and second-process tests, --rules stamp rows (1abb1ce plus review patches)

### DW-67: R-13: two manifest readers disagree (Dataset.IsEntry letters or digits; manifest.py letters only and accepts a boolean row count)
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Dataset.cls IsEntry vs manifest.py L6, L27-L37
- 2026-12-03T02:51:57Z status=routed owner=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=x0 note=Story 2.5 AC
- 2026-12-03T08:08:16Z status=resolved-by:2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=adjudication note=one ManifestEntryCases table run by DatasetTest and test_readers; bool, list, null, -0 cases (1abb1ce plus review patches)

### DW-68: R-14: any missing screen file is answered with index.html and 200, sign-in.json and pruned chunks included
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: ScreenFiles.Serve falls back to the index for every unresolved path
- 2026-12-03T02:51:57Z status=routed owner=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=x0 note=Story 2.5 AC
- 2026-12-03T08:08:16Z status=resolved-by:2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=adjudication note=ScreenFiles answers 404 for a missing file whose last segment has a dot; --screen rows (1abb1ce plus review patches)

### DW-69: R-15: reset.sh replaces a pending start flag
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: reset.sh writes restore over /durable/ocudocket/flag with no check for a pending reload or capture
- 2026-12-03T02:51:57Z status=wontfix-accepted owner=2-0-epic-1-deferred-cleanup by=x0 note=reopen_if=a reset during a pending reload or capture loses the pending action in a test or on the demo host

### DW-70: R-16: the dataset fetch never clears load/, so a file a newer manifest dropped stays
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: dataset_fetch.py writes verified files over the folder
- 2026-12-03T02:51:57Z status=routed owner=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=x0 note=Story 2.5 AC
- 2026-12-03T08:08:16Z status=resolved-by:2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=adjudication note=dataset_fetch removes unlisted files from load/ after a successful fetch; test_dataset_fetch (1abb1ce plus review patches)

### DW-71: R-18: a plug-in name can pass the scan and fail the figure reader's owner rule
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: plugins.py L90-L95 vs expected.py owner rule L79-L81 (plausible)
- 2026-12-03T02:51:57Z status=routed owner=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=x0 note=Story 2.5 AC
- 2026-12-03T08:08:16Z status=resolved-by:2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=adjudication note=one PLUGIN_ID rule in plugins.py used by the scan and expected.py; test_plugins, test_expected (1abb1ce plus review patches)

### DW-72: R-19: the envelope's state version is read after the payload is built
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Area.Reply wraps after Get; Envelope.Wrap reads StateVersion.Current()
- 2026-12-03T02:51:57Z status=routed owner=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=x0 note=Story 2.5 AC
- 2026-12-03T08:08:16Z status=resolved-by:2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=adjudication note=contexts read the state version first and the envelope takes it from the context; StatusTest, EnvelopeTest (1abb1ce plus review patches)

### DW-73: R-20: install.sh's wait ceiling (600 s) is unrelated to the installer's own waits (each up to 600 s)
- source: epic-1-retro-2026-12-03.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: install.sh L39 OCUDOCKET_INSTALL_WAIT vs Installer.cls L55-L58
- 2026-12-03T02:51:57Z status=routed owner=2-0-epic-1-deferred-cleanup by=x0 note=Story 2.0 AC
- 2026-12-03T06:02:23Z status=resolved-by:2-0-epic-1-deferred-cleanup by=adjudication note=install.sh default ceiling 1080 s derived from the installer's waits; tier-1 tripwire in install-sh.test.sh (counter fixture) with mutation lines; e5fd498 plus review patches

### DW-75: install.sh's container-side marker time arithmetic (stat, boot time, process 1 start field, CLK_TCK) is run by no test with a stale marker on a real container
- source: spec-2-0-epic-1-deferred-cleanup.md | severity: med | fix-risk: low | footprint: in-story
- evidence: install.sh:107-136; the tier-1 fakes answer the numbers, so a wrong field index stays green
- 2026-12-03T04:46:52Z status=open owner=2-0-epic-1-deferred-cleanup by=harvest note=QA or review: one install-tier case with a stale failed marker on a real container
- 2026-12-03T06:02:23Z status=resolved-by:2-0-epic-1-deferred-cleanup by=adjudication note=QA install-tier --marker runs install.sh's own container-side marker command over a stale and a fresh failed file on a real container; mutations field 20->19 and t/h dropped went red

### DW-76: The refused-repeat matrix row (gate refusal after the record moved before the gate, inside IPM's transaction) has no test of its own
- source: spec-2-0-epic-1-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Installer.cls Install; rests on E-90; no second dataset until Epic 21
- 2026-12-03T04:46:52Z status=open owner=2-0-epic-1-deferred-cleanup by=harvest note=QA: a refusal can be forced with a decoy configured dataset id
- 2026-12-03T06:02:23Z status=resolved-by:2-0-epic-1-deferred-cleanup by=adjudication note=QA --adapter refused-repeat rows: TSTART, Install() refused by decoy dataset zz-refused, TROLLBACK; record, seed, roles and service credential checked; mutation Record below gate went red

### DW-78: install.sh's marker freshness reads the container start as /proc btime plus process 1's start ticks; a VM clock step after the start (a Mac waking from sleep) moves btime later, so a failure of the current run can read as stale and install.sh waits the full 1080 s
- source: spec-2-0-epic-1-deferred-cleanup.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Linux recomputes btime from the wall clock; the failed file's mtime is fixed, so after a step a rerun without a restart hides the failure until the ceiling (inference: Docker Desktop's resync after sleep not measured)
- 2026-12-03T05:34:00Z status=wontfix-accepted owner=2-0-epic-1-deferred-cleanup by=cr note=reopen_if=the btime line of /proc/stat in a running stack's container reads later after a host sleep
- 2026-12-03T19:50:27Z status=resolved-by:2-8-ci-runs-green-on-github-hosted-runners by=adjudication note=install.sh no longer compares clocks: a failed file counts only when the started run identity matches the container's current run (boot id plus process 1 start ticks)

### DW-79: install.sh now waits up to 1080 s, but docker-compose.yml's healthcheck start_period stays 600 s, so a valid install slower than about 615 s shows 'health unhealthy' in install.sh's Waiting lines and in docker compose ps while it still completes
- source: spec-2-0-epic-1-deferred-cleanup.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: docker-compose.yml L18 start_period 600s (pinned by ci/tests/package-files.test.sh L168) was paired with the old 600 s ceiling; the measured install takes 49 s
- 2026-12-03T05:34:03Z status=wontfix-accepted owner=2-0-epic-1-deferred-cleanup by=cr note=reopen_if=a real install takes over 600 s, or install.sh prints 'health unhealthy' in a Waiting line

### DW-84: A repeat install in a process that already used the bridge is refused with the restart text (under PluginMessage when the plan loads nothing)
- source: spec-2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone.md | severity: med | fix-risk: med | footprint: in-story
- evidence: Install records a new pythonStamp first (Installer.cls L131); a zpm load retried in the same terminal (e.g. after a fetch failure) is refused at Dataset.Fetch or CheckPlugins (Bridge.Invoke stamp check; BridgeTest shows the refusal)
- 2026-12-03T07:48:33Z status=decision-pending owner=burndown by=cr note=accept restart-on-retry | stamp = digest of copied files | early session check with its own text (new install text)
- 2026-12-03T08:08:09Z status=routed owner=burndown by=lead note=decided(decide,implementation_detail_of_ruling_A): the Python stamp becomes a digest of the copied package files, so a retry with the same files is not refused and only a real change asks for a restart; charter in the Epic 2 burn-down story
- 2026-12-04T02:22:03Z owner=3-1-recompute-every-loaded-warning-in-the-change-item-and-write by=burndown note=overflow: decided stamp = digest of the copied Python package files so a same-files retry is not refused; Story 3.1 is the first Epic 3 story that runs bridge code in the change item and adds install-time work
- 2026-12-04T03:39:28Z owner=3-4-epic-2-deferred-cleanup-part-2-a-stale-python-process-is-ref by=x0 note=re-owned_within_epic_3:split_X.0_ruling(product_default_4);Story_3.4_does_DW-84_with_retro_A-6(R-1,R-2)_before_3.1
- 2026-12-04T10:42:23Z status=resolved-by:3-4-epic-2-deferred-cleanup-part-2-a-stale-python-process-is-ref by=adjudication note=digest_of_copied_files_checked_at_call_time(2089898);same-session_pair_in_ipm.sh_clean_and_BridgeTest_pin_it

### DW-85: tier 2 runs every class in one session, so the first bridge call fixes that process's Python stamp for every later class
- source: spec-2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: ci/tier.sh L172-190 runs one DebugRunTestCase per class in one session; a bridge call while a test has killed ^OcuDocket.Config stamps the process with '' and later calls are refused
- 2026-12-03T07:48:33Z status=routed owner=2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=cr note=first Epic 2 story whose ObjectScript tests reach the bridge: one session per class, or fixtures keep pythonStamp
- 2026-12-03T11:44:20Z status=resolved-by:2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=adjudication note=ci/tier.sh runs each tier 2 class in its own IRIS session; fake-stack case in ci/tests/tier.test.sh

### DW-86: ci/dataset.py checks manifest entries with a third copy of the entry rule that accepts rows below 0 and any table text
- source: spec-2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci/dataset.py L104-108 tests isinstance(rows, int) and a str table only; ManifestEntryCases is never run through it
- 2026-12-03T07:48:33Z status=wontfix-accepted owner=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=cr note=reopen_if=a data/*/manifest.json passes ci/dataset.py with rows<0 or a table outside SC_Data.[A-Za-z][A-Za-z0-9]*

### DW-87: The R-8 restart refusal reaches an API caller only as internal, and no log keeps its text
- source: spec-2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone.md | severity: low | fix-risk: med | footprint: in-story
- evidence: OcuDocket.Api.ErrorWriter writes only {code, message}; no area calls the bridge per request yet, so only the installer's terminal shows the restart text
- 2026-12-03T07:48:33Z status=wontfix-accepted owner=2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone by=cr note=reopen_if=the first API area that calls the bridge per request answers internal and the restart text is in no log

### DW-89: installer_text in ci/install-tier/lib.sh has no hermetic test
- source: spec-2-6-epic-1-deferred-cleanup-part-3-the-install-tier-and-the-inst.md | severity: low | fix-risk: low | footprint: in-story
- evidence: covered only by the Docker runs of --stops and --ipm figures
- 2026-12-03T09:42:19Z status=wontfix-accepted owner=2-6-epic-1-deferred-cleanup-part-3-the-install-tier-and-the-inst by=harvest note=reopen_if=a message moved out of Installer.cls is not found by installer_text in a --stops or --ipm figures run
- 2026-12-03T10:11:45Z status=resolved-by:2-6-epic-1-deferred-cleanup-part-3-the-install-tier-and-the-inst by=adjudication note=QA five installer_text rows plus the review's missing-class row in ci/tests/tier-checks.test.sh; mutations recorded in the spec

### DW-93: Story 16.1's AC states shippable stock as 53,123 units (58 lots) with lots of quantity 0 left out; measured 57 lots (the quantity-0 Candy Canes row was counted by the study)
- source: spec-2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: PRD addendum section 1.1 corrected 2026-12-03 by Story 2.1 (reproduce-or-correct); epics.md Story 16.1 text not yet
- 2026-12-03T10:46:54Z status=routed owner=16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=lead note=correct the lot count to 57 (and 54 at 2026-12-14 if stated) when 16.1 plans; the figure itself comes from expected/
- 2026-12-08T08:07:30Z status=resolved-by:16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=adjudication note=AC_amended_to_57_lots(epics.md);ShippableStockTest_asserts_57_lots_at_21d_Dec11(QA_mutation:dropped_buildRestriction_went_red)

### DW-94: The install does not compare the step-1-engine expected file: step 1 is off in release/steps and the tables' column names differ from the CSV files the engine reads
- source: spec-2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Story 2.1 plan Design Notes item 2; docs/readme/40-ipm.md keeps the DW-60 by-design state
- 2026-12-03T10:46:54Z status=routed owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=lead note=Story 2.2 settles the tables reader (AD-21); have the install compare the engine's figures whose step is on, or record why not
- 2026-12-03T10:47:03Z status=routed owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=spec_gate note=bullet planted in Story 2.2
- 2026-12-03T11:38:21Z status=routed owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=cr note=also: next-expiring.* names are worked only by the tier 1 harness; NoFiguresDetail says no figures exist (2.1 cr)
- 2026-12-03T15:33:43Z status=resolved-by:2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=adjudication note=Figures.CompareFigures compares the step-1-engine file of every step that is on; --ipm loaded shows CHECK step-1-engine lines with step 1 on in a tree copy; --ipm clean pins the skip with step 1 off (review)

### DW-99: The step 1 engine's public functions (stock, can-ship, next_expiring_lot, figures) are not pinned in ci/seams.txt
- source: spec-2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Story 2.1 Design Notes item 9: pin 2.1 and 2.2's engine signatures together in Story 2.4
- 2026-12-03T11:21:47Z status=routed owner=2-4-write-the-step-1-calls-into-the-contract-with-the-warning-s by=lead note=Story 2.4 adds the step 1 engine seams to ci/seams.txt with the contract calls
- 2026-12-03T11:38:21Z status=routed owner=2-4-write-the-step-1-calls-into-the-contract-with-the-warning-s by=cr note=also pin ocudocket_io.expected.check, the public comparison Story 2.1 extracted from compare (2.1 cr)
- 2026-12-04T00:11:13Z occurrence=2-10-the-next-expiring-lot-answer-lists-its-cutoff-and-every-lot by=cr note=Story 2.10 adds public stock.cutoff and the cutoff and skippedLots keys of next_expiring_lot; pin them with the rest
- 2026-12-04T02:02:20Z status=resolved-by:2-4-write-the-step-1-calls-into-the-contract-with-the-warning-s by=adjudication note=ci/seams.txt pins the engine seam (stock, can_ship, cutoff, next_expiring_lot keys incl. cutoff and skippedLots, figures, expected.check) and step-1-calls (contract shapes, area classes, Calls keys); 33 seams

### DW-101: ci/readme.py knows only plug-in owners: a README marker naming step-<n>-engine fails as no plug-in, and an unmarked step 1 figure in docs/readme passes unchecked
- source: spec-2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: ci/readme.py builds owners and loaded from plugins.scan only (L129-130), fails a non-plug-in owner (L175-177), and loaded_figures reads only self.loaded; Story 2.1 ships step-1-engine files
- 2026-12-03T11:38:14Z status=routed owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=cr note=teach readme.py the engine owners whose step is on, with readme.test.sh mutants, beside DW-94's install change
- 2026-12-03T15:33:43Z status=resolved-by:2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=adjudication note=ci/readme.py takes loaded owners from expected.owners, engine owners included; readme.test.sh cases

### DW-102: test_reference_figures.stated_figures repeats ci/readme.py's unmarked-figure scan (numbers with $ and commas stripped, a significant-digit floor) over python/ and src/ with its own thresholds
- source: spec-2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th.md | severity: low | fix-risk: med | footprint: in-story
- evidence: python/tests/test_reference_figures.py NUMBER/significant/stated_figures against ci/readme.py NUMBER/numbers_in/significant/loaded_figures; a python test cannot import the ci/ script
- 2026-12-03T11:38:18Z status=wontfix-accepted owner=2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th by=cr note=reopen_if=a third scan of expected figures over text appears, or DW-101 changes readme.py's scan and not the test's

### DW-103: The British spelling licence remains in owner-only files: the key licences_allowed in _bmad/custom/unattended.yaml and prose in _bmad/custom/skill-rules.md, .claude/commands/epic-cycle.md and .claude/IRIS-MCP-SKILLS.md
- source: spec-2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Story 2.7 plan choice 1: the DW-35 check skips _bmad/ and .claude/, which only the owner may edit
- 2026-12-03T12:11:35Z status=decision-pending owner=burndown by=lead note=human=the owner renames licence to license in those owner-only files (the policy key needs the kit's reader changed too), or records them as an exception
- 2026-12-04T03:31:58Z status=dropped by=unattended note=action_item:epic-2-retro-item-28-rename-the-british-spelling-licence-in-t

### DW-104: The Story 1.7 spec still states why the demo's settings exist at L199, outside the DW-58 file list and the new scan
- source: spec-2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: spec-1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta.md:199 matches the reason pattern
- 2026-12-03T12:56:32Z status=open owner=2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=harvest note=reword that line to AR-106's level (a finished story's record under implementation-artifacts; the lead's area) in this story
- 2026-12-03T13:42:02Z status=resolved-by:2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=adjudication note=Story 1.7 spec L199 reworded and added to the reason scan; Story 1.13 spec L189 and L420 reworded too (review)

### DW-105: A local install after a demo install on the same instance stops at the local account, which the demo setting now lists and the rule refuses to change
- source: spec-2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli.md | severity: low | fix-risk: high | footprint: out-of-footprint
- evidence: Installer.Install L88 runs EnsureUser only with the demo setting off and lifts the rule only with it on; after a demo install Secure lists the local name, so EnsureUser's change is refused
- 2026-12-03T13:35:10Z status=wontfix-accepted owner=2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=cr note=reopen_if=a spec or the README supports turning the demo setting off on an instance that had a demo install

### DW-106: Check 9 of ci/static-checks.sh has no way to exempt a verbatim third-party text that holds the British spelling of license
- source: spec-2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Check 9 scans every text file outside _bmad-output/, _bmad/ and .claude/; U-6 makes an exception's license equal the lockfile's string; no such text exists today
- 2026-12-03T13:35:10Z status=wontfix-accepted owner=2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=cr note=reopen_if=check 9 FAILs on a third-party file that may not be reworded (an upstream license, notices, the lockfile)

### DW-107: The reason scan of ci/tests/tier-checks.test.sh covers a fixed file list, not every committed file
- source: spec-2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli.md | severity: low | fix-risk: med | footprint: in-story
- evidence: The scan reads the addendum, the records, the Story 1.7 spec and the handoff; at review time the pattern matched no other committed line outside _bmad/ and .claude/
- 2026-12-03T13:35:10Z status=wontfix-accepted owner=2-7-epic-1-decision-sheet-items-us-spelling-in-the-license-tooli by=cr note=reopen_if=git grep --untracked -i -E of the decoded reason pattern outside _bmad/ and .claude/ finds a line

### DW-108: With step 1 on and only an engine file, the figure gate's owners are pinned only by a source-text check, not by a run
- source: spec-2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Story 2.2 implement deferred item; release/steps ships step 1 off
- 2026-12-03T15:00:38Z status=open owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=harvest note=QA: a behavior test (tier 2 or --ipm on a tree copy with step 1 on) or close with a probe
- 2026-12-03T15:33:43Z status=resolved-by:2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=adjudication note=FigureGateTest (tier 2) runs CheckFigures with step 1 on and off over the engine files

### DW-109: The engine's figure-name grammar (figures.FIGURE_NAME) is a copy of plugins.FIGURE_NAME (Rule 2); removing it means plugins.py imports the engine's, a pinned seam outside the story
- source: spec-2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: Both modules compile the same pattern; the engine may not import the plug-in scan; test_the_figure_grammar_is_the_plug_in_scans pins the two equal
- 2026-12-03T15:32:29Z status=wontfix-accepted owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=cr note=reopen_if=test_the_figure_grammar_is_the_plug_in_scans red, or git grep finds a third copy of the pattern under python/

### DW-110: FigureGateTest depends on the package's expected/ roster (only the step-1-engine file of the recorded as-of date, no plug-in): CheckFigures reads PackageFolder() and takes no folder
- source: spec-2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Its step-on and step-off tests pass for the gate's reasons only while no other owner has a file for that date; TestThePackageHoldsNoExpectedFileButTheEngineFiles guards it in the same class
- 2026-12-03T15:32:29Z status=wontfix-accepted owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=cr note=reopen_if=FigureGateTest:TestThePackageHoldsNoExpectedFileButTheEngineFiles red (another owner has a file for the as-of date)
- 2026-12-08T15:54:04Z occurrence=14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th
- 2026-12-08T15:54:04Z status=wontfix-accepted owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=cr note=re-assessed at 14.1 (2a job file): step tests use 0 and 0 1, pin extended; reopen_if=FigureGateTest pin red again

### DW-111: --ipm unchecked relies on the shipped release/steps listing no step with a step-<n>-engine file; once step 1 ships, a held instance has figures to compare and the case goes red
- source: spec-2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou.md | severity: low | fix-risk: med | footprint: in-story
- evidence: case_unchecked runs over the shipped tree and expects the no-figures stop; the compared owners now include the engine owner of each step that is on (expected.owners)
- 2026-12-03T15:32:29Z status=wontfix-accepted owner=2-2-work-on-time-share-longest-delivery-on-record-and-the-48-hou by=cr note=reopen_if=release/steps lists 1, or any step whose expected/supplied/<as-of>/step-<n>-engine.json exists
- 2026-12-13T10:52:17Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=owner note=Planner_audit_2026-12-13:IPM_unchecked_case_step-aware
- 2026-12-17T16:07:07Z status=wontfix-accepted by=owner note=U-284_keep(2026-12-17T15:19:42Z#874):release/steps_stays_0_on_the_build_branch;the_stepped_tree_runs_in_install-readme(x64,arm64) reopen_if=a_tier_or_install_case_runs_a_tree_whose_release/steps_lists_step_1

### DW-115: Switching step 1 on in release/steps turns the step 0 install-tier checks red (they expect one setting record and custom=2)
- source: spec-2-3-declare-the-humidity-readings-humid-periods-and-feed-events.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: adapter.sh L132, L216, L300, L312 expect RES settings 1; ipm.sh L588 and stops.sh L80 expect custom=2; with release/steps listing 1 the install writes 4 setting records and the three step 1 objects (Story 2.3)
- 2026-12-03T17:45:39Z status=routed owner=burndown by=cr note=make these counts step-aware like ipm.sh case_clean (step1_state) before the release switches step 1 on
- 2026-12-04T02:22:03Z owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=burndown note=overflow: switching step 1 on in release/steps is a release-procedure step (O-33, Story 30.5); the step 0 install-tier checks that expect one setting record and custom=2 must follow the steps then on
- 2026-12-17T16:07:07Z status=wontfix-accepted by=owner note=U-284_keep(2026-12-17T15:19:42Z#874):release/steps_stays_0_on_the_build_branch;the_stepped_tree_runs_in_install-readme(x64,arm64) reopen_if=a_tier_or_install_case_runs_a_tree_whose_release/steps_lists_step_1

### DW-116: Story 2.3's amended epics AC and its spec's Design Notes 2 and 5 call the period's uid the product's generated key; the writer builds it
- source: spec-2-3-declare-the-humidity-readings-humid-periods-and-feed-events.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: epics.md L2239 says uid is the product's generated key; addendum E-101 says the caller supplies uid; AD-27 builds it from kind and subject; OcuHumidPeriodObject's comment is already right
- 2026-12-03T17:45:45Z status=wontfix-accepted owner=2-3-declare-the-humidity-readings-humid-periods-and-feed-events by=cr note=reopen_if=epics.md Story 2.3 AC still says generated key when Story 2.4 is planned (lead's one-line wording fix)
- 2026-12-03T17:46:57Z status=resolved-by:2-3-declare-the-humidity-readings-humid-periods-and-feed-events by=adjudication note=lead reworded the amended epics.md AC: uid is the record's key built by the writer (AD-27)

### DW-117: StepOneDeclarationsTest guards only on Config.InstallEnded(), so a development slot where an install had ended would get the three permanent objects
- source: spec-2-3-declare-the-humidity-readings-humid-periods-and-feed-events.md | severity: low | fix-risk: med | footprint: in-story
- evidence: the spec's Always clause fixes the guard as InstallEnded; Rule 21 lets a runner run installer steps on its slot; slot A has no installEnded and no SC.Data.Ocu class (checked 2026-12-03)
- 2026-12-03T17:45:45Z status=by-design owner=2-3-declare-the-humidity-readings-humid-periods-and-feed-events by=cr note=spec-bound guard (Always clause); reopens only by a spec amendment that adds a stack marker

### DW-121: A slow Chromium package mirror, which cancelled run 2's install job, would also push static, install-probes and install-refusals past their caps
- source: spec-2-8-ci-runs-green-on-github-hosted-runners.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Run 47193208895: playwright install --with-deps chromium took 8.25 min in install, 0.6-0.9 min elsewhere; static 10.2/15, install-probes 14.4/20, install-refusals 14.0/20 min; +7.4 min puts each over
- 2026-12-03T20:44:55Z status=routed owner=burndown by=cr note=rework item kept other jobs unchanged; lead may raise the 3 caps before run 3 (timeouts are decide); a red run reopens 2.8
- 2026-12-04T02:22:03Z owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=burndown note=overflow: raise static, install-probes and install-refusals caps for a slow Chromium mirror (run 2 measured 8.25 min for that step) when the release rehearsal runs CI on hosted runners
- 2026-12-04T03:39:28Z owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=Epic_2_retro_A-3_asks_for_the_caps_before_the_next_hosted_run,not_at_30.3;Story_3.5_raises_them;the_30.3_bullet_in_epics.md_is_left_for_the_orchestrator
- 2026-12-04T13:56:16Z status=resolved-by:3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=adjudication note=ci.yml_caps_static=30,install-probes=38,install-refusals=33(bbaca79);package-files.test.sh_pins_them
- 2026-12-04T08:19:42Z occurrence=4-2-show-the-warehouse-kpis-as-tiles-with-their-definitions-one
- 2026-12-04T13:23:53Z owner=5-0-epic-4-deferred-cleanup by=x0 note=Epic 4 retro A-2 (F-1): Story 5.0 raises the static, install-probes and install-refusals caps (or moves --screen to its own job) before Epic 5 adds browser specs
- 2026-12-04T14:35:51Z status=resolved-by:5-0-epic-4-deferred-cleanup by=adjudication note=ci.yml static 15->30, install-probes 20->40, install-refusals 20->30 with basis comments (build 4cbd0a9 + review patches); pinned by ci/tests/package-files.test.sh 21 PASS with cut_timeout mutants

### DW-122: Untested branches of SeedDeclaration Holds and Inspect
- source: spec-2-9-a-later-install-completes-partly-written-seed-records-and-a.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Story 2.9 implement deferred
- 2026-12-03T21:58:25Z status=open owner=2-9-a-later-install-completes-partly-written-seed-records-and-a by=harvest note=QA: tier 2 cases on a throwaway stack
- 2026-12-03T22:58:31Z status=resolved-by:2-9-a-later-install-completes-partly-written-seed-records-and-a by=adjudication note=QA's four SeedDeclarationTest cases (Holds keys and types; Inspect not-found, foreign row, other value, failed read, unreadable table) and the review's failed-read test

### DW-123: No executed refusal test for the declared flag or the IsOurs guard of RemainsMessage
- source: spec-2-9-a-later-install-completes-partly-written-seed-records-and-a.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Story 2.9 implement deferred; pinned only by InstallerTest text checks
- 2026-12-03T21:58:25Z status=open owner=2-9-a-later-install-completes-partly-written-seed-records-and-a by=harvest note=QA: an executed refusal on a throwaway stack with and without our service account
- 2026-12-03T22:58:31Z status=resolved-by:2-9-a-later-install-completes-partly-written-seed-records-and-a by=adjudication note=three adapter first-install refusals: the sentence appears only with OcuDocket's account after the declarations began; a foreign account or a gate refusal gives none

### DW-124: The product may normalize stored seed values (numeric scale, empty string against NULL), which the completion rule's same-value check does not measure
- source: spec-2-9-a-later-install-completes-partly-written-seed-records-and-a.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Story 2.9 implement deferred; not measured
- 2026-12-03T21:58:25Z status=wontfix-accepted owner=2-9-a-later-install-completes-partly-written-seed-records-and-a by=harvest note=reopen_if=a partial seed whose rows hold the file's values is refused as other state on an instance
- 2026-12-03T22:54:37Z occurrence=2-9-a-later-install-completes-partly-written-seed-records-and-a

### DW-127: F-2: the default minimum days lives in stock.py, figures.py (found case ignores a file's minimum-days) and MinimumDaysSetting.cls with no test tying them
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: stock.py L12, figures.py L109, MinimumDaysSetting.cls L9
- 2026-12-04T03:39:28Z status=open owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=retro A-9; fix in Story 3.5
- 2026-12-04T13:56:16Z status=resolved-by:3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=adjudication note=figures.py_found_case_uses_a_file's_minimum-days;test_engine_deliveries_flipped;defaults_tied_by_tier1

### DW-128: R-5: unit_prices divides value by quantity before multiplying by units, so half-cent cases round down (0.11/6 x3 gives 0.05)
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: stock.py L67, figures.py L31; confirmed by running in the Epic 2 retro
- 2026-12-04T03:39:28Z status=open owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=retro A-9; fix before a second dataset ships, in Story 3.5
- 2026-12-04T13:56:16Z status=resolved-by:3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=adjudication note=exact_Fraction_prices_divided_once;0.11/6x3=0.06_pinned_in_test_engine_stock_and_deliveries

### DW-129: R-6: an empty order-line Quantity or Value fails without naming the row
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: stock.py L64, L67 unguarded Decimal()
- 2026-12-04T03:39:28Z status=open owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=retro A-9; Story 3.5
- 2026-12-04T13:56:16Z status=resolved-by:3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=adjudication note=unit_prices_raises_ValueError_naming_the_line_ID;pinned_by_test_engine_stock

### DW-130: R-8: a plug-in module step_1_engine takes the engine owner's id step-1-engine and its figures merge with the engine's
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: expected.py L135-L155; the Story 2.5 name rule accepts it
- 2026-12-04T03:39:28Z status=open owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=retro A-9; Story 3.5
- 2026-12-04T13:56:16Z status=resolved-by:3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=adjudication note=plug-in_scan_refuses_step-<n>-engine_ids;test_plugins_ties_it_to_expected.engine_owner

### DW-131: R-13: the bridge-called input functions expected:owners, :compare_steps and agreement.differences are not pinned in ci/seams.txt
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Ops/Figures.cls L49, L87; ci/seams.txt L125-L128
- 2026-12-04T03:39:28Z status=open owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=retro A-9; Story 3.5
- 2026-12-04T13:56:16Z status=resolved-by:3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=adjudication note=owners,compare_steps,differences_in_the_plugin_seam;signature.test.sh_renames_go_red

### DW-132: R-7: supplier ids that differ only in case overwrite each other in on-time figures, and an id with _ or a space raises and discards the stock figures
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: figures.py L50-L55
- 2026-12-04T03:39:28Z status=wontfix-accepted owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=reopen_if=a dataset (the Epic 21 generator or a juror's) has supplier ids differing only in case or containing _ or a space

### DW-133: R-9: a negative lot quantity is listed as empty, and a longest delivery of 0 or below makes shipments overdue at once
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: stock.py L164; deliveries.py L94, L112
- 2026-12-04T03:39:28Z status=wontfix-accepted owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=reopen_if=a dataset has a negative lot quantity or a delivery dated before its ship date (the supplied dataset has neither)

### DW-134: R-10: the step 1 areas load the full context and answer 500 where 501 is meant when a manifest copy is missing
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: Router.cls L33-L35; harmless while step 1 is off in release/steps
- 2026-12-04T03:39:28Z status=wontfix-accepted owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=reopen_if=a step 1 route answers 500 for not-built after Epics 4, 6 and 7 fill the routes
- 2026-12-13T10:52:17Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=owner note=Planner_audit_2026-12-13:bullet_in_30.3
- 2026-12-17T00:44:46Z status=wontfix-accepted by=adjudication note=rehearsal_49778391326_loaded_every_area_with_release_steps_on_x64,arm64,IPM;the_500-vs-501_case_needs_a_missing_manifest_copy;reopen_if=a_release-steps_install_answers_500_on_a_step-1_area

### DW-135: R-11: a seed of a Numeric value with more decimals than the product keeps can never be completed (exact compare)
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: SeedDeclaration.cls L97-L112; no shipped seed has such a value
- 2026-12-04T03:39:28Z status=wontfix-accepted owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=reopen_if=a shipped seed declares a Numeric value with more decimals than the product stores

### DW-136: R-12: install.sh's 1,080 s ceiling assumes a 300 s load while the dataset fetch worst case is longer, and env_value reads an inline .env comment literally
- source: epic-2-retro-2026-12-04.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: install.sh; Epic 2 retro EDGE-15, ADV-10 (plausible)
- 2026-12-04T03:39:28Z status=wontfix-accepted owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=x0 note=reopen_if=install.sh gives up while the installer is still fetching, or a .env line with an inline comment sets the demo setting while install.sh prints the local account

### DW-145: AD-17's text, epics.md AR-20 and the IsReady story criterion, and addendum E-115 still say the IPM path is ready when the installer has ended; only the Conventions row Ready names the after-install step
- source: spec-3-0-epic-2-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Story 3.0 deferred: IsReady() IPM branch now reads Config.AfterInstallOutcome() for the install that ended last
- 2026-12-04T08:52:07Z status=by-design owner=3-0-epic-2-deferred-cleanup by=harvest note=AD-12 counts the install-time commands and the candidate wait among the installer's steps, so 'the installer has ended' (AD-17) already includes them; the Conventions row (veto U-53) says it explicitly; amending AD-17 unattended would touch an AD done stories cite (U7 c)

### DW-147: On the IPM path presses are refused not-open until the background step after the install records passed, and a failed step shows only in ^OcuDocket.Config; docs/readme/40-ipm.md says to sign in right after the install
- source: spec-3-0-epic-2-deferred-cleanup.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 3.0 made IPM readiness the step's passed record (SavedCopy.IsReady); the step runs in a job after zpm returns, and 40-ipm.md L38 says open /ocudocket/ and sign in
- 2026-12-04T09:20:41Z status=escalated owner=burndown by=cr note=public-facing README text not in UX or PRD (veto window); say presses wait for the step and how to read its outcome
- 2026-12-05T05:59:33Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=unattended note=README_IPM_part_says_presses_wait_for_after-install_step_and_how_to_read_it;veto_U-77
- 2026-12-14T05:17:48Z status=routed owner=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=orchestrator note=split_to_Story_30.6(Planner_delegation_2026-12-14:Epic_30_early_start,wording_only)
- 2026-12-14T07:09:50Z status=resolved-by:30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=adjudication note=docs/readme/40-ipm.md:38_says_the_install_ends_before_the_background_step_passes,every_press_is_refused_until_then,IsReady()_prints_1/0,^OcuDocket.Config(afterInstall)_shows_passed/failed;pinned_by_ci/tests/wording-readme.test.sh_ipm_check+mutants

### DW-148: Story 3.0 Task 1's measurement of lastUpdatedTime (UTC, YYYY-MM-DD HH:MM:SS.mmm, moved by a data API Update, comparable with a bound string) is recorded only in the spec's Design Notes, not as an addendum E-row
- source: spec-3-0-epic-2-deferred-cleanup.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: AfterInstall.CountRows relies on it; addendum E-104 and E-130 only list the column; an E-row needs a pin in ci/tests/addendum.test.sh (lead's planning artifact)
- 2026-12-04T09:20:47Z status=wontfix-accepted owner=3-0-epic-2-deferred-cleanup by=cr note=reopen_if=a later plan or review re-measures lastUpdatedTime or relies on its form without the spec 3.0 measurement

### DW-149: AD-7's rule 'It stops, naming the check, when any candidate is failed' no longer matches: since Story 3.0 (Epic 2 A-7) the wait judges only rows written since the start of the earliest install not yet followed by a passing step
- source: spec-3-0-epic-2-deferred-cleanup.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: WaitListed filters both counts by Config.InstallStarted(); RecordInstallStarted keeps it after an install whose step did not pass, so AD-7's stopped-install sentence still holds
- 2026-12-04T09:20:54Z status=decision-pending owner=burndown by=cr note=spine text amendment is the lead's (Rule 20, veto window), as DW-145 did for AD-17
- 2026-12-05T05:59:33Z status=decision-pending owner=burndown by=unattended note=inbox=U-76
- 2026-12-05T08:45:46Z status=resolved-by:3-0-epic-2-deferred-cleanup by=owner note=U-76_(a)_AD-7_text_amended

### DW-150: A process whose first bridge call lands while the package files are in flux (an IPM file copy, a BridgeTest probe or changed file) keeps that digest as its mark and is refused until a restart
- source: spec-3-4-epic-2-deferred-cleanup-part-2-a-stale-python-process-is-ref.md | severity: low | fix-risk: high | footprint: in-story
- evidence: Bridge.Invoke sets bridge_digest from the digest taken at the first import, and a later digest of the settled files differs. Today only install and test sessions call the bridge, and each first call follows the copy.
- 2026-12-04T10:40:47Z status=wontfix-theoretical owner=3-4-epic-2-deferred-cleanup-part-2-a-stale-python-process-is-ref by=cr note=real if a long-lived job (3.1 change item) makes its first bridge call mid-copy or mid-probe; Risks says refused once

### DW-151: An install whose first bridge call is Dataset.Fetch (a plan that loads rows) and that then prunes a stale python/ file is refused with the restart text at CheckPlugins
- source: spec-3-4-epic-2-deferred-cleanup-part-2-a-stale-python-process-is-ref.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Install() runs Decide (Fetch calls the bridge and keeps the digest) before RemoveStale deletes python/ files the source no longer holds, then CheckPlugins. Needs an earlier copy with a since-deleted module and a plan that loads rows.
- 2026-12-04T10:40:47Z status=wontfix-accepted owner=3-4-epic-2-deferred-cleanup-part-2-a-stale-python-process-is-ref by=cr note=reopen_if=an IPM upgrade that removes a python/ module answers the restart text while the plan loads rows

### DW-159: The addendum's front matter keeps updated: 2026-12-02 while E-126 holds facts of 2026-12-03 and 2026-12-04
- source: spec-3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim.md | severity: low | fix-risk: low | footprint: in-story
- evidence: addendum.md line 5 reads updated: 2026-12-02; Story 2.2's E-129 (2026-12-03) did not bump it either
- 2026-12-04T13:54:56Z status=by-design owner=3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim by=cr note=spec: touch only the lines each item needs; Epic 18 edits the addendum beside this story
### DW-137: Next-expiring call: an asOf before 1840-12-31 answers 500 internal when a lot qualifies (Formatter.Date refuses it), though the spec, AD-5 and the README say any date
- source: spec-6-1-answer-the-next-expiring-lot-call-with-the-lot-or-the-reason.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: slot D: Formatter.Date("1800-01-01") refuses (not a calendar date); $ZDateH(d,3) refuses dates before 1840-12-31; Lots.Sentence formats asOf for a found lot; the 500 is inferred from the router
- 2026-12-04T05:00:24Z status=escalated owner=burndown by=cr note=choose: widen Formatter/IsDate date range (Epic 1 owns, AD-23) or refuse pre-1841 dates and amend spec+README (U-55)
- 2026-12-04T05:07:36Z status=escalated owner=burndown by=cr note=measured on a ci/stack.sh stack: PART001 asOf=1800-06-01 answers 500 internal; PROD001 and 1841-01-01 answer 200
- 2026-12-04T16:00:58Z status=routed owner=21-3-install-with-the-second-dataset-by-one-setting by=unattended note=refuse_asOf_before_1841-01-01_with_400_invalid-date;spec_and_README_say_so;veto_U-68
- 2026-12-13T19:22:31Z status=resolved-by:21-3-install-with-the-second-dataset-by-one-setting by=adjudication note=delivered_in_a15acb98_and_review_patches;pinned_by_story_tests(spec_Verification)

### DW-138: Next-expiring call: an asOf in 9999-12-11..9999-12-31 with no minimumDays answers 400 invalid-minimum-days, while the README (U-55) says the call accepts any date
- source: spec-6-1-answer-the-next-expiring-lot-call-with-the-lot-or-the-reason.md | severity: low | fix-risk: low | footprint: in-story
- evidence: the default 21 days take the cutoff past 9999-12-31 (tier 1 test_the_default_days_that_take_the_cutoff_past_the_last_date_are_refused); Design Note 11 chose the code; the README wording is ruled (U-55)
- 2026-12-04T05:00:31Z status=wontfix-accepted owner=6-1-answer-the-next-expiring-lot-call-with-the-lot-or-the-reason by=cr note=reopen_if=DW-137's decision rewords the README 'accepts any date' bullet (then name both calendar ends), or a caller reports it
- 2026-12-13T10:52:16Z status=routed owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=owner note=Planner_audit_2026-12-13eword_52-lots.md:20_unless_21.3_ships_DW-137_first
- 2026-12-13T17:46:01Z status=routed owner=21-3-install-with-the-second-dataset-by-one-setting by=orchestrator note=21.3's_DW-137_fix_rewords_52-lots.md:20_and_states_the_date_range's_upper_end(meets_DW-138's_reopen_condition);closes_with_21.3,not_30.2
- 2026-12-13T19:22:31Z status=resolved-by:21-3-install-with-the-second-dataset-by-one-setting by=adjudication note=delivered_in_a15acb98_and_review_patches;pinned_by_story_tests(spec_Verification)
### DW-139: Each KPI read leaves a request and a reply message in the production's message tables, and nothing purges them
- source: spec-4-1-serve-kpi-tiles-and-task-check-marks-from-the-product-s-kpi.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: Product.KpiGate.OnProcessInput (SendRequestSync) persists a KpiReadRequest and a KpiReadReply on every GET /v1/kpis and /task-checks; no purge is set up; a restore (AD-12) or a new install clears them
- 2026-12-04T05:48:31Z status=wontfix-accepted owner=4-1-serve-kpi-tiles-and-task-check-marks-from-the-product-s-kpi by=cr note=reopen_if=Ens.MessageHeader rows for 'OcuDocket Kpi Reader' exceed 100000 on any instance between two restores

### DW-140: Flow/Gate.cls's doc says it holds the only senders outside the production; Product.KpiGate (U-54) is a second, read-only one
- source: spec-4-1-serve-kpi-tiles-and-task-check-marks-from-the-product-s-kpi.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: src/OcuDocket/Flow/Gate.cls doc lines 1-3; Flow/** is contended for Epic 4, so Story 4.1 cannot correct it (spec Design Notes, Known doc drift)
- 2026-12-04T05:48:34Z status=wontfix-accepted owner=4-1-serve-kpi-tiles-and-task-check-marks-from-the-product-s-kpi by=cr note=reopen_if=a story editing src/OcuDocket/Flow/Gate.cls reaches review with 'the only senders outside' still in its doc

### DW-144: The KPI changed look (.kpi-tile-changed and its fade keyframes) lives in web/src/app/kpi/, while DESIGN has decision-count-changed extend it
- source: spec-4-2-show-the-warehouse-kpis-as-tiles-with-their-definitions-one.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: DESIGN.md kpi-tile-changed token; decision-count-changed extends it (DESIGN line 981); the rule is in kpi-tile.component.css, so the decision-count story copies it or edits this folder
- 2026-12-04T08:19:48Z status=wontfix-accepted owner=4-2-show-the-warehouse-kpis-as-tiles-with-their-definitions-one by=cr note=reopen_if=the decision-count-changed story copies .kpi-tile-changed instead of moving the highlight fade to web/src/app/shell/

### DW-146: A task check view already open when the guide turns off stays open (contest words on screen with the guide hidden) until the guide frame closes it
- source: spec-4-3-open-a-task-check-from-the-four-ways-into-the-tasks-and-find.md | severity: med | fix-risk: low | footprint: web/src/app/guide/**,web/src/app/task-check/**
- evidence: implement stage residual risk; taskCheckRoute redirects only on navigation; AC 4.4 'the task checks are gone' when hidden
- 2026-12-04T09:18:40Z status=routed owner=4-4-follow-part-2-of-the-guide-hide-it-with-one-switch-and-reach by=harvest note=Story 4.4 owns the switch; close or redirect an open check view when the guide turns off
- 2026-12-04T09:42:43Z occurrence=4-3-open-a-task-check-from-the-four-ways-into-the-tasks-and-find
- 2026-12-04T11:34:31Z status=resolved-by:4-4-follow-part-2-of-the-guide-hide-it-with-one-switch-and-reach owner=4-4-follow-part-2-of-the-guide-hide-it-with-one-switch-and-reach by=cr note=Guide closes a guideOnly route via ScrollKeeper.toHome on switch-off; Vitest+gallery+stack spec test 3

### DW-152: A Part 1 step whose lower Part 1 step is only waiting becomes current, but an event for it is ignored until the waiting step is done (currentStep skips waiting steps; applyEvent requires every lower Part 1 step done)
- source: spec-4-4-follow-part-2-of-the-guide-hide-it-with-one-switch-and-reach.md | severity: med | fix-risk: low | footprint: web/src/app/guide/progress.ts
- evidence: web/src/app/guide/progress.ts:applyEvent vs currentStep; no waiting Part 1 guide file exists yet (Epic 19)
- 2026-12-04T11:01:17Z status=open owner=4-4-follow-part-2-of-the-guide-hide-it-with-one-switch-and-reach by=harvest note=in-story; for code review to patch or disposition
- 2026-12-04T11:34:31Z status=resolved-by:4-4-follow-part-2-of-the-guide-hide-it-with-one-switch-and-reach owner=4-4-follow-part-2-of-the-guide-hide-it-with-one-switch-and-reach by=cr note=waitingSteps holds Part 1 behind its first waiting step (EXPERIENCE nothing open); Vitest+mutation

### DW-164: With no expired lots the Expired level may have no member, so OcuExpiredUnits/OcuExpiredLots read no value and the expired tile throws internal, failing the whole GET /v1/kpis list (reachable after Remove expired stock, Epic 14)
- source: _bmad-output/implementation-artifacts/spec-8-1-show-expiring-and-expired-stock-as-kpis-over-ocudocket-s-own.md | severity: med | fix-risk: low | footprint: src/OcuDocket/Ops/ExpiredStockKpi.cls,src/OcuDocket/Ops/ExpiringStockKpi.cls
- evidence: unverified; probe: build the cube with as-of earlier than every expiry and read OcuExpiredUnits through KpiGate.Read
- 2026-12-04T14:52:03Z status=open owner=8-1-show-expiring-and-expired-stock-as-kpis-over-ocudocket-s-own by=harvest note=in-story; for 8.1 code review to probe and patch (zero expired must read 0 lots 0 units)
- 2026-12-04T15:39:34Z status=dropped by=adjudication note=invalid:measured_not_reproduced_on_3_throwaway_stacks(as-of_2026-11-01_and_2029-01-01);reader_answers_0_for_empty_member;pinned_by_InventoryTest.TestWithNoExpiredLotsAndWithNoLotsExpiringBothTilesStillAnswer;CR_refuted_from_code

### DW-168: The 2 s pause between BuildCubes.Build lock retries is not pinned: every retry test passes pause 0, and a hermetic elapsed-time check would need a clock read that AD-3 and ci/clock.py allow only in Core.Clock
- source: spec-8-1-show-expiring-and-expired-stock-as-kpis-over-ocudocket-s-own.md | severity: low | fix-risk: low | footprint: in-story
- evidence: InventoryTest.TestABuildLockedByTheProductIsTriedAgain passes pause 0 in all three calls; mutation Hang 0 in BuildCubes.Build stays green (verification-gap)
- 2026-12-04T15:35:08Z status=wontfix-accepted owner=8-1-show-expiring-and-expired-stock-as-kpis-over-ocudocket-s-own by=cr note=reopen_if=an install or tier 2 log shows BuildCubes failed on 20005 with its tries under Pause s apart, or a test clock seam for elapsed time exists

### DW-169: Check (b) in InventoryTest runs only where expected/<dataset>/<as-of>/ has a step-1-engine file, and a differing figure of an owner sorted before step-1-engine ends the comparison (a false red, never a false green)
- source: spec-8-1-show-expiring-and-expired-stock-as-kpis-over-ocudocket-s-own.md | severity: low | fix-risk: med | footprint: in-story
- evidence: InventoryTest.Worked takes the engine figures from ocudocket_io.expected:compare_steps, which lists a figure only when engine and file agree (spec Design Note 16)
- 2026-12-04T15:35:08Z status=by-design owner=8-1-show-expiring-and-expired-stock-as-kpis-over-ocudocket-s-own by=cr note=Design Note 16 chose the install's own comparison; reopen via a spec amendment if check (b) must run on dates without a reference file

### DW-177: figures() raises KeyError when a dataset lacks the SalesOrder, SalesOrderLine or SalesShipmentLine tables, stopping every step 1 figure for that dataset (second dataset, Epic 21, unverified)
- source: _bmad-output/implementation-artifacts/spec-8-2-show-late-sales-orders-revenue-by-basket-and-overdue-shipmen.md | severity: med | fix-risk: low | footprint: python/ocudocket/engine/figures.py
- evidence: figures.py _sales_figures reads the three tables via sales.py with no guard; supplied dataset has them
- 2026-12-04T16:48:22Z status=open owner=8-2-show-late-sales-orders-revenue-by-basket-and-overdue-shipmen by=harvest note=in-story; 8.2 code review to judge (guard vs route to Epic 21 generator story)
- 2026-12-04T17:17:00Z status=routed owner=21-1-generate-a-whole-dataset-from-a-seed-and-a-snapshot-date by=cr note=kept an error: stock/deliveries index tables unguarded too; 21.1 AC (16 main files, rules core reads with no error) covers it
- 2026-12-06T00:02:25Z occurrence=9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s by=cr note=need.py reads SC_Data.DemandPlan and SC_Data.BOM by key: a manifest without them (ipm.sh nobom, 2a on) KeyErrors
- 2026-12-13T14:01:00Z status=resolved-by:21-1-generate-a-whole-dataset-from-a-seed-and-a-snapshot-date by=adjudication note=generated_dataset_always_writes_SalesOrder,SalesOrderLine,SalesShipmentLine;test_generator_layout_and_rules-core_tests_run_figures()_over_it(python/tests/test_generator.py)

### DW-178: The revenue Definition's basket lines (joined by line feeds) run together into one paragraph on screen: kpi-definition renders counted with default white-space
- source: spec-8-2-show-late-sales-orders-revenue-by-basket-and-overdue-shipmen.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: RevenueByBasketKpi.Answer joins lines with $Char(10); web/src/app/kpi/kpi-definition.component.html dd has no white-space: pre-line; no browser case checks it
- 2026-12-04T17:17:00Z status=routed owner=8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=cr note=fix in web (pre-line on the dd, Epic 4 file: footprint ext.) or in catalog punctuation; pin in 8.4's browser test
- 2026-12-05T17:01:29Z status=resolved-by:8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=adjudication note=kpi-definition.component.css_keeps_line_breaks;kpi.spec.ts_and_Chromium_line_count

### DW-179: Revenue by basket CheckRows keys the basket rows by Slug(product name) while expected/ keys them by lowercase product uid, so task check 4 finds no basket figure once Task is set
- source: spec-8-2-show-late-sales-orders-revenue-by-basket-and-overdue-shipmen.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: KpiDeclaration.CheckRows builds <ExpectedFigure>.<Slug(label)>; Basket members are product names; step-1-engine.json has sales.revenue.ordered.prod001..008
- 2026-12-04T17:17:00Z status=routed owner=8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=cr note=8.4 sets Task: override CheckRows (name->uid via SC_Data.Product) or show the total row only, as its AC lists $361,968.39 alone
- 2026-12-05T17:01:29Z status=resolved-by:8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=adjudication note=task_check_4_shows_the_revenue_total_only(no_basket_rows,UX_mockup);TaskFourTest

### DW-180: The other reading of late sales orders (113) has no figure in expected/, so Story 8.4's README cannot state it behind an expected marker; test_engine_sales states it as a literal
- source: spec-8-2-show-late-sales-orders-revenue-by-basket-and-overdue-shipmen.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: ci/readme.py ties README numbers to expected/ figures; 113 exists only in python/tests/test_engine_sales.py; adding an engine figure touches the contended python/ocudocket/engine/figures.py
- 2026-12-04T17:17:00Z status=routed owner=8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=cr note=8.4 plan: ask for a ruling to add e.g. sales.late-orders.on-or-before to figures.py and both files; then drop the 113 literal
- 2026-12-05T14:39:41Z status=routed owner=8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=spec_gate note=orchestrator_ruling_2026-12-05_option_a:add_figure_sales.late-orders.on-or-before_in_figures.py(one_added_entry_only),regenerate_expected,README_marker,test_engine_sales_reads_the_figure
- 2026-12-05T17:01:29Z status=resolved-by:8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=adjudication note=figures.py_one_added_entry_sales.late-orders.on-or-before(113/149);README_part_58_behind_marker;test_engine_sales_reads_the_figure;warehouse-readme.test.sh_red_on_112

### DW-184: A failed Superset image build (no Docker Hub or PyPI access) fails the single docker compose up -d, so the whole install stops before the instance starts
- source: _bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: med | fix-risk: med | footprint: install.sh,superset/Dockerfile
- evidence: install.sh runs one up -d over both services under profile bi
- 2026-12-04T19:40:36Z status=open owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=harvest note=in-story; 8.5 code review
- 2026-12-04T22:25:27Z status=resolved-by:8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=cr note=install.sh starts iris alone, then superset; RUN false probe: OcuDocket healthy, exit 1 after its lines

### DW-185: The iris service's env_file also passes SUPERSET_SECRET_KEY and SUPERSET_ADMIN_PASSWORD into the instance container's environment, where nothing reads them
- source: _bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: med | fix-risk: low | footprint: docker-compose.yml,install.sh
- evidence: env_file shared by both services
- 2026-12-04T19:40:36Z status=open owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=harvest note=in-story security posture; 8.5 code review
- 2026-12-04T22:25:28Z status=escalated owner=burndown by=cr note=spec keeps iris unchanged; secret handling (veto). Rec: blank the two names in iris environment:, or accept
- 2026-12-05T22:47:34Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=unattended note=pass_Superset_secret_key_and_admin_password_to_the_Superset_service_only,never_the_instance
- 2026-12-06T23:26:25Z status=resolved-by:18-10-serve-the-superset-report-read-only-on-the-demo by=adjudication note=docker-compose.yml_blanks_SUPERSET_SECRET_KEY_and_SUPERSET_ADMIN_PASSWORD_for_the_iris_service;demo-superset_tier-1_compose_case
- 2026-12-08T15:26:47Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=orchestrator note=held_BI_stretch(owner_2026-12-08:Tableau_route,stretch_scheduled_last);Superset_stays_a_product_feature;not_built_in_18.9;revisit_when_the_stretch_starts
- 2026-12-12T22:12:02Z status=decision-pending owner=burndown by=burndown note=held_BI_stretch(owner_2026-12-08:no_Superset_work_in_Epic_18;Superset_on_the_demo_stays_as_built);Epic_18_has_no_later_story_to_own_it;decide_at_the_decision_sheet:a_later_story_builds_it,or_close_it
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=reopen_if=Superset_BI_work_resumes(owner:_no_Superset_work;_Tableau_is_the_stretch)

### DW-186: BiReaderRole.Apply only adds grants: a table removed from Tables, or a broader grant added by hand, stays in force on a re-install
- source: _bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: med | fix-risk: low | footprint: src/OcuDocket/Ops/BiReaderRole.cls
- evidence: Apply has no revoke path
- 2026-12-04T19:40:36Z status=open owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=harvest note=in-story; 8.5 code review
- 2026-12-04T22:25:28Z status=wontfix-theoretical owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=cr note=real only if a release drops a table from Tables on an instance upgraded in place (IPM, stack reload)

### DW-187: Time-range filters on a datetime column are unproven for the IRIS engine spec (no convert_dttm/epoch_to_dttm; --bi case sends filters: [])
- source: _bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: med | fix-risk: low | footprint: superset/ocudocket_superset/__init__.py,ci/install-tier/bi.sh
- evidence: unverified; the 8.6 report's filters need it
- 2026-12-04T19:40:36Z status=routed owner=8-6-build-the-interactive-supplier-report-as-code-opened-on-a-fr by=harvest note=in-epic: Story 8.6 proves or adds it with its native filter
- 2026-12-05T20:44:30Z status=resolved-by:8-6-build-the-interactive-supplier-report-as-code-opened-on-a-fr by=adjudication note=bi.sh_DW-187_rows:one-day_TEMPORAL_RANGE_on_delivered_and_actualShipDate_equal_the_instance_counts;red_under_a_convert_dttm_day_shift

### DW-188: Turning Superset on after a plain first install (COMPOSE_PROFILES=bi, run ./install.sh again) may leave ocudocket_bi uncreated, so the SCO data connection fails
- source: _bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: med | fix-risk: med | footprint: install.sh,src/OcuDocket/Ops/BiReaderRole.cls
- evidence: unverified; account is created by the installer only when OCUDOCKET_BI_PASSWORD is set at install
- 2026-12-04T19:40:36Z status=open owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=harvest note=in-story; 8.5 code review
- 2026-12-04T22:25:28Z status=decision-pending owner=burndown by=cr note=confirmed; same cause: secrets made over kept volumes. Product call: refuse with a line, or first install only
- 2026-12-05T22:47:34Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=unattended note=create_ocudocket_bi_when_Superset_is_first_enabled_on_an_existing_install,or_refuse_with_a_plain_line
- 2026-12-06T15:17:47Z owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=spec_gate note=install.sh_contended_with_Epic_7;orchestrator_ruling_2026-12-06;ask_again_if_Epic_7_unmerged_when_18.9_plans
- 2026-12-08T15:26:47Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=orchestrator note=held_BI_stretch(owner_2026-12-08:Tableau_route,stretch_scheduled_last);Superset_stays_a_product_feature;not_built_in_18.9;revisit_when_the_stretch_starts
- 2026-12-12T22:12:02Z status=decision-pending owner=burndown by=burndown note=held_BI_stretch(owner_2026-12-08:no_Superset_work_in_Epic_18;Superset_on_the_demo_stays_as_built);Epic_18_has_no_later_story_to_own_it;decide_at_the_decision_sheet:a_later_story_builds_it,or_close_it
- 2026-12-10T07:43:44Z occurrence=31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=reopen_if=Superset_BI_work_resumes(owner:_no_Superset_work;_Tableau_is_the_stretch)

### DW-189: BiReaderRoleTest's account tests skip silently when an ocudocket_bi already exists (crashed earlier run, or a stack carrying the real password)
- source: _bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: low | fix-risk: low | footprint: src/OcuDocket/Test/Ops/BiReaderRoleTest.cls
- evidence: skip path has no visible marker
- 2026-12-04T19:40:36Z status=open owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=harvest note=in-story LOW; 8.5 code review fixes or closes with a probe
- 2026-12-04T22:25:28Z status=wontfix-accepted owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=cr note=reopen_if=BiReaderRoleTest ends status 2 in a ci/tier.sh 2 run on a stack whose env holds OCUDOCKET_BI_PASSWORD

### DW-190: Story 18.10's DemoSetting.Secure must exempt ocudocket_bi, or it randomizes the read-only account's password and the demo's Superset connection fails
- source: _bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: med | fix-risk: low | footprint: out-of-footprint (demo/**, Epic 18)
- evidence: 8.5 implement note; DemoSetting.Secure randomizes account passwords
- 2026-12-04T19:40:36Z status=routed owner=burndown by=harvest note=for Story 18.10 (key not in this worktree's tracker yet); re-own at the burn-down gate after integrate-forward
- 2026-12-04T22:25:28Z occurrence=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data
- 2026-12-05T21:13:46Z owner=18-10-serve-the-superset-report-read-only-on-the-demo by=burndown note=overflow:the_fix_lives_in_Story_18.10's_DemoSetting.Secure(demo/**,Epic_18);exempt_ocudocket_bi_from_the_password_randomizing
- 2026-12-06T23:26:25Z status=resolved-by:18-10-serve-the-superset-report-read-only-on-the-demo by=adjudication note=DemoSetting.Covered_leaves_ocudocket_bi_out_of_the_password_randomizing;DemoSettingTest_cases(tier_2_on_a_throwaway_stack)
- 2026-12-08T15:26:47Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=orchestrator note=held_BI_stretch(owner_2026-12-08:Tableau_route,stretch_scheduled_last);Superset_stays_a_product_feature;not_built_in_18.9;revisit_when_the_stretch_starts
- 2026-12-12T22:12:02Z status=decision-pending owner=burndown by=burndown note=held_BI_stretch(owner_2026-12-08:no_Superset_work_in_Epic_18;Superset_on_the_demo_stays_as_built);Epic_18_has_no_later_story_to_own_it;decide_at_the_decision_sheet:a_later_story_builds_it,or_close_it
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=reopen_if=Superset_BI_work_resumes(owner:_no_Superset_work;_Tableau_is_the_stretch)

### DW-191: Story 8.6 must build SQL (virtual) datasets: a physical dataset reads dictionary classes that ocudocket_bi may not read
- source: _bmad-output/implementation-artifacts/spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: med | fix-risk: low | footprint: superset/**
- evidence: 8.5 implement measurement
- 2026-12-04T19:40:36Z status=routed owner=8-6-build-the-interactive-supplier-report-as-code-opened-on-a-fr by=harvest note=in-epic seam for 8.6
- 2026-12-05T20:44:30Z status=resolved-by:8-6-build-the-interactive-supplier-report-as-code-opened-on-a-fr by=adjudication note=the_report's_only_dataset_is_SQL(virtual)_on_SCO_data;superset-report.test.sh_pins_non-empty_sql_and_the_connection_UUID(red_under_a_UUID_change)

### DW-195: Story 8.5 edits ci/seams.txt (the stack usage line gains --bi), which the Conventions row Test tiers and seams leaves to a contract story
- source: spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: ci/seams.txt stack line changed with ci/stack.sh usage; C-2 (U-71) amended the Stacks row with up --bi, not the seams row
- 2026-12-04T22:25:40Z status=escalated owner=burndown by=cr note=orchestrator to ratify the stack seam line under C-2/U-71, or amend the Test tiers and seams row
- 2026-12-05T22:47:34Z status=by-design by=unattended note=ci/seams.txt_--bi_line_ratified_under_U-71

### DW-196: A first install refused after declarations leaves ocudocket_bi (made from OCUDOCKET_BI_PASSWORD); RemainsMessage names only the service account
- source: spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: Installer.Install removes the service and demo accounts on a refused first install, not ocudocket_bi; Installer.cls is outside 8.5
- 2026-12-04T22:25:40Z status=wontfix-accepted owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=cr note=reopen_if=a --stops case or RemainsMessage must list the accounts a refused first install leaves

### DW-197: install.sh's Superset wait loop repeats the poll skeleton of the instance's wait loop (Rule 2)
- source: spec-8-5-run-superset-in-the-docker-install-connected-to-the-sco-data.md | severity: low | fix-risk: med | footprint: in-story
- evidence: install.sh: the Superset wait and the iris wait share healthy, down-limit and ceiling handling; iris adds the failure marker and checks
- 2026-12-04T22:25:40Z status=wontfix-accepted owner=8-5-run-superset-in-the-docker-install-connected-to-the-sco-data by=cr note=reopen_if=a third service wait joins install.sh, or a fix lands in one of the two wait loops and not the other

### DW-153: The task-level match rule is written twice (python marks.py task_matches, True when nothing is compared; web check-summary.ts, False) and the server's value is dropped
- source: epic-4-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Epic 4 retro F-6: marks.py L44-L55 vs web/src/app/task-check/check-summary.ts L14; Api.Marks reads only marked.marks
- 2026-12-04T13:23:53Z status=wontfix-accepted owner=5-0-epic-4-deferred-cleanup by=x0 note=reopen_if=the contract gains a task-level match field or a screen reads one from the server, or a finish line disagrees with a task check's rows

### DW-154: Two mark cases come out wrong or uncompared: an applied action with no README answer is marked changed, and a README member answer with no member today is never compared
- source: epic-4-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Epic 4 retro F-7: probe mark_rows([{now:52.6,expected:None}],True,True) gives changed; KpiDeclaration.CheckRows builds rows from today's members only
- 2026-12-04T13:23:53Z status=wontfix-accepted owner=5-0-epic-4-deferred-cleanup by=x0 note=reopen_if=a dataset or expected file with a member or value the cube lacks ships (second dataset, Epic 21), or a task check shows a changed mark beside an empty README cell

### DW-155: Four seams for later views are narrower than they look: single-value KPI_TILE_PARTS and KPI_CHANGED tokens, guideOnly read on the leaf route only, Guide.report without untracked, an exact-text already-on-view compare
- source: epic-4-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Epic 4 retro F-9: kpi/kpi-hooks.ts L10-L22, guide-state.ts L149-L155 and L177-L181, guide-strip.component.ts L71
- 2026-12-04T13:23:53Z status=wontfix-accepted owner=5-0-epic-4-deferred-cleanup by=x0 note=reopen_if=Story 7.4 or Epic 11 needs a second provider of KPI_TILE_PARTS or KPI_CHANGED, or a nested check route stays open with the guide off

### DW-156: The KPI read path has no cache and reads each KPI in turn behind a two-job reader with a 30 s gate wait (inference: fast with test KPIs, unmeasured with the real ones)
- source: epic-4-retro-2026-12-04.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: Epic 4 retro F-10: Product/Kpis.cls L67-L81, KpiGate.cls, Ops/KpiReaderItem.cls pool 2; one GET with test KPIs 0.06 s (spec-4-1 Addendum)
- 2026-12-04T13:23:53Z status=wontfix-accepted owner=5-0-epic-4-deferred-cleanup by=x0 note=reopen_if=one GET /v1/kpis with the real KPIs (Epics 5 and 8) takes more than 2 s on a stack, or a tile shows a failure notice from a gate timeout

### DW-157: Rough edges: an empty-grid progress line flash with step 1 on and no KPI, a finish that always points to Other views, a no-value member row in figure style, a share that rounds non-count raw values before dividing
- source: epic-4-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Epic 4 retro F-11: kpi-grid.component.html L1, guide-state.ts L120, kpi-tile.component.html L8 vs L23-L24, KpiDeclaration.cls L206-L208
- 2026-12-04T13:23:53Z status=wontfix-accepted owner=5-0-epic-4-deferred-cleanup by=x0 note=reopen_if=a share KPI over a non-count measure is declared, or a smoke shows the empty-grid line or a no-value row in figure style

### DW-158: Story 4.1's tests assume no other Step 1 KPI declaration is loaded; a real declaration turns KpiAreaTest or ci/tier2/kpis.test.sh red on the id list
- source: epic-4-retro-2026-12-04.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Epic 4 retro F-12: spec-4-1 Review Triage Log wontfix-accepted reopen_if a real Step 1 KpiDeclaration subclass is merged; never filed
- 2026-12-04T13:23:53Z status=routed owner=5-1-count-each-supplier-s-on-time-deliveries-in-a-kpi-over-ocudo by=x0 note=Story 5.1 adds the first real KPI declaration: keep KpiAreaTest and kpis.test.sh green with it loaded (tests filter to their own test declarations or count the real one)
- 2026-12-04T16:44:17Z status=resolved-by:5-1-count-each-supplier-s-on-time-deliveries-in-a-kpi-over-ocudo by=adjudication note=KpiFixture.Declared() applies the real cube and KPI declarations and builds their cubes; KpiAreaTest 18/18, KpisTest 11/11, StepOneAreasTest 6/6, StepOneDeclarationsTest 8/8, kpis.test.sh and step-one.test.sh 0 fails on fresh stacks o51 and r51 with OnTimeKpi loaded (build 851a9e8 + review patches)

### DW-160: A well formed guide step with a task and no opens counts in the finish's task-checks line but is not one of the four ways
- source: spec-5-0-epic-4-deferred-cleanup.md | severity: low | fix-risk: med | footprint: in-story
- evidence: checksLine (web/src/app/guide/progress.ts) counts strip steps with a numeric task; taskSteps also needs opens; raised by three review layers of 5-0
- 2026-12-04T14:35:10Z status=by-design owner=5-0-epic-4-deferred-cleanup by=cr note=spec matrix row Task without opens and Never list keep its meaning; a lane step is a way only with opens; reopen via X.0 decision

### DW-171: The product's KPI definitions label both on-time raw counts 'On-time share by supplier' and describe OcuOnTimeDelivered by the on-time cutoff rule
- source: spec-5-1-count-each-supplier-s-on-time-deliveries-in-a-kpi-over-ocudo.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: KpiDeclaration.Definition labels every definition with .name and Apply gives the total .against; OcuOnTimeDelivered counts every delivered shipment
- 2026-12-04T16:35:48Z status=escalated owner=burndown by=cr note=decision sheet: a total label/description in KpiDeclaration (Epic 4; every KPI declaration) or accept; Story 8.3 reuses both
- 2026-12-05T11:11:17Z status=wontfix-accepted by=unattended note=reopen_if=a_reader_or_the_MCP_server_shows_the_raw_KPI_definitions;label_per_total_would_change_every_KPI_declaration
- 2026-12-06T03:26:23Z occurrence=E5_finding_11_and_E8_finding_10 by=x0 note=a_delivered_shipment_with_no_requested_date_counts_as_late_and_the_README_and_definition_do_not_say_so;public_text;stays_wontfix-accepted_with_DW-171's_probe
- 2026-12-06T03:25:13Z status=routed owner=16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=merge_gate note=U-83_reopened:optional_per-total_label_on_KPI_declaration_default_unchanged;only_on-time_raw_counts_change;low_priority_before_release
- 2026-12-08T08:07:30Z status=resolved-by:16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=adjudication note=Ops/OnTimeKpi.cls+Text/OnTime.cls_per-KPI_labels;OnTimeTest_label_test_red_under_mutation

### DW-172: AC2's lower-grid-place order checks compare nothing while OcuOnTime is the only real KPI declaration
- source: spec-5-1-count-each-supplier-s-on-time-deliveries-in-a-kpi-over-ocudo.md | severity: low | fix-risk: low | footprint: in-story
- evidence: OnTimeTest L224 loop and on-time.test.sh L106 compare no other declaration: the fixture's places are 10-30, no real one is below 5
- 2026-12-04T16:35:48Z status=wontfix-accepted owner=5-1-count-each-supplier-s-on-time-deliveries-in-a-kpi-over-ocudo by=cr note=reopen_if=a stack with a GridPlace<5 declaration loaded runs OnTimeTest with no 'comes before the on-time KPI' assertion

### DW-173: Epic 4's default CheckRows gives OnTimeKpi the keys on-time and on-time.<name slug>, which step-1-engine.json does not hold
- source: spec-5-1-count-each-supplier-s-on-time-deliveries-in-a-kpi-over-ocudo.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: CheckRows builds expectedKey from ExpectedFigure and the member label's slug; the engine file holds on-time.sup-000N.delivered|on-time|share
- 2026-12-04T16:35:48Z status=by-design owner=5-1-count-each-supplier-s-on-time-deliveries-in-a-kpi-over-ocudo by=cr note=harmless while Task is empty; Story 5.2 overrides CheckRows (spec Consumed-by)
- 2026-12-05T10:04:16Z status=resolved-by:5-2-check-task-1-against-the-readme-from-guide-step-5 by=adjudication note=OnTimeKpi_overrides_CheckRows+ExpectedOf;rows_keyed_on-time.<uid>.delivered|on-time|share;OnTimeCheckTest,OnTimeCheckQaTest
### DW-165: Two lanes running the README-install cases of ci/install-tier at once tear down each other's container: the compose project is named after the tree folder (tree, tree-custom) and the host port 52774 is pinned
- source: integrate-forward-epic-3-2026-12-04 | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Epic 3 --down smoke 2026-12-04T14:4x: tree-iris-1 killed and destroyed mid-check while another lane ran tree-custom-iris-1; 63 FAIL (status 000) after the install passed; a re-run from a folder named e3tree is the workaround
- 2026-12-04T14:53:17Z status=routed owner=burndown by=integrate note=name the project after the lane (as ci/stack.sh does, AD-23) or after a unique folder; until then a parallel lead builds its smoke tree in a uniquely named folder
- 2026-12-05T04:43:45Z owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=burndown note=overflow(2_story-closable_entries,under_cap_8,no_repeats):Story_7.2_is_the_next_story_that_leans_on_install-tier_and_tier3_stacks_with_the_issue_flow;fix:name_the_README-install_case_folders/compose_projects_uniquely_and_unpin_host_port_52774
- 2026-12-05T12:30:34Z owner=7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install by=gap_fill note=re-owned_from_7.2_to_the_gap-fill_story(U-85_wait)
- 2026-12-05T13:49:18Z status=resolved-by:7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install by=adjudication note=532b1a5_plus_cr_patches;hermetic_rows_in_ci/tests_with_mutation_lines

### DW-174: A record confirmed before its issueUid is recorded gets an issue but never issueUid or listedAt: reconcile step 3 reads open records only
- source: spec-3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Reconcile.StartAnalyses reads open records (AD-7 contract); only listed records are confirmed, so it needs a confirm before the first reconcile or a failed issueUid write
- 2026-12-04T16:39:44Z status=wontfix-accepted owner=3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i by=harvest note=reopen_if=SELECT COUNT(*) of confirmed head rows with an empty issueUid is above 0 on any stack

### DW-175: An analysis that ends in a status other than completed leaves its record unlisted and never analyzed again; IssueOf can bind a product-closed issue to a reopened record
- source: spec-3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Product.Issues.AnalysisEnded accepts only completed; IssueOf takes the newest issue whatever its status; the failure path (120 s, closeissue) is Story 3.3's
- 2026-12-04T16:39:44Z status=routed owner=3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=harvest note=Story 3.3's failed path covers a failed analysis and a closed issue
- 2026-12-04T17:38:58Z occurrence=3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i by=cr note=IssueOf picks the newest issue with ORDER BY %ID; AD-13 bars a row-ID dependence, so 3.3 chooses among issues by status
- 2026-12-05T02:18:52Z status=resolved-by:3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=adjudication note=FailRecords_fails_a_record_whose_analysis_ended_failed/terminated_or_whose_issue_is_spent(FailTest_DW-175_method,QA/CR_mutations);IssueOf_status_then_lowest_uid_no_%ID(IssueKpiTest,issue-calls.test.sh_rule_e_and_tie-break_mutant)

### DW-176: The installer's UpdateProduction call has no test that goes red when it is dropped, and OcuDocket Analysis's refusals (not a head object, issue or record unreadable) are untested
- source: spec-3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: a fresh install's item start already updates the production, so only a repeat install with a changed interval shows the call; Product/Analysis.cls refusal paths unreached by the product flow
- 2026-12-04T16:39:44Z status=routed owner=3-6-queue-a-reconcile-until-every-open-warning-is-listed-and-rep by=harvest note=Story 3.6's install case is where a repeat install can pin UpdateProduction
- 2026-12-04T17:41:15Z status=routed owner=3-6-queue-a-reconcile-until-every-open-warning-is-listed-and-rep by=adjudication note=residual: UpdateProduction now pinned (AfterInstallTest TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise, default.sh STEP) and the not-a-head-object refusal by ReconcileTest (Story 3.2 QA); still untested: OcuDocket Analysis refusing an unreadable issue or record
- 2026-12-04T22:26:23Z status=resolved-by:3-6-queue-a-reconcile-until-every-open-warning-is-listed-and-rep by=adjudication note=record-unreadable_refusal_pinned_by_Tier3.Flow.ReconcileTest.TestAnIssueWhoseRecordCannotBeReadIsRefusedByTheAnalysis(QA_mutation:_Analysis_record_guard_removed_went_red);UpdateProduction_and_not-a-head-object_pinned_in_3.2;issue-unreadable_half_unreachable(re-keying_an_issue_mid-analysis_orphans_it,platform_lead_2026-12-04),declined_in_spec

### DW-181: A reconcile that fails after it wrote a listedAt never moves the state version for that listing
- source: spec-3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Changes.Handle sets changed 0 on any outcome but applied; the reconcile keeps writes made before its first error; the next reconcile skips the listed record (changed 0), so readers keyed on the version miss the listing
- 2026-12-04T17:38:58Z status=routed owner=3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=cr note=3.3 reworks the reconcile's failure path; decide whether a failed command that wrote what a reader sees moves the version
- 2026-12-05T02:18:52Z status=resolved-by:3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=adjudication note=Command.KeepsWrites_on_Reconcile_and_Recompute;Changes.Handle_moves_the_version_for_a_failed_command_that_kept_writes(ChangesTest_x2,FailTest_real_reconcile_fail-after-write,RecomputeTest;mutation_Reconcile.KeepsWrites_0_red)

### DW-182: The spine does not name the analysis process's write of its own analysis record, and its package table puts the analysis process in Flow
- source: spec-3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Product.Analysis saves SC.Core.Data.Internal.IssueAnalysis (spec-required, spike-proven, AD-15 512-char text); AD-8's exceptions name only the loader; spine package table says Flow, AD-1 needs Product
- 2026-12-04T17:38:58Z status=decision-pending owner=burndown by=cr note=spine amendment (veto window): name the custom analysis process in AD-8's exceptions and move it to Product in the package table
- 2026-12-05T05:59:33Z status=decision-pending owner=burndown by=unattended note=inbox=U-76
- 2026-12-05T08:45:46Z status=resolved-by:3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i by=owner note=U-76_(a)_AD-8_exception_and_package_table_amended

### DW-183: ReconcileTest's not-a-head-object test can race the product's minute task in the window between Raise and Analyze
- source: spec-3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i.md | severity: low | fix-risk: med | footprint: in-story
- evidence: AnalyzeAllNewIssues starts an analysis for a new issue; if it runs in the ~0.1 s between the test's Raise and its Analyze, the test's 'which has no analysis' or 'the product starts the analysis' assertion fails
- 2026-12-04T17:38:58Z status=wontfix-accepted owner=3-2-raise-a-warning-s-issue-through-the-product-s-kpi-and-list-i by=cr note=reopen_if=TestAnIssueOfAnImpactedTypeThatIsNoHeadObjectIsRefusedByTheAnalysis fails at 'which has no analysis' or 'the product starts the analysis' in any run

### DW-192: ci/stack.sh up prints nothing when an install passes on its second attempt, so a first-attempt install failure passes every check that installs through it (listed-install.test.sh, the tier stacks)
- source: spec-3-6-queue-a-reconcile-until-every-open-warning-is-listed-and-rep.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: ci/stack.sh L458-483 reruns a failed install on a new volume and prints only project/dir/port/url on success; a time bound in the script cannot tell one install from two, because up may wait up to OCD_STACK_WAIT (300 s) for a place under the cap
- 2026-12-04T22:14:38Z status=routed owner=burndown by=cr note=fix: up prints attempt=; listed-install.test.sh asserts attempt=1
- 2026-12-05T04:43:45Z owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=burndown note=overflow:Story_7.2_installs_through_ci/stack.sh_for_its_tier3_issue_test;fix:stack.sh_up_prints_attempt=N_and_listed-install.test.sh_asserts_attempt=1
- 2026-12-05T12:30:34Z owner=7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install by=gap_fill note=re-owned_from_7.2_to_the_gap-fill_story(U-85_wait)
- 2026-12-05T13:49:19Z status=resolved-by:7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install by=adjudication note=532b1a5_plus_cr_patches;hermetic_rows_in_ci/tests_with_mutation_lines

### DW-193: The tier3 job cap of 22 min rests on the Mac's ci/tier.sh 3 --from time (2.7 min), not on the hosted job's minutes that Story 3.5's rule uses (setup, npm ci, image pull and the release-tree build left out)
- source: spec-3-6-queue-a-reconcile-until-every-open-warning-is-listed-and-rep.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Task 14 prescribed the local minutes; tier2's hosted job runs about 1.4 min over its tier_seconds, which alone gives 23 by the rule; with tier2's hosted-to-Mac ratio about 26 to 27 (inference)
- 2026-12-04T22:14:38Z status=wontfix-accepted owner=3-6-queue-a-reconcile-until-every-open-warning-is-listed-and-rep by=cr note=reopen_if=the first hosted tier3 job with listed-install runs over 11.5 min, or a tier3 job is cancelled at 22 min
- 2026-12-05T05:58:08Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=burndown note=reopen_if_fired:hosted_tier3_12.6_min_in_run_47484685325(ci-check/epic3-run-1,9b0a38b)_over_11.5;cap_is_now_29(Story_3.3),so_no_job_was_cancelled;recheck_the_cap_by_Story_3.5's_rule_with_hosted_minutes_when_7.2_adds_tier3_tests
- 2026-12-05T12:30:34Z owner=7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install by=gap_fill note=re-owned_from_7.2_to_the_gap-fill_story(U-85_wait)
- 2026-12-05T13:49:19Z status=resolved-by:7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install by=adjudication note=532b1a5_plus_cr_patches;hermetic_rows_in_ci/tests_with_mutation_lines

### DW-194: The STEP-line awk program of ci/install-tier/default.sh L72 is copied into ci/tier3/listed-install.test.sh with only the spec's pointer as its reason (Rule 2)
- source: spec-3-6-queue-a-reconcile-until-every-open-warning-is-listed-and-rep.md | severity: low | fix-risk: low | footprint: in-story
- evidence: both scripts hold the same alternation changes|analysis|reconciler|production|install-commands|listed; a label added to one and not the other narrows that script's check without a red
- 2026-12-04T22:14:38Z status=wontfix-accepted owner=3-6-queue-a-reconcile-until-every-open-warning-is-listed-and-rep by=cr note=reopen_if=a STEP label is in one of the two alternations and not the other

### DW-198: The issue of a record failed while its analysis still runs is closed only by a later reconcile, and nothing sends one (the timer counts only open unlisted records)
- source: spec-3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t.md | severity: med | fix-risk: low | footprint: in-story
- evidence: closeissue answers 500 while an analysis runs, so Reconcile.Closable leaves it open; Reconciler.Pending counts only open unlisted records, so the timer stops once the record is failed
- 2026-12-05T00:54:56Z status=open owner=3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=harvest note=fix: Pending also counts a failed(product) or withdrawn record whose issue is not closed
- 2026-12-05T02:15:11Z status=resolved-by:3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=cr note=Reconcile.CloseDue: Pending counts an open settled issue to close; FailTest due-close test; mutation red

### DW-199: A close the product refuses for a reason other than already closed (for example an issue in workflow action error) stops step 1 of every later reconcile
- source: spec-3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t.md | severity: med | fix-risk: low | footprint: in-story
- evidence: CloseOne forgives only an issue that reads closed afterwards; the first error stops the run before the cube build, Raise and listing; the refusal for workflow action error is unmeasured
- 2026-12-05T00:54:56Z status=open owner=3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=harvest note=measure on a stack; one bad issue must not block every reconcile
- 2026-12-05T02:15:11Z status=resolved-by:3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=cr note=step 1 logs a refused close as a warning and goes on; FailTest workflow test reconciles again; mutation red

### DW-200: No test makes the real Reconcile fail after a write, or exercises StartAnalyses skipping a spent issue or CloseIssues finding an issue through IssueOf for a record with an empty issueUid
- source: spec-3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t.md | severity: low | fix-risk: low | footprint: in-story
- evidence: ChangesTest pins the version rule with a synthetic command; WithdrawTest and FailTest run the three Reconcile paths only in their normal order
- 2026-12-05T00:54:56Z status=open owner=3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=harvest note=QA: pin or close with a reason
- 2026-12-05T02:15:11Z status=resolved-by:3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=cr note=QA pinned all three paths (FailTest x2, WithdrawTest); each mutation observed red

### DW-201: IsFailing would fail a decision that waits on its workflow task for 120 s unlisted (AnalysisEnded accepts only completed)
- source: spec-3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t.md | severity: low | fix-risk: low | footprint: in-story
- evidence: IsFailing quits 0 only for a listed record or an ended analysis; an analysis in the status workflow is neither; a warning never waits (AD-19)
- 2026-12-05T02:15:11Z status=wontfix-theoretical owner=3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=cr note=real when a decision kind is declared: its story lists a waiting decision (AD-7), so AnalysisEnded must accept it
- 2026-12-05T02:18:52Z status=routed owner=9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and by=adjudication note=real_once_a_decision_kind_is_declared(9.2_declares_OcuCandidate):Reconcile.IsFailing/AnalysisEnded_must_accept_a_decision_waiting_on_its_workflow_task_or_it_fails_after_120s_unlisted
- 2026-12-05T09:08:36Z status=routed owner=9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i by=spec_gate note=Story_9.2_split(unattended_ruling_decide):the_reconcile_gaps_DW-201,R-7,R-10_moved_to_sibling_9.5;acceptance_bullet_moved_in_epics.md
- 2026-12-05T14:27:41Z status=resolved-by:9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i by=adjudication note=Issues.AnalysisReady_accepts_workflow;CandidateReconcileTest.TestADecisionWhoseIssueWaitsOnItsWorkflowIsListedAndNeverFailedForItsAge(red_first;QA_mutation_AnalysisReady_completed-only->red)

### DW-202: A record holding an issue with no analysis row is never failed or listed: the 120 s count needs the analysis's creation time
- source: spec-3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t.md | severity: med | fix-risk: low | footprint: in-story
- evidence: IsFailing quits 0 when AnalysisStarted is empty; the issueUid is recorded only after runissueanalysis succeeded or an analysis existed
- 2026-12-05T02:15:11Z status=wontfix-theoretical owner=3-3-withdraw-or-fail-a-warning-s-issue-cleanly-and-serve-it-in-t by=cr note=real if runissueanalysis answered 200 and no analysis row appeared; measured: the row reads created right after the raise

### DW-203: The shape seam (Flow.Shape Warning and WarningOf, Flow.SoftGoods Block and Step) is not pinned in ci/seams.txt though Stories 7.2, 9.2, 10.2 and 10.4 build on it
- source: spec-3-7-serve-a-warning-s-head-record-in-the-shared-shape.md | severity: low | fix-risk: low | footprint: in-story
- evidence: ci/signature.py print lists no Flow/Shape.cls or Flow/SoftGoods.cls line; the spec's Never list forbids editing ci/seams.txt; CandidateWriter is not pinned either
- 2026-12-05T04:18:09Z status=by-design owner=3-7-serve-a-warning-s-head-record-in-the-shared-shape by=cr note=spec-bound: only a contract story edits ci/seams.txt; the step 2a contract story (9.2) may pin it when it extends Shape
### DW-161: AD-18's Rule, the spine's seams row and addendum E-109 say four generators; Story 6.2 added a fifth (examples, read from expected/) with no spine amendment
- source: spec-6-2-run-the-example-call-from-task-check-2-at-guide-step-6.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: web/tools/generate.mjs GENERATORS holds five (generateExamples); ARCHITECTURE-SPINE.md AD-18 Rule (L384) and the seams row (L749), addendum E-109 (L213) say four
- 2026-12-04T14:47:35Z status=escalated owner=burndown by=cr note=lead: Rule 20 light path, AD-18 Rule, seams row and E-109 to five generators; an AD amendment is a veto item
- 2026-12-04T16:00:58Z status=decision-pending owner=burndown by=unattended note=inbox=U-67
- 2026-12-05T08:45:46Z status=resolved-by:6-2-run-the-example-call-from-task-check-2-at-guide-step-6 by=owner note=U-67_(a)_AD-18_five_generators_spine_and_E-109_amended;A-4_row_by_story_7.5

### DW-162: web/browser/next-expiring.spec.ts test 1 and its run test hold only while guide step 6 is the only task step; the merge that adds step 5 (Story 5.2) or step 8 (Story 8.4) turns them red
- source: spec-6-2-run-the-example-call-from-task-check-2-at-guide-step-6.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: test 1 reads the strip's Next line and presses its Open it; the run test reads the strip's finish pill and checks line; the strip's current step is the first one not done
- 2026-12-04T14:47:39Z status=escalated owner=burndown by=cr note=merge gate: with step 5 or 8 on trunk, make step 6 current first and read step 6's own state (Rule 19 shared surface)
- 2026-12-04T16:00:58Z status=routed owner=8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=unattended note=make_step_6_current_before_reading_the_strip;veto_U-68
- 2026-12-05T08:13:08Z occurrence=5-2-check-task-1-against-the-readme-from-guide-step-5 note=5.2's_plan_makes_step_6_current_first_in_next-expiring.spec.ts_(step_5_lands_here);step_8_half_stays_with_8.4
- 2026-12-05T17:01:29Z status=resolved-by:8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=adjudication note=web/browser/next-expiring.spec.ts_makes_step_6_current_and_the_run_test_completes_step_8;QA_ran_8/8_on_a_fresh_step_1_stack

### DW-163: ci/install-tier/screen.sh: the next-expiring block is a near-copy of the kpi-tiles block, the fourth per-spec block with no shared helper (Rule 2)
- source: spec-6-2-run-the-example-call-from-task-check-2-at-guide-step-6.md | severity: low | fix-risk: med | footprint: in-story
- evidence: the kpi-tiles and next-expiring blocks differ only in the spec name, the log file names and the PASS text; a helper would rewrite the three earlier blocks and needs an install-tier run
- 2026-12-04T14:47:45Z status=wontfix-accepted owner=6-2-run-the-example-call-from-task-check-2-at-guide-step-6 by=cr note=reopen_if=a fifth browser spec row lands in screen.sh, or the pass rule must change in more than one block
- 2026-12-05T07:51:23Z occurrence=5-3-show-the-on-time-figures-on-a-fresh-install-rebuilt-by-every
- 2026-12-06T07:39:03Z occurrence=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme

### DW-166: Next-expiring call reads the whole inventory table: one row of ANY part with no expiry or a non-numeric quantity makes every next-expiring call and task check 2 answer 500 internal
- source: epic-6-retro-2026-12-04.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Lots.cls:150-167 SELECT * FROM SC_Data.ProductInventory; next_expiring.py:74 stock.inventory_lots over all rows raises ValueError (stock.py:45-47); the product's expirationDate is optional; Lots.cls:105 drops the bridge error text
- 2026-12-04T15:23:00Z status=routed owner=21-3-install-with-the-second-dataset-by-one-setting by=retro note=fix: read only the asked part's rows (WHERE productId = ?, the read columns) and keep the bridge error text; add a tier-1 case with another part's NULL expiry; must land before another dataset installs
- 2026-12-13T19:22:31Z status=resolved-by:21-3-install-with-the-second-dataset-by-one-setting by=adjudication note=delivered_in_a15acb98_and_review_patches;pinned_by_story_tests(spec_Verification)

### DW-167: On data without the README's part, guide step 6 never completes: the view's raw next-expiring call answers 404 unknown-part, so the check is never read and taskTwoAnswered is never reported (Lots.NowOf maps the same case to the no-lot row)
- source: epic-6-retro-2026-12-04.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: next-expiring-check.component.ts:87 runs the raw call first and shows the failure notice on 404; Lots.cls:66-79 catches unknown-part in the check; spec 6.2 For the lead (d)
- 2026-12-04T15:23:00Z status=routed owner=21-3-install-with-the-second-dataset-by-one-setting by=retro note=decide with the second dataset: answer the example's no-lot row (as the check does) or name another example part; pin it in the second-dataset install test
- 2026-12-13T19:22:32Z status=resolved-by:21-3-install-with-the-second-dataset-by-one-setting by=adjudication note=delivered_in_a15acb98_and_review_patches;pinned_by_story_tests(spec_Verification)

### DW-170: flake: install tier's license-control row (ci/install-tier/lib.sh) failed once with 'the sampler did not see the control's unit' (baseline 1, read 3, an unattributed '00' holder), then passed 83 of 83 on an unchanged rerun
- source: cycle-log-epic-6.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Epic 6 final smoke (install-tier --screen, merged tree bb01a57): FAIL license control, holders ocdcontrol 1, _SYSTEM 1, '00' 1; rerun on the same tree rc=0 pass=83; code byte-identical to b74eb40, whose smoke passed
- 2026-12-04T15:44:27Z status=routed owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=lead note=flake: the license sampler owns license-unit measurement; attribute or settle the '00' holder before reading the control's unit (DW-47's settle-and-attribute fix did not cover it)
- 2026-12-10T07:05:21Z status=escalated owner=burndown by=burndown note=for_orchestrator:install-tier_license-control_flake_in_shared_ci/install-tier/lib.sh;route_with_DW-469_to_Epic_17's_17-0(planner_2026-12-08:flakes_not_waived)
- 2026-12-10T10:34:51Z occurrence=31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=lead note=hosted_run_48521378663(ci-check/epic31-run-1,7b5f3ea3)_install-probes_--screen:FAIL_license_units_before_2_peak_2_after_3;the_control's_unit_held_as_Grace_60s_after_sign-out(ocdcontrol@172.18.0.1_type=Grace_grace=240);code_under_test_unchanged_by_Epic_31(docs+tests+Tableau_files)
- 2026-12-10T11:16:59Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=orchestrator note=U-173 (Planner, delegation): failed two hosted runs (48521378663 step 14: unit held 60 s after sign-out); FIX, never waive, before the Story 30.5 release run (one fully green hosted run, no flake waivers); Epic 17 charters it as a story after 17.7; diagnose locally once Docker pools are fixed; no hosted re-runs to chase it
- 2026-12-10T22:18:13Z status=routed owner=burndown by=burndown note=planner_ruling_2026-12-10:dw170_inserted_after_epic17_merge_in_lane_19/27/29
- 2026-12-12T20:27:44Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md;U-173
- 2026-12-12T23:41:15Z occurrence=epic-27-integrated-smoke
- 2026-12-13T15:36:20Z status=resolved-by:33-3-close-the-install-and-python-unit-flakes by=adjudication note=cause:_the_sampler_counted_units_still_held_in_Grace_after_a_portal_sign-out_(136_of_156_hosted_control_rows_held_~300s);_fix:_count_only_non-Grace_holders,_attribute_every_rise,_'released'_read_instead_of_a_60s_wait;_--screen_x2,--dashboards,--demo_green;_Grace-counting_mutant_red

### DW-204: A product 404 after a write cancels the state version move: Changes.Handle reads the coded not-found as refused and zeroes changed
- source: epic-3-retro-2026-12-05.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Flow/Changes.cls L42-L44, L55; Product/Client.cls L42-L43 (retro R-1, A-2)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-2; fix in Story 7.0 with a red-first test
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-205: Recording issueUid does not move the state version, so a version-caching reader shows issueUid null
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Flow/Shape.cls L34 serves issueUid; Reconcile RecordIssue L154 leaves changed unset (retro R-2, A-3)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-3; decided at triage: the version moves; Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-206: A listed warning whose issue the product later closes or fails is not failed until an unrelated reconcile runs
- source: epic-3-retro-2026-12-05.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Flow/Reconciler.cls L21-L23 Pending; FailRecords L186-L199 (retro R-3, A-2)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-2; Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-207: An open record with no issueUid, or a vanished issue, stays open and unlisted forever with a reconcile queued every 5 s
- source: epic-3-retro-2026-12-05.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Reconcile.cls L151, L188, L209; WaitListed runs to ListedWait (retro R-4, A-2)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-2; Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-208: A close the product keeps refusing makes the timer queue a reconcile every 5 s without end
- source: epic-3-retro-2026-12-05.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Reconcile.cls L63-L64, CloseDue L72-L81; Reconciler.cls L23 (retro R-5, A-2)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-2; Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-209: Step 7 of the reconcile still lets a refused close fail the whole reconcile
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Reconcile.cls L53, L114 (retro R-6, A-2)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-2; Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-210: Four code paths define a record waiting to be listed differently (timer, listing, failing, listed wait)
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: retro F-3: one predicate method in Flow that all four call
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-6; with A-2 in Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-211: Every idle tick re-reads every withdrawn or failed record the instance has ever held
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Reconcile.cls Closing query L94 has no closed-issue filter (retro R-12)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-6; with R-5 in Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-212: Issues.Latest and StatusOf turn an SQL error into none, so Settled answers 1 on an unreadable table
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Product/Issues.cls L127-L133, L67-L73 (retro R-15)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-6; with R-4 in Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-213: The issue of a record failed on the 120 s rule may never be closed if its analysis never ends
- source: epic-3-retro-2026-12-05.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Reconcile.cls L126 Closable requires Issues.Settled (retro R-8, A-4, plausible)
- 2026-12-05T06:05:33Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-4; Story 7.0 measures on a throwaway stack, then pins or files the residual
- 2026-12-05T09:08:31Z occurrence=7-0-epic-3-deferred-cleanup note=measured_in_7.0:no_loop,no_blocked_analysis;residual=an_analysis_that_never_ends_leaves_its_issue_open(AD-8_forbids_ending_it);pinned_by_FailTest
- 2026-12-05T09:51:50Z status=wontfix-accepted by=adjudication note=measured_in_7.0:no_loop,no_blocked_later_analysis(pinned_by_FailTest);residual_is_product_side_and_AD-8_forbids_ending_an_analysis;reopen_if=a_failed_warning's_product_issue_still_open_after_the_next_reset,or_any_later_analysis_blocked_behind_it

### DW-214: InstallerTest.TestAfterInstallRunsItsPartsInOrder does not pin UpdateProduction, StartAnalysis or StartReconciler
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Test/Ops/InstallerTest.cls L235-L257 (retro R-17, A-5)
- 2026-12-05T06:05:34Z status=open owner=7-0-epic-3-deferred-cleanup by=x0 note=retro A-5; Story 7.0
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-215: A plug-in id of 33 to 47 characters passes the name rule, but the product refuses the head record (kind maxLength 32)
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Ops/OcuHumidPeriodObject.cls L27 maxLength 32; plugins._check L80-L85 checks only the 50-character uid (retro R-16)
- 2026-12-05T06:05:50Z status=routed owner=7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo by=x0 note=retro A-6; Story 7.1 adds the storm-warning plug-in through the scan: check kind length there
- 2026-12-05T10:30:07Z owner=7-6-the-storm-warning-module-and-the-rule-for-a-humid-period-und by=x0 note=re-owned_with_the_7.1_split(the_module_moved_to_7.6)
- 2026-12-05T12:09:13Z status=resolved-by:7-6-the-storm-warning-module-and-the-rule-for-a-humid-period-und by=adjudication note=candidates.KIND_LENGTH=32;plugins._check_refuses_a_longer_id_before_import;tests_for_32_and_33_with_reason_text(41e26ae+cr)

### DW-216: CloseDue signals only for issues whose status is open; an issue moved to a workflow status is never queued by the timer
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Reconcile.cls L100 Closing called with open=1 (retro R-7, plausible); real once decision kinds reach a workflow
- 2026-12-05T06:05:50Z status=routed owner=9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and by=x0 note=retro A-6: route to Story 9.2 with DW-201
- 2026-12-08T18:28:44Z status=wontfix-accepted owner=9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and by=x0 note=LOW_not_a_two-way_door_here:Flow/Reconcile.cls_is_held_by_Epic_12;no_kind_moves_an_issue_to_a_workflow_status_today;reopen_if=an_OcuCandidate_kind_or_the_product_moves_an_OcuDocket_issue_to_a_status_other_than_open_while_its_record_is_due_to_close
- 2026-12-08T04:02:57Z status=routed owner=12-0-epics-10-11-and-20-deferred-cleanup by=x0 note=Flow_grant_2026-12-08:CloseDue_queues_workflow-status_issues;test
- 2026-12-08T15:04:06Z status=resolved-by:10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=adjudication note=met_by_CandidateReconcileTest_L408-426(queues_WaitsOnWorkflow)_and_L431-446(refused_statuses_unqueued);no_code;lead_ruling_at_12.0_spec_gate

### DW-217: One kind's reconcile error stops every later kind
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Reconcile.cls L50-L51, L136-L140 (retro R-10); real with Story 9.2's second kind
- 2026-12-05T06:05:50Z status=routed owner=9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and by=x0 note=retro A-6: route to Story 9.2 with DW-201
- 2026-12-05T09:47:18Z occurrence=7-0-epic-3-deferred-cleanup
- 2026-12-06T21:53:07Z occurrence=20-0-epic-7-deferred-cleanup note=DW-254's_raise_residual(Issues_reads_raise_on_an_unreadable_table;no_Try_around_ReconcileKind_in_Flow/Reconcile.cls_Run);the_owner_9-2_is_done:stale_route_for_the_orchestrator(Flow_is_Epic_10's)
- 2026-12-06T22:09:59Z owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=orchestrator note=stale_route(9-2_done_without_closing_it);Epic_10_owns_Flow/Reconcile.cls;includes_the_DW-254_residual_occurrence_from_Story_20.0
- 2026-12-07T22:12:13Z status=resolved-by:10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=adjudication note=Try_per_kind_in_step1_and_steps3-6;pinned_CandidateReconcileTest_throwing_kind,step1_test_inverted

### DW-218: A repeat install can be stopped by a warning from the instance's earlier life failed by the reconciler during the wait
- source: epic-3-retro-2026-12-05.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Ops/AfterInstall.cls L245-L260 WaitListed counts a failed row updated after install start (retro R-13, A-4, plausible)
- 2026-12-05T06:05:50Z status=routed owner=burndown by=x0 note=retro A-4: measure on a throwaway stack first, then pin or close
- 2026-12-06T07:51:25Z owner= by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T07:51:43Z owner=7-9-epic-7-burn-down by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T09:36:32Z status=by-design by=adjudication note=the_stop_is_the_reconciler's_fail_write_after_installStarted:AD-7_as_amended_by_U-60;reopen_if=WaitListed_stops_on_a_row_updated_before_installStarted

### DW-219: An IPM upgrade with changed Python files leaves the instance not ready (running change item keeps the old digest)
- source: epic-3-retro-2026-12-05.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Rules/Bridge.cls L152-L158; Core/SavedCopy.cls L42-L47 (retro R-14, A-4, plausible)
- 2026-12-05T06:05:50Z status=routed owner=burndown by=x0 note=retro A-4: measure on a throwaway stack first, then pin or close
- 2026-12-06T07:51:25Z owner= by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T07:51:43Z owner=7-9-epic-7-burn-down by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T09:36:32Z status=resolved-by:7-9-epic-7-burn-down by=adjudication note=6a1504c_plus_cr_patches;tests_and_mutation_lines_in_spec-7-9

### DW-220: kpiissues may close a withdrawn record's issue itself with resolution noLongerValid
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: Reconcile.cls L46-L47, L136; WithdrawTest pins only the normal path (retro R-9, plausible)
- 2026-12-05T06:05:50Z status=wontfix-accepted owner=7-0-epic-3-deferred-cleanup by=x0 note=reopen_if=a withdrawn warning's product issue shows resolution noLongerValid on any stack

### DW-221: The timer queues reconciles without checking whether one is in flight
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: Reconciler.OnProcessInput sends every tick; 46-169 ms per idle reconcile (retro R-11)
- 2026-12-05T06:05:50Z status=wontfix-accepted owner=7-0-epic-3-deferred-cleanup by=x0 note=reopen_if=a timer reconcile measured over 5 s, or two reconciles overlapping in the production log

### DW-222: Story 3.4's digest reads and hashes every package file on every bridge call
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: Rules/Bridge.cls L127-L145 (retro R-18, plausible)
- 2026-12-05T06:05:50Z status=wontfix-accepted owner=7-0-epic-3-deferred-cleanup by=x0 note=reopen_if=a bridge call measured over 200 ms from the digest, or a digest mismatch during an install copy

### DW-223: Small unreachable edges: Fraction across the bridge, KeyError on an order line with no ID, empty soft goods context, listed-install tree not removed, truncated value updated each recompute
- source: epic-3-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: stock.py L80-L83, plain.py L13-L18, Shape.cls L55/L146, listed-install.test.sh L44-L48, candidates.py L89-L92 (retro R-19)
- 2026-12-05T06:05:50Z status=wontfix-accepted owner=7-0-epic-3-deferred-cleanup by=x0 note=reopen_if=any of the five paths reached by a story's code or test (the soft goods provider is Epic 27)

### DW-224: No tier-1 assertion that the product name and minimum days in lots.task.request and lots.task.checked equal the found case in expected/
- source: epic-6-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Epic 6 retro F-3, A-3
- 2026-12-05T06:05:50Z status=routed owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=x0 note=Epic 6 retro A-3; Story 7.5 writes the next task check against expected/ and adds the task 2 assertion beside it
- 2026-12-06T07:40:42Z status=resolved-by:7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=adjudication note=tier1_check_of_the_Lots_texts_against_the_found_case_in_expected

### DW-225: The tier-1 task 2 README check does not cover the command path, port and -u, and docs/ is not in ci/instance-changed.sh paths
- source: epic-6-retro-2026-12-04.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Epic 6 retro F-6, A-5
- 2026-12-05T06:05:50Z status=routed owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=x0 note=Epic 6 retro A-5; Story 7.5 extends the README check for task 3
- 2026-12-06T07:40:42Z status=resolved-by:7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=adjudication note=command_path,port,-u_pinned_to_the_contract_example;docs/_in_instance-changed.sh_declined(the_retro_offered_the_two_as_alternatives)

### DW-235: No test makes Reconcile.Run see an exception; a throw inside Run is answered as the run's status
- source: spec-7-0-epic-3-deferred-cleanup.md | severity: low | fix-risk: med | footprint: in-story
- evidence: verification-gap: deleting the Try/Catch in Run keeps every test green; needs an unreadable product table inside a live reconcile
- 2026-12-05T09:08:31Z status=wontfix-accepted owner=7-0-epic-3-deferred-cleanup by=harvest note=reopen_if=a reconcile error in any log reads as other than the run's failed status with writes kept
- 2026-12-05T09:47:18Z occurrence=7-0-epic-3-deferred-cleanup

### DW-236: A confirmed record with no listedAt whose analysis never ends keeps the timer queuing a reconcile every tick (step 6 fails open records only)
- source: spec-7-0-epic-3-deferred-cleanup.md | severity: low | fix-risk: med | footprint: in-story
- evidence: edge-case-hunter, unverified; only the DW-174 path leaves a confirmed record unlisted; the F-3 waiting rule now counts confirmed records
- 2026-12-05T09:08:31Z status=open owner=7-0-epic-3-deferred-cleanup by=harvest note=code review judges: bound it like R-5 or close with a probe
- 2026-12-05T09:47:18Z status=resolved-by:7-0-epic-3-deferred-cleanup by=cr note=timer queues confirmed waiting rows on the Next hold (Reconciler.Queues), pinned by ReconcilerTest, mutation red

### DW-237: StartAnalyses reading confirmed records through the waiting rule is pinned by a source test only
- source: spec-7-0-epic-3-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-story
- evidence: verification-gap: ReconcileRulesTest source pin; no reconcile over a confirmed unlisted record asserts it gets its issue
- 2026-12-05T09:08:31Z status=open owner=7-0-epic-3-deferred-cleanup by=harvest note=QA adds a behavior test
- 2026-12-05T09:51:50Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=fixed_in_2787c94_plus_cr_patches;red-first_test_and_mutation_line_in_spec-7-0_Verification

### DW-238: A command with no press refused with a coded error before any write (a timer reconcile meeting a kpiissues 404) leaves nothing in the event log
- source: spec-7-0-epic-3-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Changes.Handle logs failures only; the matrix row DW-204 refusal before any write keeps As today; found by edge-case-hunter and blind-hunter
- 2026-12-05T09:47:18Z status=by-design owner=7-0-epic-3-deferred-cleanup by=cr note=spec-bound: matrix row keeps a refusal unlogged; reopens only by a spec amendment

### DW-239: Store.Press.End's doc says the code is a refusal's, but a failed outcome can now carry a code (a KeepsWrites command that wrote)
- source: spec-7-0-epic-3-deferred-cleanup.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Changes.Handle passes the code with outcome failed after a kept write (DW-204); Store/** is contended; no command with a press keeps its writes today
- 2026-12-05T09:47:18Z status=wontfix-accepted owner=7-0-epic-3-deferred-cleanup by=cr note=reopen_if=a Command subclass with KeepsWrites 1 is sent with a PressId

### DW-246: The storm warning soft goods hook and the OcuDocket.Flow.SoftGoods seam of Story 3.7 disagree on the chain, on two providers and on the soft-goods feature
- source: spec-7-6-the-storm-warning-module-and-the-rule-for-a-humid-period-und.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Shape.SoftGoodsOf asks the one loaded Flow.SoftGoods subclass and raises on two; storm_warning.soft_goods finds an engine module itself and answers None for two; Bridge.RecordFeatures records soft-goods only for a plug-in of kinds, jobs or warnings, which an engine module never is
- 2026-12-05T12:07:45Z status=routed owner=27-1-work-the-shippable-stock-of-soft-goods-by-category by=cr note=Epic 27.1 picks one chain (its subclass calls the hook), aligns the two-provider rule and the feature record
- 2026-12-10T23:36:32Z status=resolved-by:27-1-work-the-shippable-stock-of-soft-goods-by-category by=adjudication note=one_chain_Shape->Flow.SoftGoodsBlock->ocudocket_io.soft_goods.block->storm_warning.soft_goods->engine/soft_goods.py(build_2bb0a4bc);two_engine_modules_now_raise_naming_both(test_soft_goods_block.py_TWO_PROVIDERS);Rules.Bridge.RecordFeatures_records_soft-goods_once_for_a_loaded_provider(SoftGoodsBlockTest_feature_test,stack_e271s_features_list)

### DW-247: A live humid period under way is seen from each fetch first hour, so its start and uid move at each later fetch and it drops before it has passed
- source: spec-7-6-the-storm-warning-module-and-the-rule-for-a-humid-period-und.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: storm_warning._forecasts works only the newest fetch rows; a 17-hour period from 06:00 seen by a 04:00 fetch, then a 12:00 fetch that starts at 12:00, gives no candidate; FR-22 makes another start a new warning
- 2026-12-05T12:07:48Z status=routed owner=7-3-take-in-live-humidity-through-the-weather-service-without-ev by=cr note=7.3 fetches past hours or amends the E-132 rule (earlier hours from older fetches), pinned at tier 1
- 2026-12-05T20:06:25Z status=resolved-by:7-3-take-in-live-humidity-through-the-weather-service-without-ev by=adjudication note=storm_warning._forecasts_counts_earlier_fetch_hours_before_the_newest_first_hour;tier1+tier2_tests_across_two_fetches(821d044+cr)

### DW-248: The Story 7.1 draft spec still lists Story 7.6 work as new: storm_warning.py, KIND_LENGTH, the DW-215 rows and the two renamed no-plug-in tests
- source: spec-7-6-the-storm-warning-module-and-the-rule-for-a-humid-period-und.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: spec-7-1 lines 24, 67, 74-75, 93 and 110-124 name storm_warning.py NEW, KIND_LENGTH, DW-215, test_the_real_groups_hold_no_plug_in and TestThePackageShipsNoPlugIn, all delivered or renamed by Story 7.6 (41e26ae)
- 2026-12-05T12:07:52Z status=routed owner=7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo by=cr note=re-plan 7.1 from the delivered 7.6 module and drop the moved tasks before dispatch
- 2026-12-05T22:03:55Z status=resolved-by:7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo by=adjudication note=the_diff_over_7.6_and_7.8_files_is_empty_except_the_ruled_FigureGateTest_list

### DW-249: StormWarningTest copies LotsTest.LoadedContext and ContextWith and RecomputeTest.MakeReading and DeleteWhere, as the spec directed
- source: spec-7-6-the-storm-warning-module-and-the-rule-for-a-humid-period-und.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: StormWarningTest.cls LoadedContext, ContextWith, MakeReading and DeleteReadings repeat LotsTest.cls:56-75 and RecomputeTest.cls:283-306 with small changes (Rule 2, a spec-forced copy)
- 2026-12-05T12:07:55Z status=routed owner=7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo by=cr note=the next stored-readings tier 2 test extracts one readings and context fixture class used by all three
- 2026-12-05T14:12:29Z owner=7-8-the-weather-service-reader-the-recording-tool-and-the-sample by=x0 note=re-owned_with_the_second_7.1_split(the_fixture_belongs_to_the_reader_and_seed_story)
- 2026-12-05T16:22:27Z status=resolved-by:7-8-the-weather-service-reader-the-recording-tool-and-the-sample by=adjudication note=ReadingsFixture_replaces_the_copies;test_readings_fixture_use.py_pins_it

### DW-250: By Story 3.5's cap rule, hosted run 47484685325 puts static at 31 min against a cap of 30 and install-probes at 41 against 38; tier2's cap of 20 has no stated basis
- source: spec-7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: plan of Story 7.7: run 47484685325 job minutes (E-126); no job reached its cap
- 2026-12-05T12:40:42Z status=wontfix-accepted owner=7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install by=harvest note=reopen_if=any hosted job above 90% of its timeout, or a job cancelled at its timeout
- 2026-12-05T13:25:13Z occurrence=7-7-epic-7-gap-fill-install-tier-lanes-a-second-attempt-install note=implement_harvest_tier2_27_vs_20_added
- 2026-12-06T00:30:13Z occurrence=7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal by=cr note=install-probes now 43 (38 and 5 for --offline); by the rule with 20.0 and the offline case it would be about 47 (inference)
- 2026-12-06T03:30:22Z occurrence=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue note=7.2_storm_wait_not_counted_in_tier2/install/ipm-install_timeouts
- 2026-12-06T21:51:08Z occurrence=20-0-epic-7-deferred-cleanup by=cr note=20.0 adds about 3 min of tier 2 locally (AfterInstallTest slow restart 139-167 s, RecomputeTest held-lock tests 24 s); cap 20 not re-measured
- 2026-12-09T18:44:18Z occurrence=16-5-keep-the-full-tier-2-green-on-the-tree-merged-with-epic-15 by=cr note=reopen_if fired: tier2 cancelled at its 30-min cap on run 48360929027; rework 1 raised it to 60, basis in ci.yml

### DW-256: The seed-off order test and the seed-class name pin are weak until the real sample file exists (the order mutation went red only because the class could not start; the File/Source pin is source text)
- source: spec-7-8-the-weather-service-reader-the-recording-tool-and-the-sample.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: 7.8 implement harvest; WeatherSampleSeedTest
- 2026-12-05T15:43:15Z status=routed owner=7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo by=harvest note=7.1 commits the real file: re-check the order test and pin File/Source by behavior
- 2026-12-05T16:20:11Z occurrence=7-8-the-weather-service-reader-the-recording-tool-and-the-sample by=cr note=also: the seed-off test's IsOn(1) leans on TestRestore calling StepOne again (alphabetical order)
- 2026-12-05T22:03:55Z status=resolved-by:7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo by=adjudication note=order_test_sets_its_steps_and_checks_a_step-1_setting;WeatherSampleTest_pins_File/Source_by_behavior

### DW-257: A partly written recorded-sample seed plus a live reading may make SeedDeclaration.Inspect (unfiltered by source) stop a repeat install
- source: spec-7-8-the-weather-service-reader-the-recording-tool-and-the-sample.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: 7.8 implement harvest, unverified; Ops/SeedDeclaration.cls Inspect counts every row
- 2026-12-05T15:43:15Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=harvest note=7.2 turns the seed on: verify on a stack and filter Inspect by source if real
- 2026-12-05T16:20:11Z occurrence=7-8-the-weather-service-reader-the-recording-tool-and-the-sample by=cr note=confirmed by code reading (Inspect selects every uid; Count is per source); seed comment narrowed in 7.8 cr
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-259: OcuFeedEvent and OcuHumidityReading rows have no retention: a never-reset instance grows by about 144 events and 170 readings a day
- source: spec-7-3-take-in-live-humidity-through-the-weather-service-without-ev.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: 7.3 implement harvest; the demo resets after changes; retention is a change to how stored data is kept (veto window)
- 2026-12-05T19:04:04Z status=escalated owner=burndown by=harvest note=decision sheet: keep as is (resets clear them) or prune older than N days
- 2026-12-05T20:04:22Z occurrence=7-3-take-in-live-humidity-through-the-weather-service-without-ev by=cr note=also one Feed message (rows stream about 14 KB, about 2 MB a day) per attempt and one event-log warning per failed attempt
- 2026-12-06T00:30:13Z occurrence=7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal by=cr note=the humidity cube build runs one unindexed TOP 1 query per row (FigureOf to Newest): build time grows with the square of the rows
- 2026-12-06T19:53:31Z status=routed owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=merge_gate note=decided_by=unattended(veto):prune_feed_events,feed_messages_and_humidity_readings_older_than_14_days_on_a_schedule;index_the_humidity_cube_build_newest-reading_lookup(occurrence_7-4)
- 2026-12-07T01:28:30Z status=resolved-by:20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=adjudication note=FeedRetention_prunes_weather-source_readings_and_completed_feed_messages(with_bodies,_replies)_older_than_14_days_from_each_feed_attempt(Flow/Feed.cls_granted_lines);every_feed_event_kept(U-107_as_narrowed_by_U-113);recorded_sample_and_humid_periods_never_pruned;newest_lookup_once_per_build(Q3_B,no_index);FeedHealthTest_14/14,HumidityFiguresTest_14/14(4e1eb34c+QA+cr)
- 2026-12-06T22:19:09Z by=orchestrator note=scope_corrected(U-113):prune_feed_messages_and_weather-source_readings_at_14_days(+index);keep_every_feed_event(AD-20/FR-31_counting_since_latest_restore);U-107_condition_stands

### DW-260: StormKpiFixture with a loaded real storm-warning declaration removes the product's storm KPI at Unload and purges every storm-warning issue and record, the recorded warning's included
- source: spec-7-3-take-in-live-humidity-through-the-weather-service-without-ev.md | severity: med | fix-risk: med | footprint: in-story
- evidence: StormKpiFixture.Unload calls Kpis.Remove(Name()) and never applies Real() again; PurgeIssues deletes every issue of Name(); PurgeRecords deletes every record of the kind storm-warning, whatever its source
- 2026-12-05T20:04:22Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=cr note=branch unreachable until 7.2 loads its declaration (Real() is empty today); narrow the purge to weather-source rows and keep or re-apply the real KPI
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-261: Once 7.2's storm-warning declaration is loaded, WeatherTest's live warnings are raised as product issues with analyses that its Clean does not remove
- source: spec-7-3-take-in-live-humidity-through-the-weather-service-without-ev.md | severity: med | fix-risk: low | footprint: in-story
- evidence: WeatherTest TestAPeriodUnderWay... and TestARecomputeStillRuns... write open weather-source periods; Recompute.Apply queues a reconcile; StepOne would load 7.2's declaration; Clean deletes only feed events, readings and period records
- 2026-12-05T20:04:22Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=cr note=purge the storm KPI's issues and analyses for weather-source periods in WeatherTest.Clean (analyses before issues)
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-262: A failed station observation request fails the whole live attempt and discards a good forecast, while a null humidity only drops the current row
- source: spec-7-3-take-in-live-humidity-through-the-weather-service-without-ev.md | severity: med | fix-risk: low | footprint: in-story
- evidence: weather_feed.attempt: _asked on /stations/<id>/observations/latest raises NoAnswer/Refused/Unreadable (or current_reading a ValueError) and the attempt ends with no rows
- 2026-12-05T20:04:22Z status=by-design owner=7-3-take-in-live-humidity-through-the-weather-service-without-ev by=cr note=Decided in-stage note 6, pinned by test_a_failed_station_request_fails_the_attempt; reopen by spec amendment if live events show station-caused failures

### DW-263: StormKpiFixture repeats IssueKpiFixture's Load, Unload, Reset and PurgeIssues with only the KPI and declaration names changed (Rule 2, weak reason)
- source: spec-7-3-take-in-live-humidity-through-the-weather-service-without-ev.md | severity: low | fix-risk: med | footprint: in-story
- evidence: the parent names its KPI and declaration by parameter; overridable Name()/Used() methods in the parent would leave the child Real() and PurgeRecords only
- 2026-12-05T20:04:22Z status=wontfix-accepted owner=7-3-take-in-live-humidity-through-the-weather-service-without-ev by=cr note=reopen_if=a change to IssueKpiFixture Load/Unload/Reset/PurgeIssues has to be made twice, or DW-260 reworks StormKpiFixture

### DW-265: StormWarningTest.Candidates keeps its own copy of the bridge call ReadingsFixture.Candidates holds
- source: spec-7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: 7.1 implement harvest; DW-248 kept 7.6's test file out of 7.1
- 2026-12-05T21:33:16Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=harvest note=7.2 touches the storm-warning tests: switch to ReadingsFixture.Candidates
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-266: Until Story 7.2 lists storm-warning as a plug-in, the expected-file owner name humidity is pinned only by FigureGateTest's file-list assertion
- source: spec-7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: 7.1 implement harvest
- 2026-12-05T21:33:16Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=harvest note=7.2 adds a behavioral pin that the figure gate opens only listed owners' files
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-267: ci/readme.py refuses a README marker whose owner is the area humidity, so Story 7.5's README compare with humidity.json fails as 'no plug-in'
- source: spec-7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: ci/readme.py:131-132 builds owners from plug-in ids and engine owners only; marker_owner (:178-183) FAILs any other owner; 7.1 Consumed-by names 7.5's README compare
- 2026-12-05T22:01:38Z status=routed owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=cr note=7.5: let readme.py accept the area owner humidity (expected.read takes it; the install gate must still skip it)
- 2026-12-06T07:40:42Z status=resolved-by:7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=adjudication note=ci/readme.py_accepts_area_owners;AREAS_pinned_to_Humidity_Prefix_and_Step

### DW-268: WeatherSampleTest assumes the seed is off: once Story 7.2 seeds the sample at install, both its tests fail their guard
- source: spec-7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: measured on a stack with the 80 rows stored first: both tests red on 'no recorded-sample row is stored'; the hand-off is only in 7.1's Consumed-by and the class header
- 2026-12-05T22:01:43Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=cr note=7.2: turn the class around with the seed on (test the installed rows); 7.1 cr made it keep rows it did not store
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-271: The Story 7.4 tier 2 humidity classes assume an empty OcuHumidityReading table, which Story 7.2's recorded-sample install will break
- source: spec-7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: 7.4 implement harvest
- 2026-12-05T23:50:03Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=harvest note=7.2 turns the seed on: make the classes keep or filter the recorded-sample rows
- 2026-12-06T00:30:13Z occurrence=7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal by=cr note=HumidityFiguresTest's empty-table test sorts after the rule tests, so it guards nothing: check in OnBeforeAllTests instead
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-276: Story 7.4 adds the verb cut to ci/stack.sh and its usage line to ci/seams.txt; the spine's Conventions say only a contract story edits ci/seams.txt, and the Stacks row lists no cut
- source: spec-7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: ci/seams.txt stack seam pins the whole usage block; spine rows Test tiers and seams and Stacks; the same case on trunk is DW-195 (Story 8.5, up --bi), ratified by-design under U-71
- 2026-12-06T00:30:23Z status=escalated owner=burndown by=cr note=orchestrator: ratify the stack seam line as for DW-195 (U-71) and add cut to the Stacks row (Rule 20)
- 2026-12-06T19:53:30Z status=by-design by=merge_gate note=decided_by=unattended(decide):stack_seam_line_ratified_as_DW-195_under_U-71;cut_added_to_the_spine_Stacks_row(Rule_20)

### DW-277: A read of OcuHumidity while a recompute runs its full %BuildCube may answer no value, so /v1/humidity serves null readings and the tile says the source has not answered (unverified)
- source: spec-7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Product.Cubes.Build is a full %BuildCube in every recompute; %DeepSee.Utils.%BuildCube holds the cube's build lock to keep queries out; whether the product's KPI read waits or fails is not measured
- 2026-12-06T00:30:23Z status=routed owner=burndown by=cr note=unverified: read the KPI in a loop on a stack while a recompute builds the cube; fix in the read or the build
- 2026-12-06T07:51:25Z owner= by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T07:51:43Z owner=7-9-epic-7-burn-down by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T09:36:32Z status=wontfix-accepted by=adjudication note=33_reads_during_10_recompute_builds_all_held_the_recorded_reading(7.9;evidence_thin_per_cr);reopen_if=a_/v1/humidity_read_during_a_recompute_answers_null_readings_or_internal,or_the_tile_says_the_source_has_not_answered_while_live_rows_exist

### DW-278: Recompute.BuildCubes asks each loaded cube declaration's class for %GetCubeName, so with step 1 switched on by configuration before its declarations ran a recompute throws CLASS DOES NOT EXIST
- source: spec-7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Flow/Recompute.cls BuildCubes; OcuHumidityReadingCube is the first generated cube with OverCandidates 0; the reconcile has the same gap for OcuHumidPeriodHeads
- 2026-12-06T00:30:23Z status=wontfix-theoretical owner=7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal by=cr note=real when a test or lane switches step 1 on without its declarations and then sends a recompute

### DW-279: The humidity tile's peak and the storm warning each pick a source's newest forecast fetch in their own code (HumidityFigures.Newest, storm_warning._forecasts), and no test asserts they agree (AD-21 check b)
- source: spec-7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: the cube's rule cannot call the rules core (AD-5), so the selection is written twice; Story 7.2 serves the warning beside the peak in Api/Humidity
- 2026-12-06T00:30:23Z status=wontfix-accepted owner=7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal by=cr note=reopen_if=for the same stored readings the warning's dataTime differs from the peak.dataTime of /v1/humidity
### DW-226: Story 10.2's AC puts the log call in the Decisions area class, but contract/log.json (Story 9.1) serves the log at /v1/log, which needs its own area with the prefix log (AD-14: features are area prefixes)
- source: spec-9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: spec-9-1 Design Notes item 10; contract/log.json path /ocudocket/api/v1/log
- 2026-12-05T06:22:33Z status=routed owner=10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision by=spec_gate note=plan 10.2 with a Log area (prefix log) serving GET /v1/log, or amend the contract path in a veto ruling
- 2026-12-06T10:30:14Z status=resolved-by:10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision by=adjudication note=OcuDocket.Api.Log_prefix_log_step_2a_serves_GET_/v1/log;ci/tier2/log.test.sh_23_PASS;spine_API_areas_split

### DW-227: No test makes the full-name lookup use up the press deadline: the skip-send guards (Run 'If left >= 1', FindFullName 'timeout >= 1') are unpinned; removing either keeps every test green
- source: spec-9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the.md | severity: med | fix-risk: low | footprint: in-story
- evidence: src/OcuDocket/Flow/Press.cls Run, FindFullName; needs a press subclass with Deadline 0 or 1 and a command that must not run
- 2026-12-05T07:43:55Z status=open owner=9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the by=harvest note=QA of 9.1 asked to pin it
- 2026-12-05T08:16:59Z status=resolved-by:9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the by=adjudication note=ChangesTest.TestAPressWithNoTimeLeftSendsNeitherTheLookupNorTheCommand(QA)+TestAPressWhoseLookupUsesUpItsDeadlineAnswersNoOutcomeAndSendsNoCommand(CR);each_guard_removal_went_red

### DW-228: The demo host's proxy must not time out a request before the IRIS web gateway's Server_Response_Timeout of 60 s (Story 9.1 press deadline 45 s rests on it)
- source: spec-9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: spec-9-1 Design Notes items 5 and 10; CSP.ini Server_Response_Timeout=60 measured on slot C
- 2026-12-05T07:43:55Z status=routed owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=harvest note=check the proxy's read timeout on the demo is above 60 s
- 2026-12-06T15:17:47Z status=resolved-by:18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=adjudication note=every_reverse_proxy_to_iris_in_demo/caddy/Caddyfile_has_response_header_timeout_90s_and_read_timeout_90s;proxy.test.sh_slow-answer_cases(65s_answer_passes)

### DW-230: AD-3's Rule lists the clock's callers and does not name the press deadline (Press.Seconds/TimeLeft read Clock.Now for Run's deadline)
- source: spec-9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: AD-3 says 'Its callers are: the feeds; the reconciler; every time OcuDocket records; the status call's server time'. Story 9.1 added the press deadline as a caller and recorded it only in a new Conventions row, so the spine contradicts itself; the clock is still read through Clock.Now and ci/clock.py passes.
- 2026-12-05T08:15:15Z status=escalated owner=burndown by=cr note=AD-3 amendment (veto window): add the press helper's deadline (AD-10) to the callers list
- 2026-12-06T03:20:53Z status=decision-pending owner=burndown by=unattended note=inbox=U-99
- 2026-12-09T23:40:05Z status=by-design owner=burndown by=merge_gate note=owner answer U-99 (2026-12-06): AD-3 callers list amended to name the press deadline (spine, text only); AD-3 as amended on Epic 12 (instants only from Core.Clock.Now) covers Press.Seconds/TimeLeft

### DW-231: A failed PressAnswer has no example, and the contract does not say what sentence, effect, moved, remaining and logEntry hold when outcome is failed
- source: spec-9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the.md | severity: low | fix-risk: low | footprint: in-story
- evidence: contract/decisions.json PressAnswer: every press example is applied; logEntry is nullable with no description; MovedFigure.id names no source. Epic 10 (server) and Epic 11 (screen) build the failed answer in parallel.
- 2026-12-05T08:15:15Z status=wontfix-accepted owner=9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the by=cr note=reopen_if=Story 10.5 or 10.6's plan cannot state a failed PressAnswer's fields from the contract and AD-9

### DW-232: The contract names no code for a rows call on a settled or failed item, or for Confirm on a job without Confirm (the pack-first list)
- source: spec-9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the.md | severity: low | fix-risk: low | footprint: in-story
- evidence: getDecisionRows (settled/failed decisions have no rows, AD-27), getJobRows (failed job rows null), confirmJob on confirm=false: codes.json descriptions fit not-found or not-open only by reading; the operation descriptions name none.
- 2026-12-05T08:15:15Z status=wontfix-accepted owner=9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the by=cr note=reopen_if=Story 10.4 or 10.6 picks a code for these calls that the MCP or screen lane does not expect

### DW-233: Press.Seconds parses Clock.Now's instant into seconds, a third copy of the parse in Reconcile.Elapsed and Store.State
- source: spec-9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the.md | severity: low | fix-risk: med | footprint: in-story
- evidence: src/OcuDocket/Flow/Press.cls Seconds and src/OcuDocket/Flow/Reconcile.cls Elapsed both turn a Clock.Now() instant into whole seconds with ZDateTimeH and 86400; the spec gives a reason for using Clock.Now, not for not reusing Elapsed.
- 2026-12-05T08:15:15Z status=wontfix-accepted owner=9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the by=cr note=reopen_if=a fourth instant-to-seconds parse is added, or OcuDocket.Core.Clock gains a seconds or elapsed helper

### DW-234: On a change item busy past the press deadline, the full-name lookup uses the whole deadline and the command is then never sent (press dropped, no-outcome)
- source: spec-9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Press.Run gives FindFullName the whole time left, then sends only when 1 s or more is left; a command queued ahead for 45 s or more drops the press. Pinned by ChangesTest TestAPressWhoseLookupUsesUpItsDeadline...
- 2026-12-05T08:15:15Z status=by-design owner=9-1-add-the-step-2a-calls-and-the-rest-of-the-item-shape-to-the by=cr note=spec Tasks: the lookup and send share one deadline; no send with under 1 s left. Reopens only by a spec amendment

### DW-241: A created uid (candidate uid plus __<place>) can exceed the uid length of the object a plan creates: items.created_uid adds up to 3 characters to a candidate uid of up to 50, and the target objects' limit is not known
- source: spec-9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: python/ocudocket/items.py created_uid, check_plan; settle with a plan creating an object at a 50-character candidate uid on a stack
- 2026-12-05T11:06:50Z status=routed owner=10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and by=harvest note=the executor story measures the created objects' uid limit and caps or refuses
- 2026-12-05T11:33:56Z status=routed owner=10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and by=cr note=the place of created_uid counts every operation, so a created uid adds 2 plus the digits of the operation count (__173)
- 2026-12-06T08:22:23Z status=resolved-by:10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and by=adjudication note=DataModel.UidLength(PurchaseOrderLine_128,PurchaseOrder_and_ProductInventory_256,custom_50);executor_refuses_an_over-length_created_uid_before_any_write;ExecutorTest_DW-241_128_applied_129_refused

### DW-242: Shape.LinkOf encodes '/' in a uid as %2F in the rows link; whether the REST route reads %2F as one path segment is not measured (no route serves it yet)
- source: spec-9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: src/OcuDocket/Flow/Shape.cls LinkOf; Story 9.2 implement report (unverified)
- 2026-12-05T11:06:50Z status=routed owner=10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip by=harvest note=the rows route story requests a uid with a slash through its link and gets the rows
- 2026-12-05T11:33:56Z occurrence=9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and by=cr note=a uid above ASCII: the ZConvert URL output is not UTF-8 percent-encoding; the rows route measures that link too
- 2026-12-07T00:59:54Z status=resolved-by:10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip by=adjudication note=measured_on_stacks_(addendum_E-142):_%2F_is_refused_by_the_instance's_web_server_with_its_own_404;_%20_and_%C3%A9_reach_the_route;_LinkOf_UTF-8_encoding_pinned_by_ShapeTest;_slash_residual_filed_separately_under_veto_U-114

### DW-245: CandidateDeclarationsTest's installer row compares two repeat runs when an earlier test or class already created the permanent OcuCandidate, so its creating run is not the run compared
- source: spec-9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and.md | severity: low | fix-risk: med | footprint: in-story
- evidence: TestTheDetailRoundTrips (first in name order) and tier 2 classes before it (CandidateKpiTest's fixture) run the declarations with 2a on; the object is created once per stack
- 2026-12-05T11:33:56Z status=wontfix-accepted owner=9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and by=cr note=reopen_if=on a fresh stack the first repeat of the declarations changes OcuCandidate's definition or regenerates its cube class

### DW-252: No tier 3 test lists a decision through an analysis the product itself left waiting on a real workflow task (SQL-made stand-in only)
- source: spec-9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i.md | severity: low | fix-risk: med | footprint: in-story
- evidence: CandidateReconcileTest makes the waiting analysis by SQL with no task (Design Notes 11-12); a real one needs a workflow task tier 3 cannot make in this story
- 2026-12-05T14:25:47Z status=wontfix-accepted owner=9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i by=cr note=reopen_if=a real decision kind's tier 3 Approve run finds it failed (product) or unlisted while its analysis reads workflow

### DW-253: A refused step 7 close is not logged when a kind also failed: the run answers the kind's error and drops step 7's
- source: spec-9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Reconcile.Run: Quit $Select($$$ISERR(first): first, 1: closed); the spec's Never list keeps step 7's refused close (R-6) for Epic 3 A-2
- 2026-12-05T14:25:47Z status=wontfix-accepted owner=9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i by=cr note=reopen_if=after Epic 3 A-2 (R-6) lands, a refused step 7 close after a kind error still leaves no event log entry
- 2026-12-06T18:48:20Z status=resolved-by:7-0-epic-3-deferred-cleanup by=adjudication note=integrate-forward_of_64d3d419:Epic_7's_CloseAll_logs_a_refused_step_7_close_even_when_a_kind_failed(merge_review_LOW_3)

### DW-254: A kind whose steps raise an exception instead of returning a status still stops every later kind and step 7
- source: spec-9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Run has no Try around ReconcileKind; Changes.Handle's Catch keeps the writes (KeepsWrites) and logs the exception
- 2026-12-05T14:25:47Z status=wontfix-theoretical owner=9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i by=cr note=real if a kind step can raise: Client.Send, Records and CandidateWriter return statuses today
- 2026-12-06T18:48:20Z status=open owner=burndown by=adjudication note=reopened_at_integrate-forward_64d3d419:since_Epic_7_the_Issues_reads_raise_on_an_unreadable_table,so_steps_4-6_can_raise_and_skip_later_kinds_and_step_7;also_WaitsOnWorkflow_is_missing_from_Issues'_header_list_and_IssuesTest's_unreadable-table_loop(merge_review_LOW_1,2)
- 2026-12-07T22:12:13Z status=resolved-by:10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=adjudication note=a_kind's_exception_no_longer_stops_later_kinds_or_step7(Try_per_kind);pinned_CandidateReconcileTest.TestAKindThatThrowsInStepOne...
- 2026-12-06T20:01:15Z owner=20-0-epic-7-deferred-cleanup by=x0 note=Story 20.0: add WaitsOnWorkflow to Issues' header list and IssuesTest's unreadable-table loop; return an error instead of raising where that can be done in Product/Issues.cls without changing a Flow caller, else record why
- 2026-12-06T21:16:09Z occurrence=20-0-epic-7-deferred-cleanup note=harvest:the_raise_part_needs_a_Try_around_each_ReconcileKind_in_Flow/Reconcile.cls_Run(contended,Epic_10);Issues_reads_return_values_Flow_uses_inline
- 2026-12-06T21:53:07Z status=resolved-by:20-0-epic-7-deferred-cleanup by=adjudication note=WaitsOnWorkflow_in_Issues'_header_list_and_IssuesTest's_unreadable-table_loop(1e1b5a7d);the_raise_residual_is_DW-217's_root_cause(occurrence_appended)

### DW-255: The R-7 due close of a workflow issue whose analysis waits repeats every 5 s if the product refuses it
- source: spec-9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i.md | severity: med | fix-risk: med | footprint: in-story
- evidence: CloseDue is 1 for workflow+workflow; the product refused closeissue on the SQL-made task-less shape (spec red-first run); E-46 measured a real waiting issue closed in 5.0 s
- 2026-12-05T14:25:47Z status=wontfix-theoretical owner=9-5-keep-reconciling-decisions-and-jobs-when-an-issue-waits-on-i by=cr note=real if a real waiting issue loses its task so closeissue is refused; then CloseDue stays 1 (R-5, Epic 3 A-2)
- 2026-12-05T20:52:06Z occurrence=8-6-build-the-interactive-supplier-report-as-code-opened-on-a-fr note=Epic_8_lead_smokes_2026-12-05:_install-tier_default_failed_the_license-control_row_twice(integrate-forward_run_1_and_8.6_smoke)_with_the_same_holders_ocdcontrol_1,_SYSTEM_1,'00'_1;_reruns_pass
- 2026-12-05T22:03:34Z occurrence=ci-check/epic8-run-1 note=hosted_run_47571336094_job_install:same_holders_ocdcontrol_1,_SYSTEM_1,'00'_1;job_rerun
- 2026-12-06T07:57:32Z status=resolved-by:18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=adjudication note=lu_control_seen(ci/install-tier/lib.sh)_passes_on_the_control_account's_new_unit_by_holder_id,_ignores_other_holders;tier-checks.test.sh_cases
- 2026-12-06T18:48:20Z note=mitigated_after_integrate-forward_64d3d419:Reconciler.Queues_hold_schedule(Epic_7)_now_spaces_the_due_workflow_close(merge_review_LOW_3);status_unchanged

### DW-229: web/browser/on-time.spec.ts (as kpi-tiles.spec.ts:176) states the row "Golden Oven Bakery 63.7% (186 of 292)", while AD-21 says only expected/ states an expected figure
- source: spec-5-3-show-the-on-time-figures-on-a-fresh-install-rebuilt-by-every.md | severity: low | fix-risk: low | footprint: in-story
- evidence: on-time.spec.ts:65 asserts the literal at the default as-of date; the spec Execution item requires it as the UX Fixed example row, and AD-22 lets a test name Fixed wording
- 2026-12-05T07:51:19Z status=by-design owner=5-3-show-the-on-time-figures-on-a-fresh-install-rebuilt-by-every by=cr note=spec-bound (Execution item for on-time.spec.ts); reopens only by a spec or AD-21 amendment

### DW-240: Task check 1's served value is <on-time>|<delivered>|<share>, and the contract describes Figure.value only as its raw value, so a client of listKpiTaskChecks cannot learn the encoding
- source: spec-5-2-check-task-1-against-the-readme-from-guide-step-5.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: OnTimeKpi.RowFigure builds the value as count|total|share (spec-bound); contract/common.json Figure.value: 'its raw value'; contract/** is contended (Epic 9); AD-15 holds (raw, never parsed by the screen)
- 2026-12-05T10:02:52Z status=wontfix-accepted owner=5-2-check-task-1-against-the-readme-from-guide-step-5 by=cr note=reopen_if=a client of listKpiTaskChecks reads TaskCheckRow.value as one number, or a contract story edits TaskCheckRow

### DW-243: Two lock-retry loops build a cube: Flow.Recompute.BuildCubes and BI.BuildCubes.Build; Recompute's per-cube build should call BI.BuildCubes.Build
- source: integrate-forward 2026-12-05 (525c608) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: src/OcuDocket/Flow/Recompute.cls BuildCubes loop with BuildTries/BuildPause; src/OcuDocket/BI/BuildCubes.cls Build with Tries/Pause
- 2026-12-05T11:17:38Z status=routed owner=burndown by=lead note=Rule 2 residual of the cube-build unification; needs src/OcuDocket/Flow/** (Epic 7 grant): fix once Epic 7 merged, else re-own to the next Flow story
- 2026-12-05T21:13:46Z owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=burndown note=overflow:needs_src/OcuDocket/Flow/**(Epic_7_grant):Flow.Recompute.BuildCubes_should_build_each_cube_through_OcuDocket.BI.BuildCubes.Build(one_lock-retry_loop);if_7.2_is_past_its_plan,_re-own_to_the_next_story_that_edits_Flow/Recompute.cls
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-244: Two test helpers apply the loaded declarations and build their cubes: Test.BI.DeclaredKpis.Ready (with Unready) and Test.Product.KpiFixture.Declared; tests now call both
- source: integrate-forward 2026-12-05 (525c608) | severity: med | fix-risk: low | footprint: in-epic
- evidence: ci/tier2/step-one.test.sh and Test.Api.StepOneAreasTest call Ready then Declared; KpiFixture.Load calls Declared and Ready
- 2026-12-05T11:17:38Z status=routed owner=burndown by=lead note=Rule 2: keep one helper (Declared, plus a record of created definitions for cleanup) and move every caller to it
- 2026-12-05T14:38:43Z status=resolved-by:8-3-open-iris-bi-dashboards-whose-figures-agree-with-the-tiles by=lead note=b2a710c:Test.BI.DeclaredKpis.Ready_now_notes_created_definitions_and_runs_Test.Product.KpiFixture.Declared;no_caller_runs_both;tier2_green

### DW-251: Dashboard sessions' license units are unexplained: about six sam sign-ins from one address exhausted the license (viewer 503), E-132 saw no sam unit, E-120 saw one; AD-16 says one unit per account and address
- source: spec-8-3-open-iris-bi-dashboards-whose-figures-agree-with-the-tiles.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Story 8.3 QA, throwaway stack: viewer 503 and the log line 'License limit exceeded' after about six sam sign-ins from one address, cleared by ci/stack.sh restore; E-132's dashboard tab held no sam@ unit while E-120's page session held demo@ one
- 2026-12-05T13:53:55Z status=routed owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=cr note=measure units per dashboard session from one address and the limit; amend AD-16's unit sentence if it fails (veto)
- 2026-12-06T07:57:32Z status=resolved-by:18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=adjudication note=measured:E-233_10_and_30_dashboard_sessions_from_one_address_share_one_unit(AD-16_holds);DW-251's_six-sign-in_exhaustion_not_reproduced;E-234_abandoned_unit_held_480s

### DW-258: figures() docstring lists every figure name but not sales.late-orders.on-or-before, which Story 8.4 added under the additive-only grant
- source: spec-8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: python/ocudocket/engine/figures.py figures() docstring names the figures; Story 8.4 added _late_orders_on_or_before and its call only (Design Note 13: a changed docstring line would be a removed line)
- 2026-12-05T16:58:55Z status=by-design owner=8-4-check-task-4-from-guide-step-8-and-describe-the-kpis-in-the by=cr note=Design Note 13 and the orchestrator's one-entry grant on Epic 9's file; the file's owner may add the name

### DW-264: Whether to report to the Apache Superset project how Superset 6.1 handles SQL a caller writes into a chart-data request (OcuDocket refuses it for a viewer with no account since Story 8.6's review)
- source: spec-8-6-build-the-interactive-supplier-report-as-code-opened-on-a-fr.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 8.6 QA measured it on a throwaway stack; superset/superset_config.py now refuses such SQL for a caller who is not signed in; no request shape is kept in the repository
- 2026-12-05T20:43:03Z status=decision-pending owner=burndown by=cr note=human=owner decides whether and how to report it upstream (outward-facing); the measured details are in the lead's records, not the repo
- 2026-12-05T22:47:34Z status=decision-pending owner=burndown by=unattended note=inbox=U-94
- 2026-12-18T01:36:30Z status=decision-pending owner=burndown by=unattended note=inbox=U-94(still_unanswered;outward-facing:owner)

### DW-269: Two Epic 18 test scripts exceed the 1000-line limit the feature branch added for scripts under ci/: ci/tests/demo-host-check.test.sh (1679) and ci/tests/demo-deploy.test.sh (1002); split each into files under the limit
- source: integrate-forward 2026-12-05 (merge 3698a2f) | severity: med | fix-risk: low | footprint: in-epic
- evidence: ci/static-checks.sh section 8 FAILs on the merged tree; every other static check passes
- 2026-12-05T23:14:16Z status=routed owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=integrate note=Story 18.8 touches the demo tests; split by section, same cases, same pass lines
- 2026-12-05T23:23:43Z occurrence=integrate note=ci/tests/static-checks.test.sh_unchanged-copy_row_fails_on_the_same_limit
- 2026-12-06T07:57:32Z status=resolved-by:18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=adjudication note=split_into_demo-host-check{,-install,-signal}.test.sh+lib,demo-deploy{,-checks,-update}.test.sh+lib,each_under_1000_lines;static-checks.sh_passes

### DW-270: U-82 (Epic 18 part): prepare the demo's outbound gateway allow-list for the National Weather Service feed Epic 7 builds: pass GET /gridpoints/CTP/109,38, /gridpoints/CTP/109,38/stations and /stations/<id>/observations/latest on api.weather.gov and nothing else, with the feed's generic User-Agent; the switch of the demo's weather setting waits for Epic 7's merge
- source: inbox U-82 answer 2026-12-05T10:30:21Z#248 (delegated) | severity: med | fix-risk: low | footprint: in-epic
- evidence: the gateway passes one path prefix (DEMO_WEATHER_PATH); Epic 7's weather_feed.py asks three paths
- 2026-12-05T23:17:50Z status=routed owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=lead note=prepare only; the live switch to api.weather.gov follows Epic 7's merge (Story 18.9 or a re-dispatch); mirror in demo-host/deploy and list under host_changes
- 2026-12-06T07:57:32Z status=resolved-by:18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=adjudication note=gateway_DEMO_WEATHER_SERVICE=nws_passes_only_the_3_NWS_GETs_with_generic_User-Agent;proxy.test.sh_cases;switch_waits_for_Epic_7(DW-320,Story_18.9)

### DW-318: AD-24's sentence 'the application answers 403' when no license unit is free is incomplete: the platform answers 503 on the portal's Home page, the viewer and its SVG page; the proxy now maps a viewer path's 503 to the busy page too
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: E-236 (capacity.test.sh busy): all 8 units held, the three paths answered 503; spec veto item 2 (U-95)
- 2026-12-06T06:01:20Z status=escalated owner=burndown by=harvest note=AD amendment (veto window, U7 step 2): extend AD-24's Rule to 403 or 503; runner never amends an AD; to the orchestrator
- 2026-12-06T07:43:34Z occurrence=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo
- 2026-12-06T15:17:47Z status=resolved-by:18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=owner note=AD-24_amended_2026-12-06(U-95_item_2_via_orchestrator):403_or_503_for_a_sign-in-group_page_session;busy_page_on_both

### DW-319: ./install.sh pins COMPOSE_PROFILES=bi on a first run; deploy-host.sh configure now writes an empty COMPOSE_PROFILES line so a first deploy starts the proxy; Story 18.10 adds Superset to the overlay and must replace that line and the first deploy's proxy start
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: deploy.test.sh update first failed with caddy and gateway left Created and a Superset service running
- 2026-12-06T06:01:20Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=harvest note=Superset in the demo overlay
- 2026-12-06T23:26:25Z status=resolved-by:18-10-serve-the-superset-report-read-only-on-the-demo by=adjudication note=deploy-host.sh_configure_sets_COMPOSE_PROFILES=bi_and_generates_the_Superset_secrets_mode_600;first_deploy_and_update_start_all_four_services;demo-deploy-superset_tests

### DW-320: A deploy config that drops DEMO_WEATHER_SERVICE (or empties OCUDOCKET_STEPS) after a value was deployed sends nothing, so the host keeps the earlier value
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: deploy.sh sends only the names the config sets (is_set)
- 2026-12-06T06:01:20Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=harvest note=18.9 switches the weather to nws: send the name even when empty
- 2026-12-06T07:43:34Z occurrence=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo
- 2026-12-10T06:47:24Z status=resolved-by:18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=adjudication note=deploy_always_sends_DEMO_WEATHER_SERVICE,OCUDOCKET_WEATHER_SOURCE,OCUDOCKET_STEPS;ci/tests/demo-deploy-update.test.sh(dw320_cases);live_switch_to_nws(E-257)

### DW-321: Whether the 125 s the three 65 s answers took in proxy.test.sh comes from the stand-in's listeners or from the proxy is not known
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: each reached the client with its own status and body; with a 30 s timeout they ended at 30 s with 504
- 2026-12-06T06:01:21Z status=wontfix-accepted owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=harvest note=reopen_if=a single 65 s answer through the proxy takes over 70 s

### DW-332: deploy.sh update never fetches the dataset: a package whose data/<id>/manifest.json changed (or a config naming another OCUDOCKET_DATASET) fails --install-now's dataset check on every run, so update can never deliver it
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: med | fix-risk: high | footprint: in-story
- evidence: update runs no rhost dataset; host-check.sh daily_install checks demo/dataset/<id>/ (fetched only by up's dataset step, excluded from the sync) against the new tree's manifest; a fetch before the switch would rewrite the earlier package's host copy, so after a fall-back its daily install would fail its own check
- 2026-12-06T07:43:23Z status=escalated owner=burndown by=cr note=fix needs a host dataset copy per manifest digest; latent while data/supplied/manifest.json is unchanged; 18-9 runs update next
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):an_update_notices_a_changed_dataset_by_its_checksum_and_reloads_it
- 2026-12-10T00:14:11Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:45Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=update_notices_a_changed_dataset_by_digest_and_installs_from_a_per-digest_copy;demo-deploy-dataset_test;deploy.test.sh_update_14

### DW-333: A deploy.sh update whose ssh session drops is not finished on the host: the hold keeps cron off and the lock for up to DEMO_UPDATE_HOLD_MAX (3600 s) and its expiry only turns cron on, so an update that died after update-build leaves <project>-iris on the new image and the new files under the earlier running image, and an abort that arrives while the install still runs can race it
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: med | fix-risk: high | footprint: in-story
- evidence: step_update_hold's expiry runs step_cron only; update_restore runs only from deploy.sh's fail_update or a host step's own failure; the review patched SIGPIPE, the hold clock, the journal guard and the switched-volume guard, not host-side completion
- 2026-12-06T07:43:34Z status=escalated owner=burndown by=cr note=needs host-side completion keyed on observed state (journal, DEMO_VOLUME, running image); proof needs a dropped ssh session on a real host
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):an_update_survives_a_dropped_ssh_session;it_runs_detached_on_the_host_logging_to_a_file;the_next_run_resumes_it_or_reports_it_unfinished
- 2026-12-10T00:14:12Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:45Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=one_detached_runner_per_update_with_follow/status/close;demo-deploy-detached_test;deploy.test.sh_update-drop_18

### DW-334: The demo's older stack tests pass the throwaway stack's gate password on command lines: curl -H X-OcuDocket-Gate in proxy.test.sh and deploy.test.sh, grep -vi in stack.test.sh, release.test.sh, deploy.test.sh and proxy.test.sh
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: 18.8's review moved overlay.sh open_gate and capacity.test.sh to stdin, a file descriptor or the environment; the other parts predate the spec's Never rule and use only generated local values
- 2026-12-06T07:43:34Z status=wontfix-accepted owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=cr note=reopen_if=a demo stack test runs against a non-throwaway host or on a shared multi-user machine

### DW-335: demo/units.sh repeats ci/install-tier/lib.sh lu_sample's license session text (with more fields); the Code Map's reason for the copy, that ci/ is not on the host, does not hold: ci/release-tree.sh archives every tracked file and the deploy syncs the tree
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: low | fix-risk: med | footprint: in-story
- evidence: ci/release-tree.sh uses git archive of the whole ref; units.sh's sample_text and lib.sh's lu_sample both read LUConsumed and %SYSTEM.License:UserList
- 2026-12-06T07:43:34Z status=wontfix-accepted owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=cr note=reopen_if=a change to the UserList columns or LU calls read by lu_sample or units.sh is made in one file and not the other

### DW-336: demo/tests/browser/dashboard.spec.mjs records responses only: a request of the dashboard tab that fails with no response (aborted, reset, blocked mixed content) is in no assertion
- source: spec-18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo.md | severity: low | fix-risk: low | footprint: in-story
- evidence: the spec listens to the tab's response events; Playwright reports failed requests through requestfailed, which nothing reads
- 2026-12-06T07:43:34Z status=wontfix-accepted owner=18-8-measure-10-visitors-and-the-dashboards-license-on-the-demo by=cr note=reopen_if=a render run (local or the lead's live step 2) shows a widget missing or a console network error while the spec passes

### DW-354: U-95 (owner, delegated): demo/units.sh and demo/capacity-test.py print license holders with the instance's internal addresses; mask any container or private address in their output, and make the license hold and the 30-session measurement refuse to run inside the daily install hour and prove the units are back afterwards (the 18.8 live run met both by hand)
- source: inbox U-95 answer 2026-12-06T04:14:08Z#301 | severity: med | fix-risk: low | footprint: in-epic
- evidence: capacity-test RESULT lines print holders as <account>@<address>; addendum E-240 written masked by the lead
- 2026-12-06T13:11:18Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=lead note=Story 18.10 touches the demo scripts next (units.sh MEMORY line); committed output only masked so far
- 2026-12-09T23:40:05Z status=decision-pending owner=burndown by=merge_gate note=human=Contest Planner: owner answer U-94 'decide after the contest' (nothing goes out now; Planner brings it back after Dec 27); moved to action_items
- 2026-12-10T07:05:21Z status=resolved-by:18-10-serve-the-superset-report-read-only-on-the-demo by=burndown note=delivered_by_18.10:demo/units.sh_masks_every_address_and_refuses_hold_in_the_install_window;capacity-test.py_FAIL_install-hour;spec-18-10_matrix_rows;the_2026-12-09_merge_gate_trailer_quotes_U-94(DW-264's_question)_and_looks_misapplied
- 2026-12-11T03:09:48Z status=dropped by=merge_gate note=action_item:sprint-status_action_items(DW-264;owner_U-94_decide_after_the_contest)

### DW-308: HumidityFiguresTest no longer asserts that a source holding only a current row gives no ahead figure
- source: spec-7-2-raise-the-recorded-storm-warning-as-the-product-s-issue.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 7.2 implement harvest
- 2026-12-06T03:30:22Z status=open owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=harvest note=code review: restore the assertion
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-309: HumidityTest and HumidityWarningsTest whole-list assertions depend on no other class leaving a storm-warning record
- source: spec-7-2-raise-the-recorded-storm-warning-as-the-product-s-issue.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 7.2 implement harvest
- 2026-12-06T03:30:22Z status=open owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=harvest note=code review: filter by the class's own records or pin the baseline
- 2026-12-06T04:58:05Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=bfe1555_plus_QA_and_cr_patches;tests_and_mutation_lines_in_spec-7-2_Verification

### DW-310: Mutation lines missing for DW-261, DW-268, DW-271, AC4 (iii), the 120 s bound, StormWarningKpi Step and the catalog test
- source: spec-7-2-raise-the-recorded-storm-warning-as-the-product-s-issue.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 7.2 implement harvest (Rule 19)
- 2026-12-06T03:30:22Z status=open owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=harvest note=code review closes them in-pass
- 2026-12-06T04:06:23Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=QA_demonstrated_all_seven_mutation_lines

### DW-312: ci/storm-checks.sh repeats the listing-seconds arithmetic and capture comparison that listed-install.test.sh keeps for its zz test warning
- source: spec-7-2-raise-the-recorded-storm-warning-as-the-product-s-issue.md | severity: low | fix-risk: med | footprint: in-story
- evidence: storm_record/storm_listed_checks (ci/storm-checks.sh:44-123) and the zz block of ci/tier3/listed-install.test.sh:155-200 hold the same ZDateTimeH seconds and the same 19-character capture compare; Design Note 15 covers only the two storm callers
- 2026-12-06T04:38:03Z status=wontfix-accepted owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=cr note=Rule 2 copy, weak reason; reopen_if=a change to the 120 s bound or the capture compare is made in one of the two places only

### DW-315: (unverified) The recorded storm warning once held two open product issues, each with an analysis, right after the tier baseline (ListRecorded) on a restored stack
- source: spec-7-2-raise-the-recorded-storm-warning-as-the-product-s-issue.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: cr72 stack (restored step 0 capture, then StormKpiFixture.Load/ListRecorded): IssueKpiFixture.RecordedLine read uid|issueUid|listedAt|2|2|2 (SC_Data.Issue by impactedObjectId). A second restore plus StepOne read 1|1|1 twice; installs measured exactly one issue
- 2026-12-06T04:51:08Z status=routed owner=burndown by=cr note=maybe-false; settle by counting SC_Data.Issue per impactedObjectId after ListRecorded on several restored tier stacks, and whether a reconcile soon after kpiissues raises again
- 2026-12-06T07:51:25Z owner= by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T07:51:43Z owner=7-9-epic-7-burn-down by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T09:36:32Z status=wontfix-accepted by=adjudication note=did_not_reproduce_in_three_restore-and-StepOne_runs(7.9);reopen_if=a_restore_then_ReadingsFixture.StepOne_and_IssueKpiFixture.RecordedLine_reads_an_issue_count_above_1,or_two_open_product_issues_share_the_recorded_warning's_impactedObjectId

### DW-316: storm-warning.issue.text renders {source} as the raw id recorded-sample and {dataTime} as a raw ISO instant in the product's analysis text
- source: spec-7-2-raise-the-recorded-storm-warning-as-the-product-s-issue.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: 7.2 code review note; public text in the product UI (veto window U-97)
- 2026-12-06T04:58:05Z status=routed owner=burndown by=cr-lead note=burn-down: render the source's display name and a formatted time
- 2026-12-06T07:51:25Z owner= by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T07:51:43Z owner=7-9-epic-7-burn-down by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T09:36:32Z status=resolved-by:7-9-epic-7-burn-down by=adjudication note=6a1504c_plus_cr_patches;tests_and_mutation_lines_in_spec-7-9

### DW-327: Task check 3 heads the recorded warning's rows with the shared table's 'Now' column (checks.table.now), against the Always rule that recorded data never reads 'now' and AD-20's 'recorded data read as live'
- source: spec-7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme.md | severity: low | fix-risk: med | footprint: in-story
- evidence: web/src/app/task-check (shared ocu-task-check-table) heads every check's third column 'Now'; in task check 3 it holds the recorded sample's figures; the 'recorded' pill and 'Recorded sample' line stand above. AC 2 itself says 'beside the figure now'.
- 2026-12-06T07:39:03Z status=by-design owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=cr note=U-101 keeps the planned text; reported to the lead as a wording problem; reopens only by a UX or spec amendment (a per-check column label)
- 2026-12-06T07:40:42Z status=routed owner=burndown by=adjudication note=not_by-design:Story_7.4_AC_and_AD-20_say_now_never_appears_for_a_recorded_figure;fix_the_column_header_in_the_burn-down
- 2026-12-06T07:51:25Z owner= by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T07:51:44Z owner=7-9-epic-7-burn-down by=burndown note=chartered_into_the_Epic_7_burn-down_story
- 2026-12-06T09:36:32Z status=resolved-by:7-9-epic-7-burn-down by=adjudication note=6a1504c_plus_cr_patches;tests_and_mutation_lines_in_spec-7-9

### DW-328: humidity.task.no-period 'No humid period in the live forecast for the next 48 hours.' states a length of time counted from now, against AD-15's 'Nothing shows a length of time counted from now'
- source: spec-7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme.md | severity: low | fix-risk: low | footprint: in-story
- evidence: The wording is UX-DR99's and AC 3's, verbatim; the look-ahead runs from the forecast's time (FR-22), not from now; src/OcuDocket/Text/Humidity.cls humidity.task.no-period.
- 2026-12-06T07:39:03Z status=by-design owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=cr note=U-101 keeps UX-DR99's text; reported to the lead as a UX-DR99/AD-15 tension; reopens only by a UX or spine amendment

### DW-329: README task 3 part (docs/readme/53-humidity.md) does not say its answers hold for the supplied data on the default as-of date, as the task 1 and task 4 parts do
- source: spec-7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Marks.Compared compares only on supplied/2026-12-11; 10-install.md lets a juror install another as-of date; 51-on-time.md and 58-warehouse-kpis.md say 'for the supplied data on the default as-of date'.
- 2026-12-06T07:39:03Z status=by-design owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=cr note=Design Notes 4 fixes the text and U-101 keeps it; reported to the lead as a wording problem; a one-sentence addition is new public text (veto window)

### DW-330: web/browser/humidity-task.spec.ts repeats warehouse-task.spec.ts's loop that completes steps 5 and 6 (open task check 1, run task check 2, go home) instead of a helper in web/browser/task-steps.ts (Rule 2, weak reason)
- source: spec-7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Both specs carry the same ~10-line for-loop over ontime.guide.label and lots.guide.label; task-steps.ts shares only steps 7 and 8. A helper changes two Chromium specs that run only in the --offline and --dashboards install tiers.
- 2026-12-06T07:39:03Z status=wontfix-accepted owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=cr note=reopen_if=a third browser spec completes steps 5 and 6, or the way task check 2 is run changes in one of the two copies

### DW-331: Task check 3's soft goods row through TaskCheck with expected/.../soft-goods.json present is untested, and without the file the row has no README answer and marks differs (the task never matches)
- source: spec-7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: No soft goods block exists before Epic 27 and this story may not add expected/ files; TestASoftGoodsBlockThroughTheCheckHasNoReadmeAnswerWithoutItsFile pins the file-absent half through TaskCheck; CheckRows pins the expected figure from given goods.
- 2026-12-06T07:39:03Z status=wontfix-theoretical owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=cr note=real when Story 27.2 adds soft-goods.json and a soft goods block; its tests must pin TaskCheck's fourth row with the file (mark matches)

### DW-340: After an IPM load over a running install with changed Python files, web processes that loaded the old packages refuse bridge calls (Lots, Marks) while IsReady() is 1
- source: spec-7-9-epic-7-burn-down.md | severity: med | fix-risk: high | footprint: in-story
- evidence: Bridge.Invoke keeps each process's digest; AfterInstall.StartItem restarts only production items; Api.Lots and Api.Marks call the bridge in web processes (inference, not measured)
- 2026-12-06T09:35:00Z status=by-design owner=7-9-epic-7-burn-down by=cr note=AD-1 restarts the instance after a package change; RestartItem doc; plan decision 5; README: IPM on a clean instance

### DW-341: AfterInstall's restart of live items has unguarded failure modes: a job busy past the 10 s production update leaves its item saved disabled, and two after-install runs are not serialized
- source: spec-7-9-epic-7-burn-down.md | severity: med | fix-risk: high | footprint: in-story
- evidence: Ens.Director.EnableConfigItem saves Enabled=0 before UpdateProduction (10 s, no force); Production.StopItem quits on that error without enabling again; Installer.AfterInstallJob takes no lock
- 2026-12-06T09:35:00Z status=escalated owner=burndown by=cr note=IPM repeat installs and stack reload only, not the demo; fix touches shared StopItem; pair race maybe-false
- 2026-12-06T19:53:31Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=merge_gate note=decided_by=unattended(decide):IPM_repeat_installs_and_stack_reload_only(not_the_demo);serialize_AfterInstallJob_and_re-enable_an_item_whose_update_timed_out;rehearsal_story_exercises_repeat_installs
- 2026-12-06T21:51:08Z occurrence=20-0-epic-7-deferred-cleanup by=cr note=20.0 gives the weather restart a 240 s update; a slowly sent response can still outlast it, and UpdateIfNeeded's 10 s update precedes StartWeather (unverified)
- 2026-12-08T23:37:01Z occurrence=15-2-show-humidity-rounded-down-on-every-screen by=burndown note=local_tier2_on_epic15_merged_tree_479ffc6c_and_epic16_tree_3d294bae:OcuDocket.Test.Ops.AfterInstallTest_failed_in_full_runs_(twice)_and_passed_alone;machine_under_load(4+_lanes)
- 2026-12-09T01:35:13Z occurrence=15-2-show-humidity-rounded-down-on-every-screen by=ci note=hosted_tier2_run_48188714670_on_32a78c5b_passed_AfterInstallTest(all_854_methods);the_local_red_was_load-dependent
- 2026-12-13T04:00:13Z occurrence=epic-27-hosted-49059595246 by=ci note=hosted_tier2_AfterInstallTest:TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise_ErrJobNotStopped_job_failed_to_stop_within_10s;passed_in_hosted_run_49042311376_and_local_tier2_on_the_same_code_4b0e0d12
- 2026-12-13T17:11:59Z occurrence=ci-check/epic32-run-1 by=ci note=hosted_run_49128825016_sha_f897bd1e_tier2_AfterInstallTest:TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise_ErrJobNotStopped_job_7889_failed_to_stop_within_10s;local_tier2_on_the_same_tree_passed(1109/1109)
- 2026-12-14T15:39:36Z occurrence=33-10-fix-the-first-attempt-install-failures-the-epic-s-hosted-run
- 2026-12-17T00:44:46Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=verified_by_30.5's_release_run:install-probes_job,_install-tier_--repeat_(repeat_install);red_there_reopens
- 2026-12-17T18:39:54Z occurrence=release_run_50121572341 by=ci note=ci-check/epic30-release-1_sha_ce678e69_tier2(1)_AfterInstallTest:TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise_third_UpdateProduction('the_update_passes_again')_ErrJobNotStopped_job_4467_failed_to_stop_within_10s(Ens.Director.UpdateProduction_default_timeout,no_retry);third_hosted_occurrence;not_rerun;to_orchestrator
- 2026-12-17T18:40:54Z status=routed owner=30-23-make-the-after-install-production-update-try-again-when-the by=merge_gate note=orchestrator_charter_2026-12-17(option_A;U-173_DW-170_rule):UpdateProduction_retries_a_refused_update_inside_UpdateWait
- 2026-12-17T21:45:41Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=refused_UpdateProduction_mode_RESOLVED_by_30.23(retry_only_ErrJobNotStopped,20s/try,3_tries;tests_a-e+TestTheDirectorsOwnStopRefusalIsTriedAgain;hosted_proof=30.5_release_run_2);residual_restated:Production.StopItem_leaves_an_item_saved_disabled_when_its_update_errors,and_two_AfterInstall_runs_are_not_serialized->verified_by_30.5's_release_run(install-probes,install-tier_--repeat);red_there_reopens
- 2026-12-18T01:35:52Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=residual_verified_on_release_run_50167149289(09336225):install-probes_green(36_repeat_checks),install_job's_repeat_green,tier2(1)_AfterInstallTest_green(tried_again=0);refused-update_mode_fixed_by_30.23

### DW-342: No test drives AfterInstall.StartItem's restart-failure branch (an item that does not stop or does not run again)
- source: spec-7-9-epic-7-burn-down.md | severity: low | fix-risk: med | footprint: in-story
- evidence: AfterInstallTest covers passing restarts only; ProductionTest covers an unknown item only; the start path's no-job branch has no test either
- 2026-12-06T09:35:00Z status=wontfix-accepted owner=7-9-epic-7-burn-down by=cr note=reopen_if=an install whose item fails to stop or to run again records passed, or shows no stop message

### DW-360: ci/stack.sh weather_allowed and ci/tier.sh weather_hermetic are one weather-address rule written twice (ci/hermetic.py hermetic() a third time)
- source: spec-7-10-the-live-weather-feed-reads-the-national-weather-service-on.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Story 7.10 review: the backslash refusal had to go into both shell copies; a change to one alone lets ci/stack.sh refuse what ci/tier.sh passes, or the reverse
- 2026-12-06T14:22:07Z status=wontfix-accepted owner=7-10-the-live-weather-feed-reads-the-national-weather-service-on by=cr note=reopen_if=a weather address that ci/stack.sh weather_allowed and ci/tier.sh weather_hermetic judge differently

### DW-361: With step 1 in release/steps, tier stacks run OcuDocket Weather: tier 2 ConfigTest refuses to run and WeatherTest's no-job asserts fail
- source: spec-7-10-the-live-weather-feed-reads-the-national-weather-service-on.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: ConfigTest.OnBeforeAllTests (Story 7.10 review) refuses while the item has a job, since its tests record the default address; WeatherTest asserts the item has no job before its tests
- 2026-12-06T14:22:11Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=related DW-115; stop the weather item around those classes, or keep tier stacks at step 0
- 2026-12-06T20:01:14Z occurrence=20-0-epic-7-deferred-cleanup note=Epic 7 retro R2-7: the hermetic guards rest on literals and one read after the install (tier.sh:185-199, ConfigEnv missing node, hermetic.py rules b and c, stack.sh reload); same step-1 tier-stack root, fix with 30.5
- 2026-12-17T16:07:07Z status=wontfix-accepted by=owner note=U-284_keep(2026-12-17T15:19:42Z#874):release/steps_stays_0_on_the_build_branch;the_stepped_tree_runs_in_install-readme(x64,arm64) reopen_if=a_tier_or_install_case_runs_a_tree_whose_release/steps_lists_step_1

### DW-363: U-96 read against the owner's words: seven allow-listed ExecDirectNoPriv reads still take non-constant SQL text (the frozen NOT_CONSTANT list), the area's served warnings pass through Flow.Shape.ReadRow's, and a new caller of a frozen read can pass new non-constant text with no test failing
- source: spec-7-11-the-owner-s-conditions-on-epic-7-s-weather-text-and-checks.md | severity: med | fix-risk: high | footprint: out-of-footprint
- evidence: test_lots_source.py NOT_CONSTANT pins call sites (Issues.Count, Analysis.KindOf, Reconcile.Records, Shape.ReadRow, CandidateWriter.Held/RecordListed/RecordFailed), not callers; Story 7.0 rewrote every Reconcile.Records caller and NotClosedCondition writes kpiName and objectName into SQL text; the epics.md AC scopes U-96 to reads Epic 7 added
- 2026-12-06T17:25:25Z status=escalated owner=burndown by=cr note=human=owner confirms whether U-96 covers the seven older reads; constant text there needs per-head-object SQL in Flow/Shape and Flow/CandidateWriter, off-limits to Epic 7
- 2026-12-06T19:53:31Z status=routed owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=merge_gate note=decided_by=unattended(veto):U-96's_words_cover_every_allow-listed_call,so_the_seven_older_reads_in_Flow/Shape_and_Flow/CandidateWriter_take_constant_SQL_text_and_the_test_fails_on_any_non-constant_text;Epic_10_owns_Flow;its_runner_may_move_it_to_another_unplanned_Epic_10_story_or_its_burn-down
- 2026-12-07T17:12:30Z status=routed owner=10-10-constant-sql-text-for-the-older-reads-and-the-approve-s-prog by=spec_gate note=Story_10.7_split_by_its_plan(lead_ruling_2026-12-07)
- 2026-12-06T20:01:15Z occurrence=20-0-epic-7-deferred-cleanup note=Epic 7 retro R2-12: the constant-SQL pin scans ExecDirectNoPriv only; %ExecDirect and %Prepare callers escape it (Dataset.cls:124, Cubes.cls:83, AfterInstall.cls:315)
- 2026-12-07T22:37:57Z status=routed owner=17-1-read-the-decision-log by=orchestrator note=moved_from_10-10(U-130)
- 2026-12-08T21:06:18Z status=routed owner=17-3-constant-sql-text-for-the-seven-allow-listed-reads by=orchestrator note=split_from_17.1(ruling_A,feature_7d67555a);runs_after_Epic_12_merges
- 2026-12-10T03:01:51Z status=resolved-by:17-3-constant-sql-text-for-the-seven-allow-listed-reads by=adjudication note=NOT_CONSTANT_empty;7_reads_constant_text_with_?;source_test_red_on_WriteOpen_non-constant_mutation(QA);helper-runs-caller-SQL_case;build_4efe8215

### DW-364: Committed lint data names British spellings (ci/catalogs.py BRITISH patterns, catalogs.test.sh mutants, test_catalog_spelling.py forms) although the owner rule says committed files use US spellings
- source: spec-7-11-the-owner-s-conditions-on-epic-7-s-weather-text-and-checks.md | severity: low | fix-risk: low | footprint: in-story
- evidence: a lint must name the forms it refuses; only the license form is built from pieces, because ci/static-checks.sh forbids it in the tree; the docstring's British examples were removed in review
- 2026-12-06T17:25:28Z status=wontfix-accepted owner=7-11-the-owner-s-conditions-on-epic-7-s-weather-text-and-checks by=cr note=reopen_if=the owner or a static check rules that lint data may not hold a British form
- 2026-12-06T03:25:13Z note=U-94_owner:decide_after_the_contest(after_2026-12-27);nothing_goes_out
- 2026-12-06T23:26:25Z status=resolved-by:18-10-serve-the-superset-report-read-only-on-the-demo by=adjudication note=units.sh_and_capacity-test.py_mask_private_addresses;hold_and_30-session_runs_refuse_in_the_install_hour_and_end_with_units-back;capacity_tier-1_cases

### DW-272: The stated-figure scan watches only need figures of 4 or more digits: 11 of the 15 need figures (916 and the nine daily part008 figures) could be restated in a test unnoticed
- source: spec-9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s.md | severity: low | fix-risk: med | footprint: in-story
- evidence: stated_figures keeps the 4-digit integer threshold (python/tests/test_reference_figures.py:66); a probe file stating 916 and 432 left the scan green; step 1 leaves 81 small figures unwatched under the same rule
- 2026-12-06T00:02:25Z status=wontfix-accepted owner=9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s by=cr note=reopen_if=a 3-digit need. value is found stated on a need line in python/, src/OcuDocket/ or contract/

### DW-273: Architecture addendum E-129 no longer describes the code: COLUMNS gained the sales line, forecast and bill of materials columns, and the agreement now reads the step 2a engine file
- source: spec-9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: addendum.md:247 says COLUMNS holds exactly the Story 2.2 map and that another step's engine file is not read yet; tables.py and agreement.py now differ (Epic 8's sales columns were already missing)
- 2026-12-06T00:02:26Z status=wontfix-accepted owner=9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s by=cr note=reopen_if=a plan or review cites E-129 as the current COLUMNS map; the lead may refresh the row in a bookkeeping commit

### DW-274: need._day is a fourth date-part parser beside sales._requested, deliveries._date_part and stock's inline one, with no reason stated in the spec
- source: spec-9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s.md | severity: low | fix-risk: med | footprint: in-story
- evidence: need.py _day, sales.py _requested and deliveries.py _date_part share the strip, [:10], fromisoformat shape; need's differs in raising on an empty date (the start date is required) and in the table its message names
- 2026-12-06T00:02:26Z status=wontfix-accepted owner=9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s by=cr note=reopen_if=two engine date-part readers give different answers for one cell text, or a fifth reader copies the shape
- 2026-12-06T02:20:48Z occurrence=9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov
- 2026-12-06T02:20:48Z status=wontfix-accepted owner=9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov by=cr note=reopen_if fired at 9.4 (two new copies); folded into sales._date_part with deliveries._date_part; reopen_if=a fifth reader copies the shape

### DW-275: need accepts negative forecast, bill of materials and sales line quantities: a negative line in a week with no forecast divides by zero, the others give negative need
- source: spec-9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s.md | severity: low | fix-risk: low | footprint: in-story
- evidence: probe: one open line of quantity -3 and no forecast raises ZeroDivisionError in need.basket_need; supplied data minimums are 50, 1 and 1; sales._number refuses only non-numbers
- 2026-12-06T00:02:26Z status=wontfix-theoretical owner=9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s by=cr note=real when a dataset (the Epic 21 generator or another) can hold a quantity below 0; the dataset is fixed at install

### DW-280: ci/tests/addendum.test.sh failed: the spine Conventions row 'Expected answers' held 752 characters (limit 500) after the lead's Rule 20 allowance amendment (bfc22f3)
- source: _bmad-output/implementation-artifacts/spec-9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: addendum.test.sh FAIL at 5c43c41 and 9d2a911: Conventions row 'Expected answers' 752 chars over 500
- 2026-12-06T01:49:09Z status=open owner=9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov by=harvest note=lead fix in progress: allowance moved to its own Conventions row 'Rounded figures'
- 2026-12-06T02:22:38Z status=resolved-by:9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov by=adjudication note=allowance moved to its own Conventions row 'Rounded figures' (Expected answers row restored to its ee1064a text); ci/tests/addendum.test.sh passes at f5c11d2 and after review

### DW-281: Which value the product shows where the engine and the PRD differ by one dollar: saves at 14 and 0 days as of Dec 11 work to 31,661 and 96,135 against the PRD 31,660 and 96,134
- source: spec-9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: expected.check allows 1 only for engine owners; a kind plug-in file (Stories 13.1, 16.1, 16.2) compares exactly, and contract examples, UX-DR34 copy and the README (from expected/) quote the PRD value while the screen would show the worked one
- 2026-12-06T02:20:57Z status=decision-pending owner=burndown by=cr note=product call: show the worked value or the PRD one; spine Deferred mirror (Rule 20)
- 2026-12-06T03:20:53Z status=routed owner=13-1-raise-the-shipping-rule-decision-with-what-each-minimum-days by=unattended note=declare_the_two_savings_names_in_ROUNDED_in_expected_files(13.1,16.1,16.2);PRD_values_stay;veto_U-100
- 2026-12-06T03:25:13Z note=U-100:README_and_UX_make_clear_the_two_savings_are_whole_dollars;ROUNDED_declaration_tested_in_13.1
- 2026-12-08T05:32:37Z status=resolved-by:13-1-raise-the-shipping-rule-decision-with-what-each-minimum-days by=adjudication note=ROUNDED_declaration_test(RoundedTest)+README_whole-dollar_sentence+screen_note_note.whole-dollars;PRD_values_stay_in_expected(U-100)
- 2026-12-08T06:21:21Z status=routed owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=owner note=U-134:quote_the_engine's_figures(,661,,135)_everywhere;Epic_13_README_part,catalog_test_and_13.1/13.2_AC_text
- 2026-12-08T06:21:28Z status=routed owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=owner note=U-134:quote_the_engine_figures_$31,661_and_$96,135_everywhere(corrects_the_previous_line,whose_figures_the_shell_dropped);Epic_13_README_part,catalog_test,13.1/13.2_AC_text
- 2026-12-08T17:29:50Z status=resolved-by:13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=adjudication note=U-134_applied:expected_step-2a-engine_now_holds_the_engine's_figures(31661.00,96135.00,+6_same-cause,veto_U-139);README_55,contract_examples(grant),web_fixtures,FormatterTest,13.1_AC_lines_4680/4685/4686/4690_amended;screen=README=expected;tests:test_engine_supply_ROUNDED_OFF_empty,test_reference_figures,readme_check

### DW-282: Two readers of SC_Data.PurchaseOrderLine columns: stock.unit_prices (price) and deliveries.purchase_order_lines (on order), against the spec rule of one reader per table
- source: spec-9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: Design Notes 8 records the overlap: unit_prices skip-before-read rule and pinned Epic 2 messages; both readers reject a non-number quantity, so no cell gives two answers today
- 2026-12-06T02:20:57Z status=wontfix-accepted owner=9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov by=cr note=reopen_if=the two readers treat one row differently in a figure, or a third reader of the table is added

### DW-283: supply.supply gives only totals for the covered parts on order; the window rule (supply._arrival_day) is private, so a kind listing those lines may re-apply it
- source: spec-9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Story 12.1 lists the 212 lines and picks 172; filtering deliveries.on_order by the covered parts without the window rule matches today only because every line falls inside the window
- 2026-12-06T02:20:57Z status=wontfix-accepted owner=9-4-compare-supply-with-need-day-by-day-and-find-short-parts-cov by=cr note=reopen_if=a kind or job filters on_order lines by covered parts without the horizon rule

### DW-292: A cancelled sales order line still drives need in the engine, though a cancelled purchase order line is off order (E9 F-13)
- source: epic-9-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: python/ocudocket/engine/sales.py:63-76 against deliveries.py (222f64d)
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_dataset_holds_a_cancelled_sales_order_line

### DW-293: Contract-to-engine seams: 'none' spelled two ways, a negative money value passes the checker but cannot be sent back, a negative 21-day saving has no shape (E9 F-14,F-15,F-17)
- source: epic-9-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: supply.py:186-193; contract/settings.json:57-86; contract/decisions.json:411; strip.json:653,706
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_kind_serves_a_none_figure_or_a_negative_money_or_saving

### DW-294: The readers' agreement guards only the tables side, a kind named twice gets two places, an expected file cannot assert a none figure (E9 F-18,F-24,F-25)
- source: epic-9-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: agreement.py:23-31,49-52,75-80; figures_2a.py:33-44,211-217; expected.py:70-71,122-136
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_CSV_side_error_or_a_duplicate_kind_name_or_a_none_expected_figure_appears

### DW-295: Engine modules reuse other modules' private names (about 11 uses added by Epic 9) (E9 F-19)
- source: epic-9-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: need.py:50,59,81; supply.py:67,111,132,190; figures_2a.py:56
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_refactor_of_an_Epic_2_engine_module_breaks_a_step_2a_caller

### DW-296: Duplication: the as-of date validated three ways, DATE/MONEY patterns copied, the window guard copied, _supply_figures runs supply four times (E9 F-20,F-21)
- source: epic-9-retro-2026-12-06.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: deadlines.py:19-29; items.py:54-55,93; need.py:34,88-94; figures_2a.py:96-103,142-149
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=the_as_of_rule_or_window_changes_and_one_copy_is_missed

### DW-297: Test-side formatting diverges from the product's: counts of 1,000 or more have no grouping and a whole share loses its .0 (E5 finding 6)
- source: epic-5-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci/tier2/on-time.test.sh:221-222; web/browser/on-time.spec.ts:58-62
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_dataset_gives_a_count_of_1000_or_more_or_a_whole_share

### DW-298: guideStepFault passes a step with a task and no opens, which checksLine counts and the ways do not (E5 finding 7)
- source: epic-5-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: web/src/app/guide/steps.ts guideStepFault; web/src/app/guide/progress.ts checksLine
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_guide_file_has_a_task_step_without_opens

### DW-299: on-time.spec.ts and next-expiring.spec.ts assume steps 5 and 6 are the only steps of the strip (E5 finding 8)
- source: epic-5-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: web/browser/on-time.spec.ts:111; web/browser/next-expiring.spec.ts:21-23,214,237
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_browser_spec_fails_after_another_lane_adds_a_strip_step

### DW-300: Housekeeping: README quotes two screen strings unchecked, install-probes headroom comment starts from an unexplained 45, dead name==static branch, PurchaseOrderOf orders NULL first, a suppressed stack.sh ls error (E5 finding 12)
- source: epic-5-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: docs/readme/51-on-time.md:3; ci.yml:195-202; ci/tests/package-files.test.sh:278; BI/OnTime.cls:69; ci/install-tier/on-time.sh:110
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=the_catalog_strings_change_or_a_stack_is_left_after_on-time.sh

### DW-301: The install's promise that Superset never stops OcuDocket's install is narrower than the code: the port pin, secret generation and chmod of .env die before the instance starts (E8 finding 6)
- source: epic-8-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: install.sh:276-291
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=an_install_stops_on_a_Superset_step

### DW-302: Cube builds swallow SQL errors and an empty as-of date, so a KPI reads 0 with no error (E8 finding 7)
- source: epic-8-retro-2026-12-05.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: BI/SalesOrders.cls:57-77, BI/SalesLines.cls, BI/SupplyShipments.cls, BI/Dates.cls
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_warehouse_KPI_reads_0_where_the_engine_reads_nonzero

### DW-303: Engine and cubes treat irregular rows differently; a product uid that is not a figure name raises ValueError and aborts every step 1 figure (E8 finding 8)
- source: epic-8-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: python/ocudocket/engine/sales.py:31-39,56-66; figures.py:70-74
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_dataset_holds_a_product_uid_that_is_not_a_figure_name_or_two_uids_differing_by_case

### DW-304: Report and dashboard edges: top-10 tie with no second sort key, list stops at 1,000 rows silently, Expired pivot untested on no expired lot, README same-figures claim, hard-coded viewer folder, ExpiredStockKpi third name unchecked, stack.sh up --bi on a non-bi stack, shared BI work sets, admin reset on each Superset start (E8 finding 11)
- source: epic-8-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: superset/report/charts/*; BI/Dashboards.cls:17; docs/readme/58-warehouse-kpis.md:7; Text/Warehouse.cls:53; Ops/KpiDeclaration.cls:114-117; ci/stack.sh:461-466; BI/SalesOrders.cls:45-53
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_tie_at_tenth_place_or_more_than_1000_late_shipments_or_no_expired_lot_in_a_dataset

### DW-305: The build-time caches may never be used: %OnBuildCube may run only on the asynchronous build paths while Product/Cubes builds synchronously (E8 finding 12, unmeasured)
- source: epic-8-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Product/Cubes.cls:101
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=a_cube_build_exceeds_its_budget_on_a_larger_dataset

### DW-306: ci/install-tier/bi.sh holds two stories and three review passes in 998 lines; split it by story (E8 aggregate view)
- source: epic-8-retro-2026-12-05.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci/install-tier/bi.sh 998 lines
- 2026-12-06T03:26:23Z status=wontfix-accepted owner=10-0-epic-9-deferred-cleanup by=x0 note=excluded from 10.0: LOW, latent on the supplied data, outside Epic 10's area;reopen_if=the_next_story_that_edits_bi.sh

### DW-307: A job with no plan can be served asksFirst without confirm (E9 F-16)
- source: epic-9-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: items.py:54,414-416; Shape.cls:457
- 2026-12-06T03:26:23Z status=routed owner=10-6-confirm-a-job-through-the-change-item by=x0 note=Story 10.6 AC: a job with no plan has no Confirm; pin the served shape there
- 2026-12-07T16:49:15Z status=resolved-by:10-6-confirm-a-job-through-the-change-item by=adjudication note=Shape.JobOf_asksFirst_false_without_plan;area_and_command_refuse_not-open;pinned_StripAreaTest,ShapeTest,ConfirmTest(fb796205+review)

### DW-317: The contract tie checks deadline and moneyAtRisk.value only, so a decision example's moneyAtRisk.text or deadlineText can drift from expected/
- source: spec-10-0-epic-9-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-story
- evidence: test_reference_figures.decision_differences compares deadline and moneyAtRisk.value; a drifted text such as $343,457.55 equals no watched figure, so the scan stays green
- 2026-12-06T05:27:36Z status=by-design owner=10-0-epic-9-deferred-cleanup by=cr note=Design Notes 3(g) limits the tie to deadline and value; reopens only by spec amendment

### DW-326: The Catch paths of Executor.Apply and Executor.PutBack (an exception instead of a returned status) have no test
- source: spec-10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and.md | severity: med | fix-risk: low | footprint: in-footprint
- evidence: ExecutorFixture only returns an error status from Call; deleting either Catch leaves every test green; a throwing seam with one case in the apply and one in the put-back settles it
- 2026-12-06T07:35:13Z status=open owner=10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and by=harvest note=in-story; QA adds the throwing-seam cases
- 2026-12-06T08:22:17Z status=resolved-by:10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and by=adjudication note=QA_ExecutorTest.TestAnExceptionInTheApplyOfRowKPutsTheRowsBeforeItBack_and_TestAnExceptionInAPutBackStopsChangesAndKeepsTheJournalRows;both_Catch_mutations_red;CR_confirmed

### DW-338: AD-10 and AD-11 do not state the changes-stopped behavior Story 10.1 built: a stopped press has no record, and feed commands and the reconcile still run
- source: spec-10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: AD-10: a press starts with its record (only AD-9's check refuses with none); AD-11: no further command is accepted after a failed put-back. Press.Run refuses before Store.Press.Begin (FR-10: no channel accepts a change), and Changes.Handle still runs feed commands and the reconcile
- 2026-12-06T08:11:58Z status=escalated owner=burndown by=cr note=amend AD-10/AD-11 to FR-10 wording (stopped press: no record; feeds, reconcile go on) or refuse all in Changes.Handle (contended)
- 2026-12-08T03:53:25Z status=decision-pending owner=burndown by=unattended note=inbox=U-132
- 2026-12-08T03:58:22Z status=resolved-by:10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and by=owner note=U-132:AD-10_and_AD-11_amended_to_FR-10_wording(docs_only)

### DW-343: The log scope check (ci/tests/log-scope.test.sh) matches the spellings the spec names; other forms of reaching the log table (open then save, a global Set or Kill, a $ClassMethod by variable, a multi-line DELETE) pass it
- source: spec-10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision.md | severity: low | fix-risk: med | footprint: in-footprint
- evidence: ci/tests/log-scope.test.sh:41-49; no such caller exists today
- 2026-12-06T09:55:01Z status=wontfix-accepted owner=10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision by=harvest note=reopen_if=a_class_other_than_DecisionLog_and_the_change_item_commands_reads_or_writes_DecisionLog_or_its_globals
- 2026-12-06T10:15:59Z occurrence=10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision

### DW-344: A command that writes the decision log inside its own transaction loses the failure entry when it rolls back; the writer saves in the caller's transaction
- source: spec-10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision.md | severity: med | fix-risk: low | footprint: in-footprint
- evidence: DecisionLog.Write saves in the caller's transaction; Approve and later commands must write a failed or not-put-back entry after their rollback
- 2026-12-06T09:55:01Z status=routed owner=10-5-approve-a-decision-applied-all-or-nothing-and-logged by=harvest note=the Approve command writes the failure entry after its rollback, pinned by a test
- 2026-12-07T06:41:21Z status=resolved-by:10-5-approve-a-decision-applied-all-or-nothing-and-logged by=adjudication note=no_transaction_in_the_Approve_path;the_failed_or_not-put-back_entry_is_written_after_the_executor_returns;pinned_in_ApproveTest(mutation:wrap_the_write_in_a_transaction->red)

### DW-347: A done action whose entry DecisionLog.Write refuses after Executor.Apply (record no longer open or settled, a who no sentence may show, text over its length, a shaping error) is left with no log entry; the writer offers no check before the plan runs
- source: spec-10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Write validates and builds the copy only when it writes and keeps nothing on a refusal; the Approve command calls it after Executor.Apply (AD-9 order)
- 2026-12-06T10:15:53Z status=routed owner=10-5-approve-a-decision-applied-all-or-nothing-and-logged by=cr note=Approve checks the entry and Shape.Copy before Apply, or logs a failed entry when Write refuses; pinned by a test
- 2026-12-07T06:41:21Z status=resolved-by:10-5-approve-a-decision-applied-all-or-nothing-and-logged by=adjudication note=DecisionLog.Check_runs_before_Executor.Apply,so_an_entry_Write_would_refuse_is_caught_before_any_change;pinned_in_ApproveTest/DecisionLogTest;only_a_storage_fault_on_the_final_save_remains(theoretical)

### DW-348: DecisionLog.Entries and Settled walk every number from the counter down and open each row; the DecisionIndex the spec adds is never read
- source: spec-10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision.md | severity: low | fix-risk: low | footprint: in-story
- evidence: src/OcuDocket/Store/DecisionLog.cls Entries and Settled; Story 10.4 will call Settled for each settled decision it serves; fine at demo size (a restore empties the log)
- 2026-12-06T10:15:59Z status=wontfix-accepted owner=10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision by=cr note=reopen_if=a_v1_log_or_v1_decisions_call_takes_over_1s_on_a_stack_holding_the_demos_entries

### DW-349: A not-done (failed or not-put-back) log entry still serves the plan's record, though its effect says the action failed
- source: spec-10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision.md | severity: low | fix-risk: low | footprint: in-story
- evidence: src/OcuDocket/Api/Log.cls Shown serves record for every entry that has one; the sample's failed entries carry none, so no test covers it
- 2026-12-06T10:15:59Z status=by-design owner=10-2-keep-the-decision-log-with-the-copy-of-each-settled-decision by=cr note=spec: record is served only when the entry has one, as stored; Story 10.5 decides whether a failed press passes one

### DW-351: E8 finding 9's other places still match by name: the OcuDocketSalesLines basket level is the product's name (two products with one name are one basket), and the Superset report groups by supplier name
- source: spec-10-8-epic-9-deferred-cleanup-part-2-the-on-time-members-and-the-r.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: src/OcuDocket/BI/SalesLines.cls BasketName; superset late_supplier_shipments dataset; AC 10.8 names the on-time read only
- 2026-12-06T11:49:34Z status=wontfix-accepted owner=10-8-epic-9-deferred-cleanup-part-2-the-on-time-members-and-the-r by=harvest note=reopen_if=a_loaded_dataset_holds_two_products_or_two_suppliers_with_one_name

### DW-352: A repeat install over a sales order line at another price stops with 'the reference figures could not be worked out' (stock.py two prices), not the figure message
- source: spec-10-8-epic-9-deferred-cleanup-part-2-the-on-time-members-and-the-r.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Epic 2 R-4; not measured; no planned action changes a price (inference)
- 2026-12-06T11:49:34Z status=wontfix-accepted owner=10-8-epic-9-deferred-cleanup-part-2-the-on-time-members-and-the-r by=harvest note=reopen_if=a_story_plans_an_action_that_writes_a_sales_order_line_price

### DW-365: The public docs/architecture.md says loading a dataset is the one thing with no REST call, and its decision diagram leaves out the wait for workflow action triggered and the report
- source: spec-10-3-raise-each-decision-through-the-product-s-issue-flow-ready-t.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: docs/architecture.md:93 names one exception; AD-8 names two (the analysis record, DW-182, and the report through WorkflowActionStatus, U-103); the diagram at :56-73 has no report step
- 2026-12-06T18:19:34Z status=escalated owner=burndown by=cr note=public text not in the UX or PRD (veto window), outside Epic 10's footprint; for the decision sheet
- 2026-12-08T03:53:25Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=unattended note=decide:docs/architecture.md_text_fix(datasets_REST_sentence;decision_diagram_wait_and_report)
- 2026-12-14T05:17:48Z status=routed owner=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=orchestrator note=split_to_Story_30.6(Planner_delegation_2026-12-14:Epic_30_early_start,wording_only)
- 2026-12-14T07:09:50Z status=resolved-by:30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=adjudication note=docs/architecture.md_Documented_calls_names_three_things_with_no_REST_call(loader,analysis_record,workflow-action_report);decision_diagram_adds_the_wait_and_the_report;pinned_by_wording-readme_architecture_check(diagram_no_semicolon_or_hash)
### DW-313: .github/workflows/ci.yml timing notes do not record Story 11.1's 52 gallery tests (static job) or its stack spec in --screen (install-probes), which spends the note's 'next browser spec' reserve
- source: spec-11-1-show-the-decision-list-on-the-home-view.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci.yml L15-18 and L199-219 keep a measured per-story record; Story 11.1 added web/components/decision-list.spec.ts (52 tests) and browser/decision-list.spec.ts to --screen without a line
- 2026-12-06T04:43:29Z status=wontfix-accepted owner=11-1-show-the-decision-list-on-the-home-view by=cr note=reopen_if=a hosted static or install-probes run nears its timeout-minutes, or a later story counts the next-browser-spec reserve again
- 2026-12-13T10:52:16Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=owner note=Ple_nner_audit_2026-12-13he_basis
- 2026-12-14T03:19:40Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=adjudication note=ci.yml_limit_re-based_by_Story_3.5_rule_with_every_term_in_the_comment(tier3_157,install-probes_154,static_basis_31.6);package-files.test.sh_pins_and_mutants_red(spec_Verification)

### DW-314: ci/install-tier/screen.sh repeats its 15-line stack-spec run block once per browser spec (five now, with decision-list.spec.ts); later Epic 11 stack specs would copy it again
- source: spec-11-1-show-the-decision-list-on-the-home-view.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: screen.sh L216-293: kpi-tiles, next-expiring, task-check, guide and decision-list blocks differ only in spec name, log name and pass text; a helper over the five is more than a two-way door
- 2026-12-06T04:43:32Z status=wontfix-accepted owner=11-1-show-the-decision-list-on-the-home-view by=cr note=reopen_if=a later story copies the block again, or one block's pass check (exit code, file name, skipped) diverges from the others

### DW-322: Opened decision: a failed refetch (500 or refused) swaps the drawn decision for the failure notice and drops the reader's selection
- source: spec-11-2-open-a-decision-to-read-its-facts-options-reason-and-assumpt.md | severity: low | fix-risk: med | footprint: in-story
- evidence: decision-view maps any failed versionedLoad load to the failure notice; the spec Load fails row has no first-load limit; Epics 4.2 and 4.3 rule the same for their areas
- 2026-12-06T06:42:39Z status=by-design owner=11-2-open-a-decision-to-read-its-facts-options-reason-and-assumpt by=cr note=spec-bound: Load fails row; 4.2/4.3 rule a failed refetch shows the notice; a change needs one UX ruling for all areas

### DW-323: Opened decision: focus on a radio or Approve falls to the page body when a refetch turns it read-only or changes stop
- source: spec-11-2-open-a-decision-to-read-its-facts-options-reason-and-assumpt.md | severity: low | fix-risk: med | footprint: in-story
- evidence: option-block drops the radio when read-only and Approve when not approvable; nothing moves focus, so the browser leaves it on the body
- 2026-12-06T06:42:39Z status=by-design owner=11-2-open-a-decision-to-read-its-facts-options-reason-and-assumpt by=cr note=EXPERIENCE Where focus goes: the screen never moves focus (owner); 11.4 press meets the same case

### DW-324: Opened decision: a reload or Forward to a scrolled decision lands at the top, as its first load does not hold the app unstable
- source: spec-11-2-open-a-decision-to-read-its-facts-options-reason-and-assumpt.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: ScrollKeeper.place applies the kept position after app.whenStable; getDecision is untracked, so the position is clamped to a page holding only the loading line
- 2026-12-06T06:42:39Z status=wontfix-accepted owner=11-2-open-a-decision-to-read-its-facts-options-reason-and-assumpt by=cr note=reopen_if=a browser test reloading an opened decision scrolled past the first view finds scrollY 0

### DW-325: Effect line can wrap at its arrow: decision-detail.effect.shown has plain spaces where the Decision mockup has no-break spaces
- source: spec-11-2-open-a-decision-to-read-its-facts-options-reason-and-assumpt.md | severity: low | fix-risk: low | footprint: in-story
- evidence: mockups/key-decision.html writes before&nbsp;arrow&nbsp;after; the catalog uses ordinary spaces, so a long served line may end or start with the arrow
- 2026-12-06T06:42:39Z status=wontfix-accepted owner=11-2-open-a-decision-to-read-its-facts-options-reason-and-assumpt by=cr note=reopen_if=a gallery check at 1024 px shows an effect line breaking at its arrow (no-break trades against 200% text)

### DW-337: The opened decision scrolls the page sideways at 320 px (page 453 px wide): option blocks, the deadline field and the 348 px note column do not reflow
- source: spec-11-3-open-the-rows-behind-a-main-number-in-place.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: 11.3 implement: gallery 320 px measure; web/src/app/decisions/{option-block,decision-detail}.component.css
- 2026-12-06T07:58:08Z status=routed owner=11-4-approve-with-a-large-amount-step-progress-and-a-plain-result by=harvest note=11.4 touches option-block's action row and decision-detail; make the opened decision fit 320 px with no page scroll, pinned by a gallery test
- 2026-12-06T10:15:05Z status=resolved-by:11-4-approve-with-a-large-amount-step-progress-and-a-plain-result by=adjudication note=below_48rem_the_note_track_drops_under_main(decision-detail/option-block_css);gallery_320-767px_sweep_scrollWidth<=viewport(guide_hidden;guide-on_overflow_is_DW-346)

### DW-339: ocu-figure-rows is not consumable unchanged by Story 11.5's job row: no outside open, an always-drawn container, the table tied to its link
- source: spec-11-3-open-the-rows-behind-a-main-number-in-place.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: 11.5 AC: pressing the row or its link opens figure-rows under the action line with no container; figure-rows binds link and table in one in-place, expanded is protected, .box always drawn
- 2026-12-06T08:15:06Z status=routed owner=11-5-show-jobs-the-pack-first-list-and-the-storm-warning-in-to-do by=cr note=additive figure-rows inputs (outside open, bare look, table under the action line); 11.5's plan shapes them
- 2026-12-06T11:44:02Z status=resolved-by:11-5-show-jobs-the-pack-first-list-and-the-storm-warning-in-to-do by=adjudication note=figure-rows/in-place_gained_additive_inputs(no_own_link,no_box,region_id,two-way_open);job_row_opens_rows_from_row_or_link_under_action_line;callers_unchanged(in-place-callers.spec.ts,shared-components.spec.ts)

### DW-345: A press in flight is not visible to the other actions: an action started during an Approve (11.6 Confirm, Epic 16 settings change) moves ChangedFigures.epoch and the Approve answer is dropped with no notice, mark or guide event
- source: spec-11-4-approve-with-a-large-amount-step-progress-and-a-plain-result.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: approve-press.ts send() returns when changed.epoch() moved; ApprovePress.busy lives in decisions/ and ChangedFigures exposes no in-flight signal; reachable once the strip holds Confirm on the home view the back-link leads to during a press
- 2026-12-06T10:00:34Z status=routed owner=11-6-confirm-a-job-in-its-row-with-progress-and-its-result by=cr note=11.6 plans how Confirm and Approve exclude each other (one press at a time) before calling actionStarted
- 2026-12-06T13:20:14Z status=resolved-by:11-6-confirm-a-job-in-its-row-with-progress-and-its-result by=adjudication note=shell_PressLock_held_by_Approve_and_Confirm_send_to_answer;released_on_every_answer_path;epoch-drop_only_on_reset(press-lock.spec.ts,strip.spec.ts)

### DW-346: Epic 4's guide strip is wider than a 320 px page with the guide on (its Next line 327 px, its push button 367 px), so the opened decision still scrolls sideways at 320 px in the default setup
- source: spec-11-4-approve-with-a-large-amount-step-progress-and-a-plain-result.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 11.4 measured it (Auto Run Result, residual risks); the DW-337 gallery sweep passes only with ocuGuide(false); the fix is in web/src/app/guide/**, which Epic 11 may only import
- 2026-12-06T10:00:38Z status=escalated owner=burndown by=cr note=decision sheet: route to a story that may edit Epic 4's guide strip; DW-337's own causes (blocks, deadline, note column) are fixed in 11.4
- 2026-12-06T15:38:48Z status=routed owner=19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=merge_gate note=decided_by=unattended(decide):Story_19.1_edits_the_guide;reflow_the_guide_strip(Next_line,push_button)_to_fit_a_320px_page_with_the_guide_on
- 2026-12-12T23:21:23Z status=resolved-by:19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=adjudication note=delivered in bff1e97e plus review patches: FE-2 row wrap and .step nowrap removal; gallery 320/375 px and stack tests at step 1 and on the opened decision green

### DW-350: ocu-todo-strip repeats decision-list's PendingTasks hold (release, done, effect, onDestroy) instead of one shared shell helper
- source: spec-11-5-show-jobs-the-pack-first-list-and-the-storm-warning-in-to-do.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: strip/todo-strip.component.ts constructor repeats decisions/decision-list.component.ts:58-66 (8 lines); the spec says 'as decision-list does' and gives no reason for a copy over an exported helper in shell/versioned-load.ts
- 2026-12-06T11:41:39Z status=wontfix-accepted owner=11-5-show-jobs-the-pack-first-list-and-the-storm-warning-in-to-do by=cr note=reopen_if=grep 'PendingTasks).add' in web/src/app (non-spec) finds a third hold until a first answer

### DW-353: Sam's screen minimum-days change must hold the shell's PressLock (web/src/app/shell/press-lock.ts) like Approve and Confirm, so no two presses are in flight and no answer is dropped
- source: spec-11-6-confirm-a-job-in-its-row-with-progress-and-its-result.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: 11.6 plan Design Notes (a): PressLock is held by Approve and Confirm from send to answer; the epoch-drop rule then applies only to resets
- 2026-12-06T11:58:03Z status=routed owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=spec_gate note=Epic 16's screen press takes the same lock (DW-345 follow-on); the orchestrator writes the DW bullet on Story 16.3 post-merge
- 2026-12-08T19:04:24Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=SettingsPress_sends_through_PressLock.run(press-lock.ts);settings-panel.spec+components/settings.spec

### DW-355: confirmAnswers test 'no two answers share an object' cannot fail: every derived answer replaces data, effect and moved with fresh literals
- source: spec-11-6-confirm-a-job-in-its-row-with-progress-and-its-result.md | severity: low | fix-risk: low | footprint: in-story
- evidence: web/tools/contract-examples.test.mjs:253; deleting every structuredClone in confirmAnswers leaves all three assertions green (the other fields are strings)
- 2026-12-06T13:19:11Z status=wontfix-theoretical owner=11-6-confirm-a-job-in-its-row-with-progress-and-its-result by=cr note=real only if a derived Confirm answer keeps a nested object of applied (its effect or moved array)

### DW-356: Root press and notice state (ConfirmPress, ApprovePress, HomeNotice, ChangedFigures marks) outlives a sign-out: a new sign-in in the same tab shows it again
- source: spec-11-6-confirm-a-job-in-its-row-with-progress-and-its-result.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Session.signOut clears tokens without a reload; ChangedFigures.epoch moves only on an action or a reset, and the same resetNumber is read after sign-in
- 2026-12-06T13:19:11Z status=wontfix-accepted owner=11-6-confirm-a-job-in-its-row-with-progress-and-its-result by=cr note=reopen_if=a second account can sign in on one screen, or a pre-sign-out notice or mark is seen after a new sign-in

### DW-357: The press machinery Approve and Confirm share has no shared home: ConfirmPress repeats the ApprovePress skeleton and the strip imports press parts from decisions/
- source: spec-11-6-confirm-a-job-in-its-row-with-progress-and-its-result.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: confirm-press.ts repeats asking/pressed/current/agree/back/clear/send/failed (about 40 lines, Decided (b) says 15); imports refused, stopped, PressView, HomeNoticeValue, ocu-approve-notice from decisions/
- 2026-12-06T13:19:11Z status=wontfix-accepted owner=11-6-confirm-a-job-in-its-row-with-progress-and-its-result by=cr note=reopen_if=Story 16.3 settings press imports press parts from web/src/app/decisions/ or copies the ApprovePress skeleton
- 2026-12-08T18:49:03Z occurrence=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree
- 2026-12-08T18:49:03Z status=routed owner=burndown by=cr note=reopen_if fired: 16.3 SettingsPress imports press parts from decisions/ and copies the skeleton; med at 3 copies (A-1)
- 2026-12-08T19:15:03Z status=decision-pending owner=burndown by=burndown note=to_x0:route_to_an_Epic_12_story_after_12.3's_split_(decisions/,strip/,shell/_press_home;Epic_11_retro_A-1);recommended:routed_to_that_story
- 2026-12-09T19:53:52Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=unattended note=decision_sheet_Epic_16:Epic_12_closes_before_this_reaches_it;Epic_17_burn-down_takes_it(holding_key_17-2)
- 2026-12-10T08:20:05Z status=routed owner=17-7-epic-17-burn-down by=burndown note=chartered_into_Epic_17_burn-down_story_17.7
- 2026-12-10T10:59:40Z status=wontfix-accepted by=adjudication note=not_started_in_17.7(time,hold_3);three_press_services_share_a_skeleton_by_copy;reopen_if=a_press_defect_fixed_in_one_of_ApprovePress/ConfirmPress/SettingsPress_is_found_again_in_another,or_a_fourth_press_service_is_added

### DW-358: While a Confirm progress line stands, the job's See the lots link is not drawn (it lives in the action line the progress line replaces)
- source: spec-11-6-confirm-a-job-in-its-row-with-progress-and-its-result.md | severity: low | fix-risk: low | footprint: in-story
- evidence: job-row.component.html draws the action line only when press kind is not progress; QA pinned it in strip.spec.ts (what the rows keep while a press runs)
- 2026-12-06T13:19:11Z status=by-design owner=11-6-confirm-a-job-in-its-row-with-progress-and-its-result by=cr note=spec task and DESIGN L976: progress replaces the action line; the rows still open and close by the row press

### DW-359: After a refused Confirm, Confirm stays in the row while the strip still serves the job open
- source: spec-11-6-confirm-a-job-in-its-row-with-progress-and-its-result.md | severity: low | fix-risk: low | footprint: in-story
- evidence: job-row confirmable ignores a refused press view; QA pinned it in strip.spec.ts (keeps Confirm in a refused job's row)
- 2026-12-06T13:19:11Z status=by-design owner=11-6-confirm-a-job-in-its-row-with-progress-and-its-result by=cr note=spec Confirm-place order and EXPERIENCE Conflict (row as it now stands); a later press is a new human press
### DW-284: The KPI reader item refuses every message that is not a KPI read of the exact shape, with each refusal tested, and never reads the loaded declarations; if OcuDocket's KPI names share a fixed prefix (Ocu), it also refuses a read whose KPI name lacks it, as a tested constant check (else the story says why not)
- source: inbox U-84 (owner delegation) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: U-84 condition on Story 8.3's reader (merged)
- 2026-12-06T03:25:12Z status=routed owner=16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=merge_gate note=owner condition U-84
- 2026-12-08T08:07:30Z status=resolved-by:16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=adjudication note=KpiReader.WellFormed+KpiGate.Read([])_local;Ocu_prefix_is_Kpis.NamePattern;KpiReaderTest_17_methods,10_red_under_mutation

### DW-285: A compared task check with no rows reads as no data, not as matching (Story 8.4 made it a mismatch; the owner asks for 'no data') before the release
- source: inbox U-83 (owner delegation) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: U-83 on Epic 5 retro finding (zero-row task check)
- 2026-12-06T03:25:12Z status=routed owner=16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=merge_gate note=owner condition U-83
- 2026-12-08T08:07:30Z status=resolved-by:16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=adjudication note=marks.py_task_matches_None+checkSummary_noData+guide_line;spine_Task_check_rows_amended;test_marks+task-check.spec_red_under_mutation

### DW-286: OcuCandidate's detail JSON holds only message keys and typed numbers, never free text from a request or the product; an item whose detail would pass the measured length is refused with a stated cause, never cut; a test writes an item at the limit and one over it
- source: inbox U-81 (owner delegation) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: U-81 condition on Story 9.2's OcuCandidate (merged)
- 2026-12-06T03:25:12Z status=routed owner=10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and by=merge_gate note=owner condition U-81
- 2026-12-08T02:42:57Z status=resolved-by:10-0-epic-9-deferred-cleanup by=burndown note=delivered_by_Story_10.0(36c69c1):items.py_refuses_text_in_stored_parts;CandidateWriter_refuses_a_string_over_its_maxLength_with_uid,attribute,lengths;CandidateDeclarationsTest.TestTheDetailRoundTripsAtItsLength...+TestTheWriterStoresADetailOfItsLengthAndRefusesOneOverIt...;the_entry_reached_this_ledger_only_after_10.0_adjudicated(missed_gate)

### DW-287: A failed cube build stops warning candidates in Recompute.Apply (Epic 8 retro, first item): fix before Epic 18's demo work
- source: inbox U-92 (owner delegation) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: U-92 on Epic 8 retro
- 2026-12-06T03:25:12Z status=routed owner=10-1-apply-a-change-plan-all-or-nothing-through-the-executor-and by=merge_gate note=owner condition U-92, priority before Epic 18 demo
- 2026-12-06T03:30:50Z status=routed owner=7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=merge_gate note=moved_from_epic-10:Recompute.cls_held_by_epic-7_(DW-243_edit_kept);fix_in_7.2_rework_or_burndown
- 2026-12-06T18:48:42Z status=resolved-by:7-2-raise-the-recorded-storm-warning-as-the-product-s-issue by=adjudication note=fixed_in_7.2_CR(U-92):RecomputeTest.TestAFailedCubeBuildSt..._red-first_mutation;holds_on_the_merged_tree(tier2_70/629_pass)

### DW-288: README: the 113 late-orders sentence stays behind its expected marker and names the as-of date it counts from; the demo sentence names only the shared account, never its password or the gate password
- source: inbox U-86 (owner delegation) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: U-86 condition on Story 8.4's README part (merged)
- 2026-12-06T03:25:13Z status=routed owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=merge_gate note=owner condition U-86
- 2026-12-17T00:42:13Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=113_sentence_opens_'As_of_Friday,_December_11,_2026,'_behind_its_marker;demo_sentence_names_no_password(test_readme_required_parts_pins_both)

### DW-289: README Superset part: only what opens and what decision it supports; no figure that is not behind an expected marker
- source: inbox U-90 (owner delegation) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: U-90 condition on Story 8.6's README part (merged)
- 2026-12-06T03:25:13Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=merge_gate note=owner condition U-90
- 2026-12-08T15:26:48Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=orchestrator note=owner_2026-12-08:any_README_Superset_text_describes_a_product_feature_never_the_BI_bonus;BI_part_only_if_the_Tableau_stretch_ships(Story_30.1_amended)
- 2026-12-14T05:17:48Z status=routed owner=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=orchestrator note=split_to_Story_30.6(Planner_delegation_2026-12-14:Epic_30_early_start,wording_only)
- 2026-12-14T07:09:50Z status=resolved-by:30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=adjudication note=docs/readme/15-superset.md_says_only_what_opens(read-only_report),its_late_rule(incl_no_requested_date)_and_the_one_decision;no_engine_figure(at_most_ten=chart_row_limit);pinned_by_wording-readme_superset_check_and_superset-report.test.sh

### DW-290: Superset on the demo and locally: Public role has no SQL Lab, dataset or database pages, other dashboards, table export or write (U-89); local installs bind Superset to 127.0.0.1; the BI role has SELECT on SC_Data.SupplyShipmentLine only beyond its other two tables, and a test lists its grants and fails on any other table or write (U-88); one test per refusal (not a table dataset, an expression not a column, own WHERE or HAVING) shows 403 for a caller not signed in, and one shows the report's charts and filter still answer (U-91); the demo's outside check proves an anonymous visitor reaches only this report
- source: inbox U-88,U-89,U-91 (owner delegation) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: U-88/U-89/U-91 conditions on Stories 8.5-8.6 (merged)
- 2026-12-06T03:25:13Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=merge_gate note=owner conditions U-88, U-89, U-91
- 2026-12-06T23:26:25Z status=resolved-by:18-10-serve-the-superset-report-read-only-on-the-demo by=adjudication note=Public_role_read-only_for_the_one_report,SQL_Lab_off,127.0.0.1_bind_locally;BiReaderRoleTest_lists_grants;one_test_per_refusal(403)+report_charts_and_filter_answer;superset.test.sh_refusals

### DW-291: The humidity tile always says in words which reading it shows (live, live but stale, or recorded) with its time, and a test covers each of the three; the weather install stop message follows the public-text rules
- source: inbox U-87 (owner delegation) | severity: med | fix-risk: low | footprint: in-epic
- evidence: U-87 condition
- 2026-12-06T03:25:13Z status=routed owner=7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal by=merge_gate note=owner condition U-87
- 2026-12-06T18:48:42Z status=resolved-by:7-4-show-humidity-on-its-tile-with-its-source-and-time-live-stal by=adjudication note=U-87:the_tile_says_now/stale(Last_reading)/Recorded_sample_with_pills_and_Weather_data_from_plus_date_and_time;one_humidity-tile.spec.ts_test_per_state;AfterInstall.WeatherMessage_passes_catalogs.py(public-text)

### DW-311: flake: web/browser/next-expiring.spec.ts:255 (task check 2, step 6 reads done) did not find ocu-guide-strip ocu-status-pill within 5 s on a hosted runner; passed on an unchanged rerun
- source: ci run 47603023325 attempt 1 | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: hosted install-probes attempt 1 failed, attempt 2 passed on the same head 027c223
- 2026-12-06T04:18:10Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=merge_gate note=flake; raise its wait or wait for the strip before reading; check in 30.3's browser pass
- 2026-12-13T10:52:16Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=owner note=Planner_audit_2026-12-13uled_fix_before_Epic_30;moved_from_30.3
- 2026-12-13T15:36:20Z status=resolved-by:33-3-close-the-install-and-python-unit-flakes by=adjudication note=already_fixed_by_Story_17.0_(0ccd554a):_all_three_occurrences_on_heads_without_it;_nine_install-probes_jobs_since_green;_re-proved_on_--screen_with_OCD_SCREEN_CPU_RATE=6_(a_browser_CPU_throttle,_not_a_0.6_CPU_stack_cap)

### DW-362: U-95 fix-forward (orchestrator ruling 2026-12-06): mask the instance and container addresses already pushed in addendum rows E-120, E-122 and E-132 and the matching needle at ci/tests/addendum.test.sh:209 (touch only those rows and that needle; Epic 7 edits other lines), and in the merged specs spec-1-13-* and spec-8-3-*; keep the invented fixtures (10.0.0.x in tier-checks and the capacity test, 10.255.255.1 in proxy.test.sh)
- source: orchestrator ruling 2026-12-06 on the U-95 report | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: git grep of private address patterns on origin/OCD-epic18
- 2026-12-06T15:17:48Z status=routed owner=18-10-serve-the-superset-report-read-only-on-the-demo by=lead note=line-limited grant; on an integrate-forward conflict keep both sides
- 2026-12-06T23:26:25Z status=resolved-by:18-10-serve-the-superset-report-read-only-on-the-demo by=adjudication note=addendum_E-120,E-122,E-132,addendum.test.sh_needle,spec-1-13/spec-8-3_masked_(line-limited);U-95_scan_pin

### DW-391: The proxy sets no timeout or request-size cap on the anonymous Superset chart-data POST
- source: spec-18-10-serve-the-superset-report-read-only-on-the-demo.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: implement stage deferred item (proxy posture); U-105 condition 4 asks the same limits as the other public reads
- 2026-12-06T20:06:46Z status=open owner=18-10-serve-the-superset-report-read-only-on-the-demo by=harvest note=addressed in 18.10's U-105 rework
- 2026-12-06T23:26:25Z status=resolved-by:18-10-serve-the-superset-report-read-only-on-the-demo by=adjudication note=Superset_upstream_90s_timeouts_and_64KiB_chart-data_body_cap(413);remaining_request-body_read_time_limit_is_DW-395

### DW-393: AD-24 and AC 8 say a Superset query other than the report's own is refused, but a names-only query on the report's dataset answers 200
- source: spec-18-10-serve-the-superset-report-read-only-on-the-demo.md | severity: med | fix-risk: high | footprint: in-story
- evidence: superset/superset_config.py chart_data_refusal refuses only non-table sources, non-column SQL, WHERE or HAVING text (csv and xlsx by Superset); other names-only queries pass
- 2026-12-06T22:36:24Z status=escalated owner=burndown by=cr note=owner: tighten the refusal (result_type, row_limit, force) or reword AD-24 and AC 8 to names-only; posture veto
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):tighten_the_refusal_keep_AD-24_words;accept_a_passed_chart-data_call_only_when_its_chart_id_and_form_data_match_the_report's_own_saved_query;refuse_any_other_query_on_the_dataset_incl_column-only(404_at_proxy_or_via_Superset_role,smaller);test_a_column-only_query_expects_refusal;outside_check_gains_that_line
- 2026-12-10T00:14:12Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:44Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=chart-data_passes_only_the_report's_recorded_requests;column-only_404_refused;demo-superset-queries_33_PASS;outside-check_chart-other_door

### DW-394: The proxy's Superset static pass is seven hash-shaped patterns (E-241), which admit every bundle file of those shapes, not only the report's measured paths
- source: spec-18-10-serve-the-superset-report-read-only-on-the-demo.md | severity: med | fix-risk: high | footprint: in-story
- evidence: demo/caddy/Caddyfile @supersetstatic; AD-24 (U-105) says exact paths for the report's static resources; the spec allows patterns in E-201's style
- 2026-12-06T22:36:24Z status=escalated owner=burndown by=cr note=owner: confirm exact shapes meet U-105's exact paths, or list the measured paths; the files hold no data
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):hash_patterns_meet_U-105_exact_paths_when_each_is_anchored_to_a_fixed_directory_and_fixed_file_stem_with_only_the_build_hash_variable;none_matches_across_directories_or_takes_an_open_extension;test_an_unlisted_file_in_the_same_directory_expects_404
- 2026-12-10T00:14:12Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:45Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=static_pass_is_one_anchored_alternative_per_measured_file;demo-superset-pass-list_31_PASS;unlisted_same-directory_file_404

### DW-395: The proxy sets no time limit on reading a request body on its passed POST paths (the instance's API and the Superset chart-data call)
- source: spec-18-10-serve-the-superset-report-read-only-on-the-demo.md | severity: med | fix-risk: med | footprint: in-story
- evidence: demo/caddy/Caddyfile sets 90 s response-header and read timeouts on its upstreams and a 64 KiB cap on chart data, and no read_body timeout in the global options
- 2026-12-06T22:36:24Z status=escalated owner=burndown by=cr note=owner veto (proxy posture beyond U-105's same limits as the other public reads); residual beside DW-391
- 2026-12-09T23:54:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=merge_gate note=orchestrator_ruling_2026-12-06(Planner):every_passed_POST_path_gets_a_10s_body-read_limit_and_a_body_size_cap_sized_to_the_report's_largest_real_request;test_a_slow_body_is_cut_off
- 2026-12-10T00:14:12Z status=routed owner=burndown by=spec_gate note=declined_by_18.9(story_size;lead_ruling_2026-12-09);built_by_the_Epic_18_burn-down_story;orchestrator_ruling_text_kept_on_the_earlier_trailer
- 2026-12-10T07:05:45Z status=routed owner=18-11-epic-18-burn-down by=burndown note=chartered_into_Story_18.11(Epic_18_burn-down)
- 2026-12-12T21:05:29Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=read_body_10s_and_per-path_body_caps_on_@api,@broker,@supersetdata;demo-burndown-files;slow-body_rows_in_proxy.test.sh

### DW-396: Story 18.10 edits src/OcuDocket/Test/Ops/DemoSettingTest.cls, which the orchestrator's footprint grant does not name (it grants DemoSetting.cls)
- source: spec-18-10-serve-the-superset-report-read-only-on-the-demo.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: plan-18-10 grants src/OcuDocket/Ops/DemoSetting.cls (DW-190) and bars every other src/ path; the spec lists the test and footprint_extensions reports it
- 2026-12-06T22:36:24Z status=wontfix-accepted owner=18-10-serve-the-superset-report-read-only-on-the-demo by=cr note=reopen_if=the merge gate's footprint check flags src/OcuDocket/Test/Ops/DemoSettingTest.cls as contended
- 2026-12-08T18:21:19Z occurrence=14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th note=hosted run 48119192669 install-probes: next-expiring.spec.ts step 6 reads done failed again
- 2026-12-08T18:28:44Z status=routed owner=17-0-epic-14-deferred-cleanup by=x0 note=Contest_Planner_ruling_2026-12-08:release_needs_one_fully_green_hosted_run;diagnose_from_runs_47603023325,48119192669_logs_and_artifacts_first;no_rerun_fix
- 2026-12-08T20:43:27Z status=resolved-by:17-0-epic-14-deferred-cleanup by=adjudication note=cause_reproduced(old_helpers_3/3_red_at_CPU_rate_6;fixed_3/3_green);waysShown+stepDone_wait_on_state;12/12_forward,reverse,rate6,cpus1;hosted_proof_at_ci-check/epic17-run-1
- 2026-12-08T18:26:08Z status=routed owner=burndown by=orchestrator note=planner_2026-12-08:flakes_not_waived;release_needs_one_fully_green_hosted_run;for_Epic_17_Story_17.0(re-own_to_its_17-0_key);diagnose_from_hosted_logs/artifacts_first;no_reruns
- 2026-12-09T00:02:30Z occurrence=15-2-show-humidity-rounded-down-on-every-screen by=ci note=hosted_run_48188714670_install-probes(job_147910971482)_on_ci-check/epic15-run-1_sha_32a78c5b:next-expiring.spec.ts:237_ocu-guide-strip_ocu-status-pill_not_found_in_5s;other_screen_specs_passed
- 2026-12-09T23:37:22Z occurrence=12-8-epic-12-burn-down note=hosted run 48419842525 (ci-check/epic12-run-2, sha 47c96fa8) install-probes --dashboards: warehouse-task.spec.ts:119 strip Next line still read task 2 (step 6 not done) after opening task check 2; local --dashboards on the same tree passed 20/0; later probes (bi, repeat, decisions, settings) skipped
- 2026-12-10T07:05:21Z status=dropped by=burndown note=reported:src/OcuDocket/Test/Ops/DemoSettingTest.cls_listed_under_footprint_extensions_in_the_Epic_18_contract
- 2026-12-10T08:20:05Z status=routed owner=17-7-epic-17-burn-down by=burndown note=reopened_by_occurrence_hosted_run_48419842525(warehouse-task.spec.ts:119_strip_Next_still_task_2);diagnose_from_logs_and_artifacts_first;no_reruns
- 2026-12-10T10:59:40Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=hosted_48419842525_tested_47c96fa8_without_17.0's_0ccd554a(old_race);loops_fail_at_toHaveCount(1);throttleCpu_shared;hosted_proof_at_ci-check/epic17-run-1

### DW-366: The install-probes timeout budget does not count the --screen case's new decision-list.spec.ts (feature-added); measure screen_seconds and add a budget line
- source: integrate-forward-epic-7-64d3d419 (merge review LOW 4) | severity: low | fix-risk: low | footprint: out-of-story
- evidence: .github/workflows/ci.yml:208-246 budget comment; ci/install-tier/screen.sh:275 runs decision-list.spec.ts; ample headroom under 104 minutes
- 2026-12-06T18:48:20Z status=open owner=burndown by=adjudication note=the hosted run ci-check/epic7-run-1 gives a measured install-probes time
- 2026-12-06T20:01:15Z status=routed owner=20-3-show-data-feed-health-on-sam-s-screen by=x0 note=Story 20.3 adds a browser test and raises install-probes' timeout in ci.yml in the same story (KPI conventions row); it measures screen_seconds and adds the budget line
- 2026-12-07T06:40:03Z status=resolved-by:20-3-show-data-feed-health-on-sam-s-screen by=adjudication note=install-probes_timeout_104->112(+2_screen,+6_feed_health)_with_budget_paragraphs_from_measured_screen_seconds_and_feed_health_seconds(180);package-files.test.sh_pins_it

### DW-367: Api/Humidity.cls named the softGoods key (Story 7.5's soft goods hook), which the AD-28 one-shape pin forbids outside Flow/Shape.cls; ci/tests/warning-shape.test.sh was red since 7.5 and no local gate runs it
- source: ci-check/epic7-run-1 run 47688561112 (static job) | severity: med | fix-risk: low | footprint: in-story
- evidence: warning-shape.test.sh: FAIL only Shape.cls holds the assumption, softGoods or asksFirst key: src/OcuDocket/Api/Humidity.cls; ci/static-checks.sh does not run ci/tests/warning-shape.test.sh
- 2026-12-06T19:48:00Z status=resolved-by:7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme owner=7-5-check-task-3-from-guide-step-7-and-describe-it-in-the-readme by=ci note=fix_9dd2cd77:$IsObject(x.softGoods)_reads_the_block;HumidityTaskCheckTest,HumidityTest,HumidityWarningsTest,StepOneShapesTest_pass_fwd+rev;every_tier_1_shell_test_passes_locally

### DW-368: changed-figures.spec.ts 'draws the fill again for a figure that a second answer moves while it is still marked' timed out at 5000 ms on the hosted runner (npm test, 773 of 774 passed); passes locally on the merged tree
- source: ci-check/epic7-run-1 run 47688561112 (static job) | severity: low | fix-risk: low | footprint: out-of-story
- evidence: TestTimeoutError at web/src/app/shell/changed-figures.spec.ts:87; local npm test passes (web.test.sh, 30 checks)
- 2026-12-06T19:48:00Z status=open owner=burndown by=ci note=flake_occurrence_1;Epic_11_test;reopen_as_defect_on_a_second_occurrence
- 2026-12-06T19:53:31Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=merge_gate note=decided_by=unattended(decide):hosted-runner_timing_flake_with_DW-311;make_the_wait_deterministic
- 2026-12-06T22:18:06Z status=routed owner=20-3-show-data-feed-health-on-sam-s-screen by=orchestrator note=relayed_to_epic_20_runner;make_the_wait_deterministic(not_only_the_timeout);conditions:20x_or_CPU-throttled_in_the_Linux_Playwright_container_and_the_mutation;whole_static_job_locally_before_the_contract
- 2026-12-07T06:40:03Z status=resolved-by:20-3-show-data-feed-health-on-sam-s-screen by=adjudication note=changed-figures.spec.ts_advances_fake_animation_frames(timeout_unchanged);evidence(orchestrator_ruling_a):withheld_frames_old_red_3/3_new_green_3/3,33ms_stall_red,20/20_at_--cpus_0.3_in_the_Linux_container(ci/linux-static.sh);cause_inference_unmeasured_on_GitHub
- 2026-12-06T22:10:47Z occurrence=ci-check/feature-run-2 by=ci note=run_47694364685_on_bc52257e:same_test_timed_out_at_5000ms_again(2_of_2_hosted_runs);reclassified_defect
- 2026-12-06T22:10:47Z status=routed owner=20-3-show-data-feed-health-on-sam-s-screen by=orchestrator note=defect_not_flake(red_on_both_hosted_runs);Epic_20_is_the_web_lane_in_flight;fix_the_test's_wait_or_the_component's_timing,shown_on_the_next_hosted_run

### DW-369: decision-list.spec.ts expects the must-ship marker pill plus its gap to take 106 px; on the hosted Linux runner it takes 110 px in light and dark (2 gallery failures); passes locally
- source: ci-check/epic7-run-1 run 47688561112 (static job, npm run gallery) | severity: med | fix-risk: low | footprint: out-of-story
- evidence: web/components/decision-list.spec.ts:223 Expected 106 Received 110; feature-only spec (Story 11.1), first hosted run since Epic 11 merged; no Epic 7 change touches the decision list or the pill
- 2026-12-06T19:48:00Z status=open owner=burndown by=ci note=Epic_11's_spec;font_metrics_on_Linux;needs_an_owner_ruling:fix_the_spec's_pixel_expectation_or_the_pill_width
- 2026-12-06T19:51:41Z status=resolved-by:7-9-epic-7-burn-down by=adjudication note=orchestrator_ruling:fixed_at_58b79cc1:the_assertion_takes_the_measured_ocu-status-pill_width_plus_the_8px_gap_token,checks_the_pill_starts_the_title_column,the_text_starts_after_them,the_first_line_stays_in_the_column_and_line_two_takes_the_whole;54/54_local_light+dark;mutation(.title_padding-inline-start_4px)->red_2/2,restored;UNVERIFIED_on_a_hosted_runner_until_the_next_feature_run

### DW-370: A press with no answer 65 s after it was sent releases PressLock, brings back Approve and Confirm, and shows 'No answer from the server yet. Reload to see whether this went through.' where the other outcome notices show; never re-sent by itself; a test with a never-answering stub shows the release and the notice
- source: epic-11-retro-2026-12-06.md A-5; owner ruling U-104 | severity: med | fix-risk: low | footprint: in-epic
- evidence: U-104 answer 2026-12-06T15:40:12Z#313
- 2026-12-06T19:54:31Z status=routed owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=merge_gate note=owner_ruling_U-104(A-5);route_with_DW-353,or_the_next_story_that_opens_the_shell_if_first
- 2026-12-08T19:04:24Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=PressLock.run_65s_for_Approve,Confirm,Settings;press-deadline.spec.ts(page.clock,never-answering_route)_red_under_PRESS_LIMIT_MS_mutation;spine_row_amended

### DW-371: Each role=status host stays in the page from the first render and only its text changes, for Epic 11's notices and the shell's existing ones (screen-reader announcement pattern)
- source: epic-11-retro-2026-12-06.md A-4; owner ruling U-104 | severity: med | fix-risk: low | footprint: in-epic
- evidence: U-104 answer 2026-12-06T15:40:12Z#313; the owner's hands-on screen-reader check stays the owner's (Dec 9-10 review window)
- 2026-12-06T19:54:31Z status=routed owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=merge_gate note=owner_ruling_U-104(A-4)
- 2026-12-08T19:04:24Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=ocu-status_static_regions;status-regions(.views).spec.ts_node-identity;decision-detail.spec_3_role_assertions_per_orchestrator_option_1;residual_DW-476

### DW-401: Lists.ResultRows writes an empty-string cell as JSON null, so a plug-in may see None where the rules core's SQL reader gives an empty string
- source: spec-10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip.md | severity: med | fix-risk: low | footprint: in-story
- evidence: ResultRows sets the JSON type to null for empty text; agreement.lists_differences treats None and empty string as equal, so ListsReaderTest cannot see it; unverified
- 2026-12-07T00:14:03Z status=open owner=10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip by=harvest note=in-story: Flow/Lists.cls ResultRows, python/ocudocket_io/agreement.py
- 2026-12-07T00:59:54Z status=resolved-by:10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip by=adjudication note=cr_measured_the_real_gap_is_NULL_(991_cells)_not_empty_string;lists_rows_maps_NULL_to_'';_agreement_treats_None_and_''_as_different;_ListsCellsTest_pins_both;_reverse_patch_gives_991_differences

### DW-402: Story 10.4's rows AC and matrix say the rows add up to the total with the left-out row outside it, but nothing checks or pins it: items._Check.rows does not sum, and the test fixture's left-out row is inside the total
- source: spec-10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip.md | severity: med | fix-risk: high | footprint: in-story
- evidence: items._Check.rows (python/ocudocket/items.py) checks total first, left-out last and the main cell only; CandidateKpiFixture rows 300000.00 + left-out 43457.50 = total 343457.50; spec note (s) dropped the clause in-stage without a ruling
- 2026-12-07T00:51:42Z status=escalated owner=burndown by=cr note=decide: a sum check in items._Check.rows for every kind (AD-28 interface) or amend the AC to the kind's own expected answers
- 2026-12-08T03:53:25Z status=wontfix-accepted by=unattended note=reopen_if=a_kind's_rows_fail_to_sum_to_its_total_in_expected/;10.4_AC_reads_each_kind's_rows_match_its_expected_answers

### DW-403: Product.DataApi.Address writes a record's uid URL-encoded without the UTF-8 step, so a write keyed by a uid above ASCII (CandidateWriter.RecordListed, settled and failed writes) does not find its record
- source: spec-10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Address uses $ZConvert(uid,"O","URL") only; Story 10.4 measured that the data API does not find a uid written with %E9 (its tests list such a record through ListsCase.ListNow with UTF-8 encoding)
- 2026-12-07T00:51:48Z status=wontfix-theoretical owner=10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip by=cr note=real when a dataset uid or a plug-in subject holds a character above ASCII; the supplied dataset's uids are ASCII

### DW-404: CandidateWriter.DeclarationOf (Story 10.4) repeats Product.Analysis.HeadClass's loop over the loaded declarations by ObjectName (HeadClass also filters CarriesHead)
- source: spec-10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: src/OcuDocket/Flow/CandidateWriter.cls DeclarationOf and src/OcuDocket/Product/Analysis.cls HeadClass: the same 8-line lookup in two layers; Flow cannot reuse a private Product method
- 2026-12-07T00:51:48Z status=wontfix-accepted owner=10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip by=cr note=reopen_if=a third method resolves a loaded custom object declaration by its ObjectName

### DW-405: A candidate uid holding '/' cannot be read, nor its rows, over HTTP: the instance's web server refuses any path holding %2F with its own 404 (U-114)
- source: spec-10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: addendum E-142; measured by Story 10.4 on throwaway stacks; no supplied plug-in subject holds '/'
- 2026-12-07T00:59:54Z status=wontfix-accepted owner=10-4-serve-the-decision-list-one-decision-its-rows-and-the-strip by=adjudication note=reopen_if=a plug-in subject or a dataset uid used as a subject holds '/' (veto U-114: options were a gateway encoded-slash setting or a custom escape in the uid routes)

### DW-412: A press record that never reaches the change item stays without an outcome, and a later Approve of the same uid binds it as the oldest pending press
- source: spec-10-5-approve-a-decision-applied-all-or-nothing-and-logged.md | severity: med | fix-risk: med | footprint: in-story
- evidence: Store.Press.Pending returns the oldest outcome-less record; reachable only on infrastructure failure (gate send fails, completion job dies, Admits refuses before Run); unverified
- 2026-12-07T05:46:16Z status=open owner=10-5-approve-a-decision-applied-all-or-nothing-and-logged by=harvest note=in-story: Store/Press.cls Pending, Flow/Action.cls PressOf
- 2026-12-07T06:39:53Z occurrence=10-5-approve-a-decision-applied-all-or-nothing-and-logged note=cr: more causes: CompleteCall refused or failed, refusal unsent, Left spent by lookup; U-118 weakens (m); fix-risk high
- 2026-12-07T06:41:11Z status=escalated owner=burndown by=adjudication note=fix-risk_high:every_fix_changes_ruling_2's_oldest-pending_match;reachable_only_on_infrastructure_failure_or_a_product_call_outliving_the_45s_deadline;for_the_decision_sheet
- 2026-12-07T16:36:11Z occurrence=10-6-confirm-a-job-through-the-change-item note=cr: Confirm record never ends when the lookup uses up the deadline (F-6), <1s left or send fails; no stale bind (PressId)
- 2026-12-08T03:53:25Z status=routed owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=unattended note=decide:match_the_press_by_PressId_as_Confirm_does(fix-risk_high;with_A-1's_press_home)
- 2026-12-08T09:08:21Z owner=12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len by=orchestrator note=moved_from_16-3(Store/Press.cls_grant_2026-12-08):match_press_record_by_PressId_in_Action.PressOf_and_Store.Press.Pending;forcing_test
- 2026-12-08T21:47:57Z occurrence=12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len note=cr: a call refused while not ready keeps its target pending and named; a later press counts 2, is refused, decision fails
- 2026-12-08T21:57:46Z status=resolved-by:12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len by=adjudication note=Analysis.Decided_names_press(NamedPress,unordered_constant_SQL);PressOf_by_id;>1_candidates_not-open(ApproveTest+AnalysisTest,mutants_red);start-up-window_residual_filed_DW-487(escalated)

### DW-417: An Approve's moved figures never hold a KPI over the candidate head cube: only the reconcile builds that cube, after the answer
- source: spec-10-5-approve-a-decision-applied-all-or-nothing-and-logged.md | severity: med | fix-risk: med | footprint: in-story
- evidence: Approve.Run reads the KPIs after RecomputeAfter, whose BuildOwnCubes builds OverCandidates 0 only; AD-7 leaves the head cube to the reconcile, queued after; Api.Kpi.Declarations(0) serves the issue KPIs
- 2026-12-07T06:39:53Z status=decision-pending owner=burndown by=cr note=AD-4 vs AD-7: build head cube in the command, fill moved after the reconcile, or accept; Design Note (w) misattributes
- 2026-12-08T03:53:25Z status=by-design by=unattended note=AD-7_orders_the_head_cube_after_the_answer;reopen_if=a_served_moved_figure_must_include_a_candidate_KPI(spine_Deferred_row)

### DW-418: A failed Approve writes its candidate and queues no reconcile (AD-7), while the spec's matrix row wants its issue to read workflow action error
- source: spec-10-5-approve-a-decision-applied-all-or-nothing-and-logged.md | severity: med | fix-risk: med | footprint: in-story
- evidence: Approve.Failed runs RecordFailed and queues nothing; measured: AwaitAction plus a queued reconcile let kpiissues close the issue, ApproveFlowTest (c) never read workflow action error in 30 s
- 2026-12-07T06:39:53Z status=decision-pending owner=burndown by=cr note=spine vs spec (Rule 5): amend AD-7 for an action-failed candidate or the matrix row; till then the head cube is stale
- 2026-12-08T03:53:25Z status=routed owner=16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm by=unattended note=decide:queue_the_reconcile_on_a_failed_Approve_as_Confirm_does(next_Flow_press_story)
- 2026-12-08T16:37:49Z owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=Epic_13_not_merged_at_16.2_close;Approve.cls_task_moves_to_16.3_(lead_ruling_under_orchestrator_ruling_c);implement_after_Epic_13_merges
- 2026-12-08T19:04:24Z owner=burndown by=adjudication note=needs_epic_13_merged(orchestrator_ruling;Epic_13_unmerged_at_16.3_close)
- 2026-12-08T19:15:03Z note=burndown_by_orchestrator_ruling(needs_epic_13_merged);routed_at_Epic_16's_merge_gate by=burndown
- 2026-12-08T22:09:04Z owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=Epic_13_merged(feature_0ffbdcac);orchestrator:deliver_in_16.3;re-opened_for_its_gated_task
- 2026-12-08T23:38:44Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=Approve.Fail:AwaitAction_then_QueueReconcile_on_all_three_failed_routes;ApproveTest+ApproveFlowTest(zz-break_AssertAnalysisReported)_red_under_mutation;spine_open-risk_row_resolved

### DW-419: U-118 condition: the screen's progress line shows for the whole Approve (about 6 s since the product call runs inside the production), measured on the real screens against the real API; the 65 s press limit (U-104, DW-370 on Story 16.3) stays
- source: owner ruling U-118 (2026-12-07T05:58:35Z#349) | severity: med | fix-risk: low | footprint: in-epic
- evidence: Story 10.5 measured 5.9-6.1 s per Approve over HTTP (ci/tier3/approve.test.sh); no browser check of the progress line over a real Approve yet
- 2026-12-07T06:41:03Z status=routed owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=merge_gate note=owner condition on U-118; Story 10.5 had passed review, so the browser measurement and its pin ride with Story 10.7's pipeline and smoke (extend web/browser/decisions-api.spec.ts or the --decisions case; never the contended web/src paths)
- 2026-12-07T17:12:30Z status=routed owner=10-10-constant-sql-text-for-the-older-reads-and-the-approve-s-prog by=spec_gate note=Story_10.7_split_by_its_plan(lead_ruling_2026-12-07)
- 2026-12-07T22:37:57Z status=routed owner=17-1-read-the-decision-log by=orchestrator note=moved_from_10-10(U-130)
- 2026-12-08T23:46:50Z status=resolved-by:17-1-read-the-decision-log by=adjudication note=decision-log.spec.ts(b)_frames_check:progress_line_on_every_frame_press_to_answer(approve_press_ms=6123,approve_frames=366);red_on_line_cleared_and_dropped_mid-press_mutations;no_press-limit_change

### DW-429: No test shows a settled, withdrawn or failed decision or job back open and listed, with its capture-time issue, after reset.sh (FR-34, AD-12); only the recorded storm warning is covered (ci/tier3/listed-install.test.sh check iii)
- source: orchestrator check of product tracker #9 (same fact as addendum E-45) | severity: med | fix-risk: low | footprint: in-epic
- evidence: kpiissues never re-raises a closed record's issue (E-45); a uid is <kind>__<subject> (candidates.py:26-36) and a settled/withdrawn/failed row is never written again (candidates.py:66-97); no test pins coming back after a restore
- 2026-12-07T16:59:50Z status=routed owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=orchestrator note=pin at unit or tier level with the test-only kind and job under Story 10.7's third AC; the end-to-end browser case is DW-422 (19-4); no design change
- 2026-12-07T17:12:30Z status=routed owner=10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=spec_gate note=Story_10.7_split_by_its_plan(lead_ruling_2026-12-07);moved_with_AC3/AC4
- 2026-12-08T02:36:37Z status=resolved-by:10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=adjudication note=ci/tier3/settled-reset.test.sh:seven_items(4_decisions,3_jobs)_open_and_listed_with_capture-time_issue_after_reset.sh;31_PASS

### DW-430: Story 10.7's 'does not come back before a restore, back after a restore' AC names decisions only; confirmed or withdrawn jobs are not covered
- source: orchestrator check of product tracker #9 | severity: med | fix-risk: low | footprint: in-epic
- evidence: epics.md Story 10.7 AC 3 says 'a decision that was settled ... withdrawn or failed'; jobs follow the same candidate rules (FR-11, AD-27)
- 2026-12-07T16:59:50Z status=routed owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=orchestrator note=AC extended to jobs (lead amendment, own story block); pinned with the test-only job
- 2026-12-07T17:12:30Z status=routed owner=10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=spec_gate note=Story_10.7_split_by_its_plan(lead_ruling_2026-12-07);moved_with_AC3/AC4
- 2026-12-08T02:36:37Z status=resolved-by:10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=adjudication note=AC3_covers_jobs(confirmed,withdrawn,failed)_in_settled-reset.test.sh;no_come-back_before_restore(Recompute+Reconcile_through_the_gate)

### DW-431: The completeissueworkflow call does not cap its comment at 512 characters (reported: a longer comment answers HTTP 500 yet the decision is applied; closeissue then answers 200 and leaves the issue open); on an error answer the applied decision is not re-read
- source: orchestrator guard from the Planner's brief (product tracker #45, reported by others, unverified) | severity: med | fix-risk: low | footprint: in-epic
- evidence: Product/Issues.cls Complete sends comment (default empty) uncapped; Api/DecisionsComplete.cls:20 passes none, so safe today but not enforced
- 2026-12-07T16:59:50Z status=routed owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=orchestrator note=cap any comment at 512 characters in Issues.Complete with a pinning test; ideally, on an error answer re-read the issue state and treat an applied decision as success; never file on the external tracker
- 2026-12-07T17:12:30Z status=routed owner=10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=spec_gate note=Story_10.7_split_by_its_plan(lead_ruling_2026-12-07);moved_with_AC3/AC4
- 2026-12-08T02:36:37Z status=resolved-by:10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=adjudication note=Issues.Complete_Body_cuts_comment_to_512;re-read_StatusOf_on_error(taken=OK);IssuesTest_11/11;spine_Decision_call_path_amended

### DW-434: A kind that alone uses the whole reconcile budget starves the kinds after it: each run walks the declarations in the same order
- source: spec-10-7-keep-every-open-item-in-step-with-every-action-and-settled-i.md (implement deferred) | severity: med | fix-risk: low | footprint: in-story
- evidence: Reconcile.Run skips every kind after Spent; the next reconcile starts at the first kind again; not measured (no kind took >1 s, E-144)
- 2026-12-07T21:09:59Z status=open owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=harvest note=in-story MED for code review: patch (e.g. rotate the start kind) or close with a probe
- 2026-12-07T22:12:13Z status=resolved-by:10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=adjudication note=Reconcile.Order_starts_with_the_kind_the_previous_run_left;pinned_ReconcileRulesTest.TestARunStartsWithTheFirstKindTheRunBeforeItLeft+CandidateReconcileTest_rotation

### DW-435: Records the budget left without an analysis keep ageing toward ReadyWithin, and FailRecords still runs for the kind, so an unreached record could be failed with cause product
- source: spec-10-7-keep-every-open-item-in-step-with-every-action-and-settled-i.md (implement deferred) | severity: med | fix-risk: low | footprint: in-story
- evidence: After StartAnalyses quits on a spent budget ReconcileKind goes on to FailRecords; IsFailing fails a record with no analysis after 120 s
- 2026-12-07T21:09:59Z status=open owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=harvest note=in-story MED for code review: skip FailRecords for kinds the budget left, or pin why it cannot happen
- 2026-12-07T22:12:13Z status=resolved-by:10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=adjudication note=budget_skips_only_Analyze;a_budget-cut_run_fails_no_record_without_issueUid;pinned_spent-in-analyses_test(200s_old_decision)

### DW-436: The reconcile's warning rate can suppress the install's own Reconcile error: a kind that failed in the reconcile Recompute queued at install answers applied to the installer
- source: spec-10-7-keep-every-open-item-in-step-with-every-action-and-settled-i.md | severity: med | fix-risk: low | footprint: in-story
- evidence: AfterInstall.SendInstallCommands stops at the first command not applied; Recompute.Apply (InstallOrder 1) queues a Reconcile that runs first in the change item's job, so Run's Warns answers 0 for the installer's Reconcile within 600 s and it ends applied (a failing kind with records then stops only at WaitListed, up to 600 s later; one with none lets the install pass). Ruling (e)'s premise that only tests and the event log read a reconcile's outcome does not hold.
- 2026-12-07T21:57:47Z status=decision-pending owner=burndown by=cr note=recommend: rate-limit only once SavedCopy.IsReady(), so install reconciles answer each kind error; amends Reconcile bounds
- 2026-12-08T03:53:25Z status=routed owner=12-1-raise-stop-buying-with-its-covered-parts-options-and-notes by=unattended note=decide:Fix_Pack_in_Epic_12's_X.0_or_12.1:rate-limit_the_reconcile_warning_only_once_SavedCopy.IsReady();amend_Reconcile_bounds_row
- 2026-12-08T04:02:58Z status=routed owner=12-0-epics-10-11-and-20-deferred-cleanup by=x0 note=moved_from_12-1:same_file_as_DW-440(Reconcile.cls,Flow_grant)
- 2026-12-08T15:04:06Z status=resolved-by:12-0-epics-10-11-and-20-deferred-cleanup by=adjudication note=Reconcile.Warns_rate_only_once_Ready()(SavedCopy.IsReady);ReconcileRulesTest;spine_row_amended

### DW-437: The reconcile's budget bounds only the kinds and analyses a run starts: step 7's close and a call in flight can push a run past the 45 s press deadline under a hung product
- source: spec-10-7-keep-every-open-item-in-step-with-every-action-and-settled-i.md | severity: med | fix-risk: med | footprint: in-story
- evidence: Steps 1, 2 and 7 always run (spec Boundaries, spine row Reconcile bounds); a kind's Raise begun before 8 s (up to 30 s) plus step 7's Close (up to 30 s) gives about 68 s; no hung product was measured (E-144 measured healthy runs).
- 2026-12-07T21:57:47Z status=by-design owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=cr note=spec-bound: steps 1, 2 and 7 always run (spec, Reconcile bounds row); class doc, Budget and F-6 test doc now say so

### DW-438: ci/tier3/confirm.test.sh copies approve.test.sh's get and followers helpers (Rule 2)
- source: spec-10-7-keep-every-open-item-in-step-with-every-action-and-settled-i.md | severity: low | fix-risk: low | footprint: in-story
- evidence: The two tier 3 scripts are self-contained by the pattern Story 10.6 set (pass, fail, session, press and outcome are copied too); no shared ci/tier3 helper file exists, so unifying means a new sourced file in both.
- 2026-12-07T21:57:47Z status=wontfix-accepted owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=cr note=reopen_if=a third ci/tier3 script reads the followers over HTTP, or a shared ci/tier3 helper file appears
### DW-372: Nothing keeps the shipped install's OCUDOCKET_WEATHER_SOURCE absent: package-files.test.sh checks no iris environment entry, Dockerfile ENV or docker/ line for it
- source: epic-7-retro-2026-12-06-run2.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: R2-2: compose_check and dockerfile_check check neither; hermetic.test.sh:122 allows an empty value
- 2026-12-06T20:00:52Z status=open owner=20-0-epic-7-deferred-cleanup by=x0 note=B-1
- 2026-12-06T21:53:07Z status=resolved-by:20-0-epic-7-deferred-cleanup by=adjudication note=package-files.test.sh_weather_guard_with_mutants(1e1b5a7d+cr:no-.env_copy,build-arg_mutant)

### DW-373: BI.BuildCubes.Build matches the cube lock error by text; no test drives Recompute.BuildCubes under a held lock; the weather item's restart stop wait (60 s) is below the attempt's worst case (about 225 s) and install-sh.test.sh does not budget it
- source: epic-7-retro-2026-12-06-run2.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: R2-3, run-1 findings 4 and 5: BI/BuildCubes.cls:21; AfterInstall.cls:13,186-187 ChangesWait=60
- 2026-12-06T20:00:52Z status=open owner=20-0-epic-7-deferred-cleanup by=x0 note=A-3 (BI part) and B-4; DW-341 stays with 30.3
- 2026-12-06T21:53:07Z status=resolved-by:20-0-epic-7-deferred-cleanup by=adjudication note=BuildCubes.Build_matches_NoCubeLock_by_code;RecomputeTest_held-lock_tier2;WeatherStopWait_240s;install-sh.test.sh_ceiling_3060_and_worst-case_check(1e1b5a7d+cr)

### DW-374: Text/Humidity.cls header comment says the data-time label is the same in all three states; the tile says Weather data from and the check says Recorded
- source: epic-7-retro-2026-12-06-run2.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: R2-10: Text/Humidity.cls:4-6
- 2026-12-06T20:00:52Z status=open owner=20-0-epic-7-deferred-cleanup by=x0 note=B-5 fix pack
- 2026-12-06T21:53:07Z status=resolved-by:20-0-epic-7-deferred-cleanup by=adjudication note=Text/Humidity.cls_header_states_the_label_split(1e1b5a7d)

### DW-375: British-spelling lint in ci/catalogs.py is a closed list of eight -ise stems; misses optimise, customise, authorise, finalise and greyed
- source: epic-7-retro-2026-12-06-run2.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: R2-11: ci/catalogs.py:45-82
- 2026-12-06T20:00:52Z status=open owner=20-0-epic-7-deferred-cleanup by=x0 note=B-5 fix pack
- 2026-12-06T21:53:07Z status=resolved-by:20-0-epic-7-deferred-cleanup by=adjudication note=ci/catalogs.py_BRITISH_widened+greyed;catalogs.test.sh_and_test_catalog_spelling_mutants(1e1b5a7d+QA+cr)

### DW-376: Config.IsSet failure when embedded Python cannot load names only OCUDOCKET_WEATHER_SOURCE, which misleads
- source: epic-7-retro-2026-12-06-run2.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: R2-13: Config.cls:49
- 2026-12-06T20:00:52Z status=open owner=20-0-epic-7-deferred-cleanup by=x0 note=B-5 fix pack
- 2026-12-06T21:53:08Z status=resolved-by:20-0-epic-7-deferred-cleanup by=adjudication note=Config.IsSet_message_names_embedded_Python;ConfigTest(1e1b5a7d)

### DW-377: HumidityFigures number pattern refuses a canonical value below 1 such as .5
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: finding 11: Product/HumidityFigures.cls:112
- 2026-12-06T20:00:52Z status=open owner=20-0-epic-7-deferred-cleanup by=x0 note=A-6 fix pack
- 2026-12-06T21:53:08Z status=resolved-by:20-0-epic-7-deferred-cleanup by=adjudication note=HumidityFigures_pattern_and_Formatter.Scaled_accept_.5;HumidityFiguresTest,FormatterTest(1e1b5a7d+cr)

### DW-378: Measure each feed command's cube build time and its growth over a day of attempts, before and after Story 20.1 adds the feed-health cube and the 14-day prune
- source: epic-7-retro-2026-12-06.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: finding 6: every attempt rebuilds every own cube; unmeasured (DW-277 used the recorded sample only)
- 2026-12-06T20:00:52Z status=routed owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=x0 note=A-4; acceptance bullet under Story 20.1
- 2026-12-07T01:28:30Z status=resolved-by:20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=adjudication note=measured_in_spec-20-1_Verification:14_days_of_rows:Humidity_1.74s->0.10s,BuildCubes(0)_2.13s->0.68s,one_feed_command_2.35s->1.06-1.32s;feed-health_cube_about_0.19s_at_2016_events(DW-408)

### DW-379: Live and peak humidity figures are found again by value (within 0.005), so a read between the feed write and the cube build serves null
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: finding 11: HumidityFigures.cls, Api/Humidity.cls:213-219
- 2026-12-06T20:00:52Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=the tile shows the source has not answered while OcuHumidityReading holds a live row newer than the last good feed event

### DW-380: How current a live figure is rests on the fetch time: a warning for an ended period stays open after a feed outage; an old station observation reads as current
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: finding 10: storm_warning.py:106, weather.py:180-193
- 2026-12-06T20:00:52Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=the health view (Epic 20) shows a feed outage longer than the storm look-ahead while a live warning stays open

### DW-381: Task check 3's live line fixes 48 hours while the look-ahead is the storm-look-ahead setting; noPeriod is true while a live warning waits
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: finding 12: Text/Humidity.cls:40, humidity-check.component.ts:65-68
- 2026-12-06T20:00:52Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=a story makes storm-look-ahead changeable (no screen or API changes it in this release)
- 2026-12-16T14:02:09Z occurrence=30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled
- 2026-12-16T14:02:09Z status=decision-pending owner=burndown by=cr note=30.18's line now states the rule yet shows while a live warning is failed or not yet listed; 48 h half fixed by 30.18 QA
- 2026-12-16T14:09:11Z status=routed owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=unattended note=veto:show_the_no-period_line_only_when_no_live_storm_warning_exists_in_any_state(failed_or_detected_too);fix_in_30.2
- 2026-12-17T00:42:13Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=no-period_line_shows_only_with_no_live_storm_warning_in_any_state(Warnings(ByRef_liveWarning)_via_Reconcile.IsWaiting;HumidityWarningsTest_case_g_counts_live_records_by_SQL);48h_half_true_since_30.18

### DW-382: Feed.cls partial-write branch answers only the write error and drops the recompute status
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: finding 13: Flow/Feed.cls:56-60 (Flow is Epic 10's, contended)
- 2026-12-06T20:00:52Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=a feed attempt logs a failed write while a failed cube build is seen only in the cube's own log

### DW-383: The 120-second rule's tests cancel any clock skew; the absolute UTC check is tier 3 only
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: finding 14: FailTest.cls:251-255,360-365
- 2026-12-06T20:00:52Z status=wontfix-theoretical owner=20-0-epic-7-deferred-cleanup by=x0 note=real only if the product writes a non-UTC time; it writes UTC today

### DW-384: Reader, tool and reconcile edges: long intervals looped in full, fractional seconds accepted, Retry-After ignored, ci/weather.py 403 and export handling, a good attempt with one malformed row writes no feed event, FailDue vs IsFailing on empty created, IssueKpiDeclaration labels in a shared key space
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: finding 15: weather.py:84,159-176, weather_feed.py:96-119, ci/weather.py:75-77,119-122, Feed.cls:51-53, Reconcile.cls:286-290
- 2026-12-06T20:00:52Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=any one of these is observed on a run (a 429 with Retry-After from the service, a feed event missing for an attempt, a label clash)

### DW-385: A changed humidity setting withdraws the recorded-sample storm warning for good (detect applies instance settings to the sample)
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: finding 16: storm_warning.py:66-83; FR-22 says the recorded warning never leaves
- 2026-12-06T20:00:52Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=a story makes the humidity settings changeable

### DW-386: The no-bash install case no longer runs the README path with no .env; README-tree and IPM lanes never read the recorded weather source
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: finding 17 and R2-8: ci/install-tier/no-bash.sh:1-5,19-20,37
- 2026-12-06T20:00:52Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=the next hosted run's install-refusals (--no-bash) or ipm-install job fails or is skipped
- 2026-12-13T10:52:16Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=owner note=Planner_audit_2026-12-13:bullet_in_30.3
- 2026-12-14T06:52:16Z occurrence=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and
- 2026-12-17T03:56:11Z status=routed owner=30-20-give-the-install-s-waits-a-measured-basis-before-the-release by=adjudication note=orchestrator_ruling_2026-12-17:group_A_split_into_Story_30.20;DW-n_bullet_in_its_block
- 2026-12-17T05:45:42Z status=resolved-by:30-20-give-the-install-s-waits-a-measured-basis-before-the-release by=adjudication note=docker_compose_up_-d_from_a_clean_release-tree_copy_with_no_.env:healthy_in_55s,status_200_as_sam,.env_still_absent(recorded_run);weather-source_half_pinned_by_30.17's_tested-on_rule_5

### DW-387: Story 7.6's acceptance block is duplicated in epics.md
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: finding 2: the split commit 7de70858 brought in a second copy; Epic 7 is merged
- 2026-12-06T20:00:53Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=any tool or plan reads Story 7.6's ACs again

### DW-388: Size watches: ci/install-tier/lib.sh at 969 of the 1000-line script cap; Test/Flow/WeatherTest.cls at 902 lines
- source: epic-7-retro-2026-12-06-run2.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: B-5: static-checks.sh:222 caps scripts at 1000
- 2026-12-06T20:00:53Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=lib.sh passes 990 lines or WeatherTest.cls passes 1000 (the static check fails lib.sh at 1000 by itself)
- 2026-12-13T10:52:16Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=owner note=Planner_audit_2026-12-13eopens:lib.sh_at_989_of_1000;33.3_adds_to_it:split_or_trim_first
- 2026-12-13T15:36:20Z status=resolved-by:33-3-close-the-install-and-python-unit-flakes by=adjudication note=license_helpers_moved_unchanged_to_ci/install-tier/license.sh;_lib.sh_830_of_1000_lines;_install-tier-cli_pins_that_lib.sh_sources_it

### DW-389: A live storm warning that one fetch drops (a dip to 89%, a null hour, a partly written or stale fetch) is withdrawn and never comes back before a reset
- source: epic-7-retro-2026-12-06.md | severity: med | fix-risk: high | footprint: out-of-footprint
- evidence: finding 8: candidates.py:10 (a withdrawn record is terminal), storm_warning.py:118 (subject keyed on the start hour)
- 2026-12-06T20:01:02Z status=by-design owner=20-0-epic-7-deferred-cleanup by=x0 note=FR-22 and the spine row on a warning one forecast drops specify it; Epic 7 retro asked the owner whether one fetch is enough evidence of a drop
- 2026-12-06T20:01:14Z note=inbox=U-110 (veto: kept as specified)
- 2026-12-07T06:52:28Z status=routed owner=20-4-epic-7-warning-fixes-two-fetch-withdrawal-and-round-down-hum by=owner note=U-110_reversed_by_the_owner(delegation):withdraw_only_after_two_fetches_in_a_row;fix_story_20.4
- 2026-12-07T06:59:54Z owner=20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in by=orchestrator note=split_from_20.4(ruling_C_with_A,U-120)
- 2026-12-07T18:10:22Z status=resolved-by:20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in by=adjudication note=fetch-named_uids+PruneForecasts+detect_keeps_previous_fetch's_period;pinned_by_TwoFetchesTest(DIP,NULL_HOUR,PARTIAL,STALE)+tier3_DIP

### DW-390: A recorded reading under the threshold reads as the threshold: 89.58 is served as 90% next to the rule 90% or more
- source: epic-7-retro-2026-12-06.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: finding 18: observed on the Epic 7 behavior stack
- 2026-12-06T20:01:02Z status=wontfix-accepted owner=20-0-epic-7-deferred-cleanup by=x0 note=reopen_if=the owner reverses the veto ruling (show one decimal or round down)
- 2026-12-06T20:01:14Z note=inbox=U-111 (veto: kept as built)
- 2026-12-07T06:52:28Z status=routed owner=20-4-epic-7-warning-fixes-two-fetch-withdrawal-and-round-down-hum by=owner note=U-111_reversed_by_the_owner(delegation):round_down_to_a_whole_percent_beside_'{n}%_or_more'(tile,task_check,README);fix_story_20.4
- 2026-12-07T13:30:00Z status=resolved-by:20-4-epic-7-warning-fixes-two-fetch-withdrawal-and-round-down-hum by=adjudication note=Formatter.HumidityDown_via_HumidityKpi.Humidity_and_Api.Humidity.CheckRows;pinned_by_HumidityTest(89.58->89%),HumidityTaskCheckTest.TestTheHighestRowIsRoundedDown,test_readme_humidity.py,web/browser/humidity.spec.ts(offline_tile_89%)

### DW-392: InventoryTest.TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated fails when it runs before any step 1 class after a restore: Declaration.Run(5, 6) needs SC.Data.OcuHumidPeriod
- source: spec-20-0-epic-7-deferred-cleanup.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: measured on throwaway stack e20r (cr of 20.0): first after reload 15 of 16 (OcuHumidPeriodCube declaration fails, class SC.Data.OcuHumidPeriod missing); after HumidityFiguresTest and WeatherTest 16 of 16
- 2026-12-06T21:51:17Z status=routed owner=burndown by=cr note=pre-existing order dependency (method unchanged by 20.0); make the test create step 1's objects itself
- 2026-12-07T18:52:51Z owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=burndown note=overflow:test-order_fix_(InventoryTest_creates_step_1_objects_itself)_before_the_release's_full_runs_with_steps_on;no_Epic_20_story_left
- 2026-12-09T16:06:54Z occurrence=16-5-keep-the-full-tier-2-green-on-the-tree-merged-with-epic-15
- 2026-12-17T16:07:07Z status=wontfix-accepted by=owner note=U-284_keep(2026-12-17T15:19:42Z#874):release/steps_stays_0_on_the_build_branch;the_stepped_tree_runs_in_install-readme(x64,arm64) reopen_if=a_tier_or_install_case_runs_a_tree_whose_release/steps_lists_step_1

### DW-397: The feed's prune error path (a failed prune answered after the recompute, Flow/Feed.cls Run) has no pinning test
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: med | fix-risk: low | footprint: in-story
- evidence: No test makes FeedRetention.Prune return an error; no seam without a test subclass
- 2026-12-07T00:08:48Z status=open owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=harvest note=Rule 19: an AC path with no pinning test
- 2026-12-07T01:28:30Z status=resolved-by:20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=adjudication note=TestAFeedCommandAnswersTheErrorOfItsPruneAfterItsRecompute(QA,real_Feed.Run_path)+prune-order_pin(cr)

### DW-398: FeedRetention's batch cap (500) and its other-class message filter have no pinning test
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Dropping TOP ? or the MessageBodyClassName condition leaves every test green
- 2026-12-07T00:08:48Z status=open owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=harvest note=fix pack: one test with an old header of another class
- 2026-12-07T01:28:30Z status=resolved-by:20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=adjudication note=TestAPruneRemovesAtMostOneBatchOfEachKind,TestAMessageOfAnotherClassStaysHoweverOld(QA_seams)

### DW-399: The failure paths of HumidityFigures.Hold and Cubes.Build (a failed lookup answers the error and builds nothing; a thrown build still releases) have no test
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Swallowing the lookup's status leaves every test green
- 2026-12-07T00:08:48Z status=open owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=harvest note=Rule 19
- 2026-12-07T01:28:30Z status=resolved-by:20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=adjudication note=TestAFailedLookupHoldsNothingAndAnswersTheError,TestABuildWhoseLookupFailsAnswersTheErrorAndBuildsNothing,TestABuildThatFailsStillReleasesWhatItHeld(QA);the_Catch_branch_of_Cubes.Build_is_unreachable_by_test(%BuildCube_answers_a_status,never_throws)

### DW-400: WeatherTest.TestTheDeclarationsLeaveTheWeatherItemInTheProductionDisabled fails when the whole class runs (an earlier test leaves the item with a job)
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Reported by 20.1's implement stage on a fresh stack of the story base; Story 20.0's fresh check (f200) passed WeatherTest 30 of 30 in both orders
- 2026-12-07T00:08:48Z status=open owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=harvest note=contradicts 20.0's fresh check: confirm at review on a fresh stack before any fix
- 2026-12-07T01:25:54Z status=routed owner=burndown by=cr note=pre-existing: base 8bd3d551 fails alike with step 1 on at install; CI config 30/30; red in CI once release/steps has 1
- 2026-12-07T13:52:44Z status=routed owner=20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in by=spec_gate note=Story_20.5_rewrites_WeatherTest.cls;Tasks_item_added_at_spec_validation
- 2026-12-07T18:10:23Z status=resolved-by:20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in by=adjudication note=test_stops_the_weather_item_itself;WeatherTest_30/30_whole_class_first_on_a_fresh_stack_and_last(cr)

### DW-406: Flow/Feed.cls class doc step 4 says the command prunes what is older than 14 days; it prunes only after successful writes, and keeps events
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Feed.cls:11 reads '4. then prunes what is older than 14 days'; Run returns from the failed-write branch before Prune, and FeedRetention keeps events, the recorded sample and humid periods
- 2026-12-07T01:25:54Z status=escalated owner=burndown by=cr note=LOW; escalated only because the fix is a Flow doc edit outside grant Q1 (a)
- 2026-12-07T20:44:51Z status=routed owner=10-7-keep-every-open-item-in-step-with-every-action-and-settled-i by=unattended note=decide:Flow_doc_one-liner(also_name_20.5_PruneForecasts);Feed.cls_free_after_Epic_20_merge;Epic_10_runner_folds_it_into_its_last_story
- 2026-12-07T22:37:57Z status=routed owner=10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=adjudication note=re-owned_after_integrate-forward(orchestrator_2026-12-07):Flow/Feed.cls_class-doc_step_4_one-liner(prune_only_after_successful_writes,keeps_feed_events;name_20.5_PruneForecasts);Story_10.7_was_done
- 2026-12-08T02:36:37Z status=resolved-by:10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=adjudication note=Flow/Feed.cls_class_doc_step_4_fixed(prune_after_successful_writes,keeps_feed_events,PruneForecasts);pinned_static-checks_5d

### DW-407: FeedHealthTest's feed-level prune-error test relies on Flow.Feed.Check accepting an impossible date (2026-02-30)
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: TestAFeedCommandAnswersTheErrorOfItsPruneAfterItsRecompute sends AttemptedAt 2026-02-30T00:00:00Z; Check tests the pattern only; a seam in Feed would need a Flow edit
- 2026-12-07T01:25:54Z status=wontfix-accepted owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=cr note=reopen_if=Flow.Feed.Check rejects an impossible calendar date (that test goes red)

### DW-408: The feed-health cube is rebuilt in full by every recompute over every feed event (kept by U-113): its build time grows linearly with time since restore
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: low | fix-risk: med | footprint: in-story
- evidence: DW-378 rows: about 0.19 s of BuildCubes(0) at 2,016 events (0.68-0.10-0.39, inference); linear, about 5 s a recompute after a year of 10-minute attempts with no restore (inference)
- 2026-12-07T01:25:54Z status=by-design owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=cr note=U-113 keeps every event and AD-5 builds own cubes in full; lead: raise with the U-113 retention veto item

### DW-409: No test pins that HumidityFigures.Hold clears a partial hold when a later lookup fails
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: low | fix-risk: low | footprint: in-story
- evidence: SeamNoTableFigures fails the first of the four lookups; removing the ISERR Kill at the end of Hold leaves every test green
- 2026-12-07T01:25:54Z status=wontfix-theoretical owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=cr note=real only if FigureOf ran outside Cubes.Build's Hold..Release in one process; none does, and Hold kills first

### DW-410: FeedHealthKpi repeats HumidityKpi's generated-cube guard (Apply, Applied, the empty Reads) instead of sharing it
- source: spec-20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: src/OcuDocket/Ops/FeedHealthKpi.cls Apply/Applied/Reads repeat src/OcuDocket/Ops/HumidityKpi.cls:36-52; the spec's Rule 2 note lists HumidityKpi.Applied as extended
- 2026-12-07T01:25:54Z status=wontfix-accepted owner=20-1-count-the-weather-feed-s-attempts-and-errors-in-a-cube-and-a by=cr note=reopen_if=a third KPI over a generated cube copies the guard, or one copy's guard changes without the other

### DW-411: FeedsTest NO_ATTEMPT, NO_ERROR and WITH_ERRORS assert absolute OcuFeedEvent counts, so they pass only when no other class left feed events on the stack
- source: spec-20-2-serve-the-health-view-through-the-feeds-api-area.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Clean() removes only rows after the marks taken in OnBeforeAllTests; a class leaving feed events would turn NO_ATTEMPT red (false red, never false green); not observed
- 2026-12-07T02:39:56Z status=open owner=20-2-serve-the-health-view-through-the-feeds-api-area by=harvest note=Rule 19 hermeticity
- 2026-12-07T03:51:02Z status=resolved-by:20-2-serve-the-health-view-through-the-feeds-api-area by=adjudication note=QA:event_mark_0_and_events_cleared_before_each_state(FeedsTest,feeds.test.sh);reproduced_red_with_a_leftover_event_then_green;FeedHealthTest_then_FeedsTest_pass

### DW-413: Feed-health browser-spec assertions (type names equal the stored outcomes, errors equal attempts, Attempts updates in place with no document load) have no recorded mutation run on the --offline stack
- source: spec-20-3-show-data-feed-health-on-sam-s-screen.md | severity: low | fix-risk: low | footprint: in-story
- evidence: implement stage: no mutation run on the --offline stack
- 2026-12-07T05:57:39Z status=open owner=20-3-show-data-feed-health-on-sam-s-screen by=harvest note=Rule 19: close in QA
- 2026-12-07T06:40:03Z status=resolved-by:20-3-show-data-feed-health-on-sam-s-screen by=adjudication note=QA:4_browser_mutations_on_the_--offline_stack_red(dropped_type,renamed_type,errors_one_fewer,reload)

### DW-414: ci/linux-static.sh selects steps by fixed indexes into its copy of the static job's run lines; the test pins list equality but not that each index names its intended command
- source: spec-20-3-show-data-feed-health-on-sam-s-screen.md | severity: low | fix-risk: low | footprint: in-story
- evidence: LINE_* indexes
- 2026-12-07T05:57:39Z status=open owner=20-3-show-data-feed-health-on-sam-s-screen by=harvest note=fix pack: pin each index to its command in linux-static.test.sh
- 2026-12-07T06:40:03Z status=resolved-by:20-3-show-data-feed-health-on-sam-s-screen by=adjudication note=QA:line-index_pin_and_4_mutants_in_linux-static.test.sh

### DW-415: Feed-health browser spec: the 'To do and watch is unchanged' clause of UJ-2's failure path is never observed, because the --offline stack runs steps '1 health-view' and the strip (step 2a) is absent there
- source: spec-20-3-show-data-feed-health-on-sam-s-screen.md | severity: med | fix-risk: high | footprint: in-story
- evidence: web/browser/feed-health.spec.ts compares stripText() '0:' with '0:' on the only stack it runs on; no run or mutation observes the strip across a failed attempt (epics AC 6, UJ-2)
- 2026-12-07T06:38:23Z status=escalated owner=burndown by=cr note=observing it needs a cut-network stack with 2a on (offline case steps or a new case; humidity.spec.ts last-tile pin); pass line reworded
- 2026-12-07T20:44:51Z status=routed owner=19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=unattended note=decide:needs_a_cut-network_browser_case_with_steps_1_2a_on;observe_To_do_and_watch_unchanged_across_a_failed_attempt
- 2026-12-13T07:44:13Z status=resolved-by:19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=adjudication note=guide-route-cut.spec.ts on a 1 2a stack with the weather source cut: To do and watch unchanged across a failed weather attempt; mutation red

### DW-416: ci/linux-static.sh: the host cache folder is made 0700 for the caller and mounted at /cache for the image's runner user (uid 1001), so on a native Linux host whose uid is not 1001 the container cannot write npm's cache, the node_modules tar or Chromium
- source: spec-20-3-show-data-feed-health-on-sam-s-screen.md | severity: low | fix-risk: med | footprint: in-story
- evidence: mkdir -p -m 0700 "$cache" + -v "$cache:/cache" + USER runner (uid 1001); works on Docker Desktop for Mac, which maps ownership; not run on a Linux host
- 2026-12-07T06:38:28Z status=wontfix-accepted owner=20-3-show-data-feed-health-on-sam-s-screen by=cr note=reopen_if=ci/linux-static.sh is run on a Linux host whose uid is not 1001 (Story 30.3 rehearsal) and a step fails writing /cache

### DW-423: AD-15 and the UX humidity format rows do not record U-111: humidity beside a '{n}% or more' rule rounds down, every other humidity half up
- source: spec-20-4-epic-7-warning-fixes-two-fetch-withdrawal-and-round-down-hum.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Spine AD-15 (line 330) says formats do not depend on context; EXPERIENCE.md line 334, UX-DR151 and epics.md line 1180 say whole percent. As built, a stored 95.6 reads 96% in the warning title and fact and 95% in task check 3's highest row (HumidityFigureScopeTest pins the split).
- 2026-12-07T13:22:16Z status=escalated owner=burndown by=cr note=Rule 20: amend AD-15 and the UX humidity format row to record U-111 (veto item); the code follows the Story 20.4 AC
- 2026-12-07T20:44:52Z status=decision-pending owner=burndown by=unattended note=inbox=U-128
- 2026-12-08T03:53:25Z status=routed owner=15-2-show-humidity-rounded-down-on-every-screen by=owner note=U-128:humidity_floored_everywhere;AD-15,UX-DR151,EXPERIENCE_row_amended_by_orchestrator
- 2026-12-08T21:33:05Z status=resolved-by:15-2-show-humidity-rounded-down-on-every-screen by=adjudication note=Formatter.Humidity_floors_all_humidity(HumidityDown_forwards);HumidityFigureScopeTest_95.6_reads_95%_everywhere+IssueTextTest;AD-15_spine_L331,EXPERIENCE_L334,UX-DR151_epics_L689_read_rounded_down_everywhere;commit_4bf8d59d

### DW-428: A new storm warning's analysis may read the older live record at its previous fetch's dataTime, so the U-120 'replaces' label can see stale state
- source: _bmad-output/implementation-artifacts/spec-20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in.md | severity: med | fix-risk: low | footprint: in-story
- evidence: 20.5 implement: the patch author saw in several stack runs the new record's analysis read the older record before its dataTime update; unverified; StormWarningKpi.Replaced, Product/Analysis.cls
- 2026-12-07T16:28:01Z status=open owner=20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in by=harvest note=measure at QA on a stack; fix in-story or route
- 2026-12-07T17:54:42Z status=wontfix-theoretical owner=20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in by=cr note=real if an analysis runs over one feed interval after its record; measured: analysis 0.6s, text ~11s; feed 10 min (min 1)

### DW-432: Architecture addendum E-136 still says the live feed's forecast rows use the uid <source>-<readingType>-<hour>; since 20.5 each names its fetch
- source: spec-20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: addendum.md line 254 (E-136): records gives every row <source>-<readingType>-<YYYYMMDDTHHMMZ> and the live feed uses it; 20.5 Design Note 2 (veto U-125) names each live forecast row by its fetch
- 2026-12-07T17:54:47Z status=routed owner=burndown by=cr note=amend E-136 to the fetch-named live forecast uid once veto U-125 settles (planning-artifact edit, lead)
- 2026-12-07T18:10:54Z status=resolved-by:20-5-withdraw-a-live-storm-warning-only-after-two-good-fetches-in by=adjudication note=addendum_E-136_amended_with_marker_(U-125);ci/tests/addendum.test.sh_passes;a_reversal_of_U-125_reverts_it
### DW-420: After short-today__<part> is settled, a second part short today must raise a new decision with its own issue (new uid; addendum E-45, tracker #9); no test yet
- source: orchestrator:#9-check | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: candidates.py:26-36 uid=<kind>__<subject>; kpiissues never re-raises a closed record's issue (E-45); a new part is a new subject
- 2026-12-07T12:26:04Z status=routed owner=23-1-raise-short-today-with-its-two-packing-options by=orchestrator note=test: settle one part's decision, make a second part short today, expect a new listed record and issue
- 2026-12-11T11:47:28Z status=resolved-by:23-1-raise-short-today-with-its-two-packing-options by=adjudication note=build_38e8c281:tier1_candidates.match_second-part_case(test_short_today)+tier2_ShortTodayListTest(b)_PART016_own_uid_and_issueUid(mutation_SecondPart)

### DW-421: After the shipping rule is settled, a minimum-days change that makes its condition true again must not re-raise it before a reset (FR-13, AD-27); no test yet
- source: orchestrator:#9-check | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: candidates.py:66-97 never writes a settled row again; FR-13 suppresses it; Sam can bring the cause back through 16-2
- 2026-12-07T12:26:04Z status=routed owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=orchestrator note=test: approve, change minimum days back, expect no new listing or issue
- 2026-12-07T12:26:24Z status=dropped by=orchestrator note=duplicate_of_Story_13.2_AC(the_shipping_rule_decision_does_not_come_back_before_a_reset)

### DW-422: A settled, withdrawn or failed decision or job, and a product-failed recorded storm warning, is back open and listed with its capture-time issue after reset.sh; end-to-end across a reset is untested beyond listed-install check iii
- source: orchestrator:#9-check | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: AD-12 restore copies the product's issue tables back; only the recorded storm warning (open) is covered by ci/tier3/listed-install.test.sh iii
- 2026-12-07T12:26:04Z status=routed owner=19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=orchestrator note=unit-level come-back after reset goes to 10-7 (Epic 10 runner files it)
- 2026-12-13T07:44:13Z status=resolved-by:19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=adjudication note=guide-route-restore.spec.ts: settled decision, confirmed job, in-flight Approve and product-failed storm warning back open with capture-time issues, product tables equal to the capture (constant SQL); failed and withdrawn decision/job already pinned across ./reset.sh by tier 3 settled-reset.test.sh check 7

### DW-424: An issue KPI on a cube with no <listing> stops SC_MasterTask before it ends analyses, so nothing is listed (tracker #39): refuse it in IssueKpiDeclaration.Check, and a tier 2 test over every loaded issue KPI
- source: orchestrator:tracker-#39-#50-check | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: ours comply today (head cubes carry a listing, Product/Cubes.cls:42,70) but nothing enforces it; AfterInstall.WaitListed would run out its 600 s
- 2026-12-07T15:30:50Z status=routed owner=12-1-raise-stop-buying-with-its-covered-parts-options-and-notes by=orchestrator note=guard + test; first new issue KPI kind lands in 12-1
- 2026-12-09T03:41:45Z status=resolved-by:12-1-raise-stop-buying-with-its-covered-parts-options-and-notes by=adjudication note=IssueKpiDeclaration.Check refuses a cube with no <listing>; IssueKpiTest TestACubeWithNoListingIsRefusedAndNoKpiIsDefined + loaded-KPI check, mutation (If 0 Quit) red on q121 and s121

### DW-425: CustomObjectDeclaration.Apply must never create a non-Ocu object: a not-found product object (e.g. SupplyShipment for ocuChasedTime) would take over its built-in data API path (tracker #47)
- source: orchestrator:tracker-#39-#50-check | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Ops/CustomObjectDeclaration.cls:35-42 creates any object answering not-found; CheckPath (:79) cannot catch a built-in path collision
- 2026-12-07T15:30:50Z status=routed owner=22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase by=orchestrator note=guard + test: a non-Ocu name that answers not-found stops the install
- 2026-12-10T21:20:28Z status=resolved-by:22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase by=adjudication note=CustomObjectDeclaration.Apply_refuses_a_not-found_non-Ocu_object(NotOursMessage);Installer.Remains_names_only_Ocu_objects;ChasedTimeAttributeTest_probe_ZzNotOurs_refused(mutation:guard_removed->red)

### DW-426: The data API drops unknown fields on supply shipment and sales order writes with a 201 (tracker #50): test that a PATCH of ocuChasedTime reads back by GET and SQL, and that a misspelled field is detected
- source: orchestrator:tracker-#39-#50-check | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: planned PATCH of supplyshipments.ocuChasedTime (22.2, 23.2, 26.2); silent drops would leave the chase unrecorded with no error
- 2026-12-07T15:30:50Z status=routed owner=22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase by=orchestrator note=Story 24.2 also reads back the purchase orders it creates
- 2026-12-10T21:20:28Z status=resolved-by:22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase by=adjudication note=ChasedTimeAttributeTest:PATCH_ocuChasedTime_reads_back_by_GET_and_SQL;misspelled_field_refused_by_the_product(measured:no_2xx_drop)_and_invariant_asserted;field_name_from_ChasedTimeAttribute.AttributeName(mutation->red)

### DW-427: Story 24.2 reads back every purchase order (and line) it creates: the data API may drop unknown fields with a 201 (tracker #50)
- source: orchestrator:tracker-#39-#50-check | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: tracker #50 reports silent field drops on salesorders/supplyshipments POST; purchase order POST unreported either way
- 2026-12-07T15:30:50Z status=routed owner=24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=orchestrator note=read back after create; a dropped field is an executor failure
- 2026-12-12T03:38:34Z status=resolved-by:24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=adjudication note=Executor.WriteRow+Dropped read back every created row (GET), null/empty/missing field fails the row and deletes every create in reverse; ExecutorTest TestACreatedRowThatComesBackWithoutAFieldItSent...(mutation red); OrderShortPartsPlanTest and tier3 order-short-parts.test.sh read back orders and lines by GET and SQL

### DW-433: Story 20.4 adds Formatter.HumidityDown's catalog line to ci/seams.txt; the spine's Conventions row says only a contract story edits ci/seams.txt, and the signature tooling forces the edit for any added public Formatter method
- source: spec-20-4-epic-7-warning-fixes-two-fetch-withdrawal-and-round-down-hum.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: spine row Test tiers and seams (ARCHITECTURE-SPINE.md:543); ci/signature.py pins Formatter.cls with Public(), check passes an added method, signature.test.sh needs print == ci/seams.txt; third case after DW-195, DW-276
- 2026-12-07T19:37:39Z status=escalated owner=burndown by=cr note=ratify the 20.4 catalog line as DW-195/DW-276, or amend the Conventions row to allow added public members (Rule 20)
- 2026-12-07T20:44:52Z status=resolved-by:20-4-epic-7-warning-fixes-two-fetch-withdrawal-and-round-down-hum by=unattended note=spine_Conventions_row_Test_tiers_and_seams_amended(veto_U-129)

### DW-439: Spine Conventions row 'Decision call path' says a product error sends the Refusal; DW-431 makes an error answer whose re-read status reads taken OK, so none is sent
- source: spec-10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: ARCHITECTURE-SPINE.md L550 row text vs Issues.Complete (Story 10.9): taken (workflow action triggered/error) after an error answers OK; DecisionsComplete.Run quits on OK
- 2026-12-08T02:21:55Z status=wontfix-accepted owner=10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=cr note=reopen_if=a plan or test expects a Refusal for an error answer whose status reads taken; lead may amend row (Rule 20)
- 2026-12-08T02:36:37Z status=resolved-by:10-9-settled-items-stay-settled-until-a-reset-the-readme-says-the by=adjudication note=spine_Decision_call_path_row_amended_2026-12-07(re-read_after_error_answer)

### DW-467: Tier 3 classes on CandidateKpiFixture with step 2a on (ApproveFlowTest, ConfirmFlowTest, ReconcileTest, others) leave pack-first-list__all, its OcuPackFirstList issue, analysis and KPI behind
- source: spec-15-1-list-the-lots-to-pack-first-this-week-by-the-next-expiring-l.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: IssueKpiFixture.Detach/Reset purge only the test KPI and zz-test- records; Attach applies every loaded declaration, so only DecisionFlowTest and PackFirstListFlowTest wipe the list
- 2026-12-08T16:13:23Z status=routed owner=burndown by=cr note=unverified: no order-dependent red shown; settle by tier 3 in reverse order; clean up in CandidateKpiFixture
- 2026-12-08T23:37:01Z status=wontfix-accepted by=burndown note=reopen_if=a_tier_3_class_fails_on_a_leftover_pack-first-list__all_record,issue,analysis_or_KPI;evidence:full_tier3_green_twice(implement_pass;merged_tree_479ffc6c_with_epics_13,14_kinds,3447s)

### DW-468: README part 54-pack-first.md names features not on the Epic 15 branch (the remove-expired-stock job, the shipping-rule decision, Settings): true once Epics 12-14 and 16 merge
- source: spec-15-1-list-the-lots-to-pack-first-this-week-by-the-next-expiring-l.md | severity: low | fix-risk: low | footprint: in-story
- evidence: python/ocudocket/jobs holds only pack_first_list.py, python/ocudocket/kinds is empty and there is no Api/Settings on OCD-epic15; Lists.FixedJobs already names remove-expired-stock
- 2026-12-08T16:13:23Z status=wontfix-accepted owner=15-1-list-the-lots-to-pack-first-this-week-by-the-next-expiring-l by=cr note=reopen_if=a release tree ships 54-pack-first.md without remove-expired-stock, the shipping-rule kind or Settings
### DW-444: ShippingRuleTest (tier 2) assumes the stack's installed minimum days is 21 and the supplied dataset; it does not set the minimum days itself
- source: spec-13-1-raise-the-shipping-rule-decision-with-what-each-minimum-days.md | severity: low | fix-risk: low | footprint: in-story
- evidence: src/OcuDocket/Test/Api/ShippingRuleTest.cls sets as-of and steps but not minimum days; passed 3/3 on a throwaway stack
- 2026-12-08T04:48:21Z status=open owner=13-1-raise-the-shipping-rule-decision-with-what-each-minimum-days by=harvest note=QA closes it: set and restore the minimum days in the test (Rule 19 hermeticity)
- 2026-12-08T05:32:37Z status=resolved-by:13-1-raise-the-shipping-rule-decision-with-what-each-minimum-days by=adjudication note=QA_made_ShippingRuleTest_set_and_restore_minimum_days_steps_features_as-of;passed_5/5_on_throwaway_stacks(QA,CR)

### DW-448: 13.2's pack-first / eighth-KPI check finds its owners by two guessed ids (pack-first-list, eighth-kpi); Epic 15's plug-in id is pack-first, so the loaded branch can never fire
- source: spec-13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule.md | severity: med | fix-risk: low | footprint: in-story
- evidence: ShippingRulePlanTest.TestWherePackFirstOrTheEighthKpiIsLoadedTheirExpectedFilesAreRead; U-138 says names carry the minimum days
- 2026-12-08T06:23:21Z status=open owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=harvest note=QA: read every LOADED plug-in owner's expected file for names carrying .14. (U-138), no guessed ids; pin both branches
- 2026-12-08T07:41:49Z status=resolved-by:13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=adjudication note=QA:ShippingRulePlanTest_Fourteen_reads_every_loaded_owner's_expected_.14._names(U-138),stand-in_both_branches,7/7;CR_fixed_teardown

### DW-452: 13.2's loaded-plug-in 14-day check reads only owners that are plug-in ids and names holding .14.; an eighth KPI stated by a cube and declaration class would be skipped
- source: spec-13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: ShippingRulePlanTest.Fourteen narrows expected:owners to Bridge.Plugins ids; Story 16.1 builds the eighth KPI as a cube plus an Ops declaration (epics.md L4863)
- 2026-12-08T07:22:52Z status=routed owner=16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=cr note=unverified: settle by 16.1's expected owner; if not a plug-in id, extend Fourteen or expected:owners (U-138)
- 2026-12-08T08:33:26Z note=orchestrator_2026-12-08:Epic_16_veto_U-140:the_eighth_KPI's_14-day_value_is_the_engine's_existing_stock.shippable.14.units(70,248);AD-21_forbids_stating_it_twice;the_same-command_check_compares_that_name_for_the_eighth_KPI,not_a_new_Epic_16_file;pack-first's_14-day_name_comes_from_Epic_15(U-138)
- 2026-12-09T10:33:52Z status=resolved-by:16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm by=burndown note=missed_at_16.1_adjudication;the_eighth_KPI's_14-day_figure_is_compared_with_what_the_same_command_produces:ci/tier2/settings.test.sh_step_2(stock.shippable.14.units_of_step-1-engine.json_among_the_moved_figures)+MinimumDaysTest;13.2's_Fourteen_stays_plug-in-scoped_by_its_own_design

### DW-453: U-134 is not yet in other stories planning text: epics.md Story 9.4 L3876, 16.2 L4917, 26.3 L6432, UX-DR34 L419 and UX-DR106 L587 still quote $31,660.00 and $96,134.00
- source: spec-13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: contract/settings.json and contract/decisions.json now serve $31,661.00 and $96,135.00 (13.2 grant); the same lines read the old figures on feature/OCD_OcuDocket_Build at cf390bdb
- 2026-12-08T07:23:00Z status=escalated owner=burndown by=cr note=orchestrator amends other epics blocks (cf. DW-446/447 there); epic-13-context.md L27 and L35 are stale too
- 2026-12-08T22:07:24Z status=resolved-by:13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=merge_gate note=U-134_figures:13.1_block_fixed_by_Epic_13;UX_and_planning_text_by_orchestrator(77abee83,5caf9d9f);Story_16.2_L4917_fixed_on_Epic_16's_branch(arrives_at_its_merge);remaining_mentions_are_replaces-quotes_and_the_DW-281_summary

### DW-454: Flow/Confirm.cls recomputes without Context.Reload; a job whose plan writes a setting would recompute on the old value
- source: spec-13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Confirm.cls L83 calls RecomputeAfter(context) with no reload; Approve.cls reloads since the 2026-12-08 grant (Q1 (b)); no job plan writes OcuSetting today
- 2026-12-08T07:23:00Z status=wontfix-theoretical owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=cr note=real when a job plan sets an OcuSetting row; then Confirm needs the same reload, a Flow edit to escalate

### DW-455: The Approve reload was re-run at tier 2 only (ApproveTest); ci/tier3/approve.test.sh and ApproveFlowTest were not run against it
- source: spec-13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule.md | severity: low | fix-risk: low | footprint: in-story
- evidence: spec Shared surfaces names approve.test.sh; implement and QA ran ApproveTest 17 of 17 only
- 2026-12-08T07:23:00Z status=wontfix-accepted owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=cr note=reopen_if=approve.test.sh or ApproveFlowTest red on the first merge CI run after 13.2

### DW-475: No check reads CandidateKpiFixture's minimum days back after the last unload: a caller that skips ReleaseMinimum leaves 14 silently
- source: spec-13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule.md | severity: low | fix-risk: low | footprint: in-story
- evidence: cr-2 measured: ci/tier3/confirm.test.sh with the pre-patch Unstage left minimum-days 14 and ^OcuDocketCandidateMinimum=21 with confirm_fails=0; no class or script reads the setting after its cleanup
- 2026-12-08T17:06:30Z status=wontfix-accepted owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=cr note=reopen_if=a tier stack reads minimum-days other than 21 or holds ^OcuDocketCandidateMinimum after its last class or script
### DW-449: remove-expired-stock: detect returns [] when the engine refuses to value the stock, so the job reads withdrawn until a restore while expired lots are in stock, and nothing says why (AD-27: not returned means the condition is false)
- source: spec-14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th.md | severity: med | fix-risk: high | footprint: out-of-footprint
- evidence: detect catches the engine's ValueError (two prices, no price, a fraction) and _readable drops rows it cannot read; a raise stops every recompute (plugins.detect PluginError); decided in-stage, no ruling
- 2026-12-08T06:52:40Z status=escalated owner=burndown by=cr note=decide: amend AD-27 for refused data, or surface it (health view); only test fixtures make two prices today
- 2026-12-08T18:24:06Z status=wontfix-accepted owner=14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th by=merge_gate note=decided:AD-27_kept;supplied_data_cannot_trigger_it(only_test_fixtures_make_two_prices);no_open_health-view_story(Epic_20_merged);reopen_if_any_dataset_makes_the_engine_refuse_to_value_stock

### DW-450: ci/tier3 scripts each repeat the same one-line helpers (pass, fail, session, get, post, outcome, validate); remove-expired-stock.test.sh is the fifth copy (Rule 2)
- source: spec-14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: approve, confirm, listed-install, settled-reset and remove-expired-stock under ci/tier3/ define the same helpers; no shared helper file exists
- 2026-12-08T06:52:45Z status=wontfix-accepted owner=14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th by=cr note=reopen_if=a fix to one of these helpers has to be repeated in another ci/tier3 script
### DW-440: Press deadline: the reconcile budget (8 s) + the 30 s product Client timeout + the 20 s ActionWithin wait can reach 58 s, past the 45 s press deadline (Epic 10 retro A-2; inference): put ActionWithin in the press-deadline pin, measure an Approve queued behind a reconcile, and fix (move AwaitAction, shorten ActionWithin, or amend Reconcile bounds), with a test that forces the worst case
- source: epic-10-retro-2026-12-07.md | severity: high | fix-risk: med | footprint: out-of-footprint
- evidence: Reconcile bounds row (8 s), Client timeout 30 s, Action.ActionWithin 20 s vs Flow/Press 45 s deadline under the gateway's 60 s; correctness risk per owner answer U-131
- 2026-12-08T03:57:57Z status=routed owner=16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm by=merge_gate note=U-131: forcing test required
- 2026-12-08T04:02:57Z owner=12-0-epics-10-11-and-20-deferred-cleanup by=orchestrator note=moved_from_16-2(Flow_grant_2026-12-08)
- 2026-12-08T15:04:06Z status=resolved-by:12-0-epics-10-11-and-20-deferred-cleanup by=adjudication note=AwaitAction_capped_at_deadline-OutsideWait;Budget_5;ActionWithin_in_pin;forcing_tests_ApproveTest+approve.test.sh_check5(41.04s_applied);E-146
- 2026-12-08T23:36:53Z occurrence=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=cr note=failed_Approve_now_waits_AwaitAction_too_(AD-9_report),so_its_worst_case_holds_ActionWithin_20s_as_the_done_path

### DW-441: Executor: after a data API call that fails after the product committed, re-read row k and put it back when it differs from its journaled before-state (Epic 10 retro A-3; inference); tier 2 fixture that writes then errors; amend Story 10.1's 'rows k-1 to 1' wording
- source: epic-10-retro-2026-12-07.md | severity: high | fix-risk: med | footprint: out-of-footprint
- evidence: the executor puts back rows k-1..1 only; a call that commits then errors leaves row k changed; correctness risk per owner answer U-131
- 2026-12-08T03:57:57Z status=routed owner=16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm by=merge_gate note=U-131: forcing test required
- 2026-12-08T04:02:57Z owner=12-0-epics-10-11-and-20-deferred-cleanup by=orchestrator note=moved_from_16-2(Flow_grant_2026-12-08)
- 2026-12-08T15:04:06Z status=resolved-by:12-0-epics-10-11-and-20-deferred-cleanup by=adjudication note=Executor.Reread_row_k+Differs(ExecutorCompare);ExecutorTest_commit-then-error_fixture(red_without_reread)

### DW-442: Feed health: a feed command's events do not count in the feed-health cube when Recompute.Apply's bridge call fails (E20 retro F-3, F-7)
- source: epic-20-retro-2026-12-07.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Recompute.Apply builds the own cubes only after the bridge result decides; a failed bridge leaves the health cube without the command's events (retro F-3)
- 2026-12-08T04:02:58Z status=routed owner=12-0-epics-10-11-and-20-deferred-cleanup by=x0 note=E20 A-2; Story 12.0 AC; failing-bridge test
- 2026-12-08T15:04:06Z status=resolved-by:12-0-epics-10-11-and-20-deferred-cleanup by=adjudication note=Feed.Run_builds_own_cubes_after_failed_recompute;FeedHealthTest_failing-bridge

### DW-443: Lists.Listed parses an item's detail JSON without a guard: a malformed detail throws inside the listing read (Epic 10 retro A-5, F-10)
- source: epic-10-retro-2026-12-07.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: E10 A-5 names it; Flow/Lists.cls moved to Epic 14 (orchestrator 2026-12-08), so it waits for Epic 14's merge
- 2026-12-08T04:19:58Z status=routed owner=12-3-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=x0 note=after Epic 14 merges: integrate forward first, then guard Lists.Listed's detail parse with a test (orchestrator 2026-12-08)
- 2026-12-09T16:15:18Z owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=orchestrator note=moved_with_12.3_to_Epic_17(U-155);Epic_17_re-owns_to_the_new_story_key_at_insert
- 2026-12-09T23:44:35Z status=routed owner=17-5-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=orchestrator note=U-155_story_12.3_moved_into_Epic_17_as_17.5;re-owned_at_insert
- 2026-12-10T06:26:55Z status=resolved-by:17-5-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=adjudication note=Lists.Listed_skips_non-JSON_detail_with_warning_in_own_Try;ListedDetailTest+decisions.test.sh_step_9;mutation_baseline_Lists.cls_red(QA)

### DW-458: Hosted run 13 tier 2 red: ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget read 5 clock seconds against its 5 s bound (about 686 HTTP calls per failed run on a whole-second clock; reproduced at 0.6-0.75 CPU)
- source: run 47984513045 (ci-check/feature-run-3 at 75e6eadd); run13-diagnosis.md | severity: high | fix-risk: med | footprint: in-epic
- evidence: ExecutorTest.cls:555 AssertTrue failed; story-class red inherited from Story 10.1; passes uncapped and at 1-2 CPUs
- 2026-12-08T07:46:37Z status=routed owner=12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside by=orchestrator note=Planner ruling 2026-12-08: sub-second elapsed via Press, drop the second GET, pin at --cpus 0.6, tier 2 failure print + artifact, timeout 45; no hosted run
- 2026-12-08T17:32:32Z status=resolved-by:12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside by=adjudication note=Core.Clock.Ticks+Press.Since_elapsed<5.0;one_GET_per_row_dropped;--cpus_0.6:5/5_pass_worst_4.248s;tier2_850/850_local;bound_5s_unchanged

### DW-459: Action.PressedSeconds repeats Press.Seconds' instant-to-seconds conversion (Press.cls was outside 12.0's grant)
- source: spec-12-0-epics-10-11-and-20-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Action.cls PressedSeconds and Press.cls Seconds both convert with $ZDateTimeH arithmetic; a change to one leaves the deadline cap out of step with Press.Await
- 2026-12-08T07:46:37Z status=routed owner=12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside by=harvest note=Story 12.5 holds Press.cls (run-13 grant) and adds the sub-second elapsed reading there: unify the conversion
- 2026-12-08T17:32:32Z status=resolved-by:12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside by=adjudication note=Press.SecondsOf_one_conversion(Press.Seconds,Action.PressedSeconds)

### DW-460: Feed.Run's first Apply call site (after a failed write of the readings) is not pinned by a test
- source: spec-12-0-epics-10-11-and-20-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-story
- evidence: reverting the first site to a bare Apply leaves every test green; needs a DataApi write-failure seam
- 2026-12-08T07:46:37Z status=open owner=12-0-epics-10-11-and-20-deferred-cleanup by=harvest note=QA may pin it; else adjudication
- 2026-12-08T15:04:06Z status=resolved-by:12-0-epics-10-11-and-20-deferred-cleanup by=adjudication note=QA2_FeedHealthTest.TestAFeedCommandWhoseReadingsWriteAndBridgeCallBothFailStillCountsItsEvent(mutation_red)

### DW-461: Reconcile.Ready() is asserted only where it equals SavedCopy.IsReady() = 1; no test runs the real Ready() on a not-ready instance
- source: spec-12-0-epics-10-11-and-20-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-story
- evidence: a Ready() that always answers 1 passes ReconcileRulesTest and CandidateReconcileTest
- 2026-12-08T07:46:37Z status=open owner=12-0-epics-10-11-and-20-deferred-cleanup by=harvest note=QA may pin it; else adjudication
- 2026-12-08T15:04:06Z status=resolved-by:12-0-epics-10-11-and-20-deferred-cleanup by=adjudication note=QA2_ReconcileRulesTest.TestTheRealReadyOfAReconcile...(mutation_red)

### DW-462: Spine row 'Reconcile bounds' still read 'inferred' after E-146 measured it
- source: spec-12-0-epics-10-11-and-20-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: E-146: 41.03 s
- 2026-12-08T07:46:37Z status=open owner=12-0-epics-10-11-and-20-deferred-cleanup by=harvest note=lead fixed the row at dev_complete
- 2026-12-08T07:46:37Z status=resolved-by:12-0-epics-10-11-and-20-deferred-cleanup by=harvest note=lead_edited_row_to_'measured_E-146:_41.03_s,_Story_12.0'

### DW-445: On the ocudocket-demo stack (2 vCPU droplet), after Epic 12's run-13 executor fix merges: run the 172-row apply and the failed run with its put-back (ExecutorTest's 172-set case) and record the elapsed time; each must be under 5 s
- source: orchestrator:run-13-diagnosis | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: hosted run 13 (2 vCPU runner) failed this bound; a local CPU cap cannot emulate the droplet's per-core speed; see .worktrees/.coordination/run13-diagnosis.md
- 2026-12-08T05:40:44Z status=routed owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=orchestrator note=Planner 2026-12-08; measurement on the demo host, recorded in the spec
- 2026-12-10T06:47:24Z status=resolved-by:18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=adjudication note=measured_and_recorded_on_the_demo(E-257,spec_live_step_7):applied_8.693/8.130_putback_12.999/12.447;bound_not_met->DW-542(escalated)
- 2026-12-10T22:22:15Z occurrence=28-1-publish-the-back-test-of-the-arrival-estimates by=ci note=hosted run 48648929024 (ci-check/epic28-run-1, sha 19d7b315) tier2: ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget failed run with put-back 5.196 s (bound 5 s) on the 2 vCPU runner; same tree green locally (tier2 969/969); Epic 28 changed no Flow code; no rerun (ruling)
- 2026-12-11T03:05:59Z occurrence=ci-check/epic17-run-2 by=lead note=hosted_run_48693836998_job_tier2(a01889c7):ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget_failed_run_with_put-back_5.149s_vs_5s;tree_unchanged_from_run-1(e967d116)_whose_tier2_was_green;no_rerun(orchestrator_ruling_2026-12-11)
- 2026-12-12T09:45:47Z occurrence=ci-check/epic24-run-1 by=lead note=hosted run 48951703566 (d1fff113) tier2: ExecutorTest:Test172 failed run with put-back 5.347 s vs 5 s; local at --cpus 0.6: base 5f86f5b0 4.21 and 4.13 s, head d1fff113 4.26 and 4.19 s; a bare raise of the 5 s limit is not a fix
- 2026-12-12T20:27:44Z status=routed owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md;Epic_18_branch_resolves_it_to_DW-542_(demo_host)_but_hosted_occurrences_on_12-11/12-12_keep_it_open
- 2026-12-13T06:54:27Z status=resolved-by:33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=adjudication note=ExecutorTest_Test172_asserts_exact_work_(173_reads,343_write_calls)_and_holds_the_put-back_to_the_counted_budget_5s*516/344=7.500s_with_the_hosted_basis_(48648929024,48693836998,48951703566:5.196/5.149/5.347s)_in_its_doc_comment;applied_run_keeps_5s;0.6CPU_5/5_and_0.4CPU_5/5_green_(cr_measurements);ci/tier.sh_prints_RES_timing_lines_for_the_hosted_proof_at_ci-check/epic33-run-1;demo-host_5s_check_stays_Epic_18_(DW-542);veto_U-228
- 2026-12-13T08:15:08Z occurrence=correction by=orchestrator note=U-234:the_demo_server_is_s-4vcpu-8gb(4_shared_vCPU),not_the_2_vCPU_droplet_this_entry's_title_says
- 2026-12-14T13:00:38Z occurrence=ci-check/epic26-run-1(run_49276244093,2f926855):failed_run_with_put-back_5.316s_vs_5s
- 2026-12-14T10:53:45Z occurrence=epic-34(ci-check/epic34-run-1_run_49254690690_tier2:ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget_failed_run_with_put-back_5.880_s,under_5_s)
- 2026-12-14T19:18:31Z occurrence=33-11-plan by=lead note=timing_data(Planner:no_work):at_0.3CPU_only_ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget_missed_its_bound;passes_at_0.6CPU

### DW-451: The guide finish line reads '1 have no data' when exactly one task check has no data (guide.finish.checks-no-data)
- source: spec-16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei.md | severity: low | fix-risk: low | footprint: in-story
- evidence: src/OcuDocket/Text/Guide.cls: {none}=1 gives 'and 1 have no data'
- 2026-12-08T07:19:54Z status=open owner=16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=harvest note=in-story; fix the count wording in this story's review
- 2026-12-08T08:01:16Z status=resolved-by:16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=cr note=Guide.cls now reads 'and {none} with no data.' (wording in veto item U-141)

### DW-456: web/browser/shippable-stock.spec.ts (Story 16.1, AC 4) runs in no CI path: no install-tier case installs with steps 1 and 2a and runs it
- source: spec-16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: default.sh runs web/browser with no OCD_SCREEN_STACK, so the spec skips; screen.sh and the other cases name their specs, none this one
- 2026-12-08T07:46:12Z status=routed owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=cr note=16.3's journey needs a 1 2a install-tier case too: run both specs there, one fresh install
- 2026-12-08T19:04:24Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=ci/install-tier.sh_--settings(steps_1_2a)_runs_shippable-stock.spec+settings.spec;install-probes_127min;rc0_108s

### DW-457: With no lot Shippable the shippable KPI may read no value, and KpiDeclaration.Figure's internal would then fail all of GET /v1/kpis (unverified)
- source: spec-16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Figure throws internal for a raw KPI with no value (Epic 4 rule, as ExpiredStockKpi); supplied data has shippable lots at 0 to 21 days
- 2026-12-08T07:46:16Z status=wontfix-theoretical owner=16-1-add-shippable-stock-under-the-current-minimum-days-as-the-ei by=cr note=real only if a dataset or minimum days leaves no Shippable lot and the product answers no value for it

### DW-465: ci/tier2/status.test.sh is red on the unmodified epic-16 base: a Feed command moves the state version after a restore (reported by Story 16.2's implement stage)
- source: spec-16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: seen on throwaway e162 on base 50963b3c; Flow/Feed.cls is held by Epic 12
- 2026-12-08T15:38:15Z status=routed owner=burndown by=harvest note=inherited; for the orchestrator (Feed.cls, Epic 12); not Story 16.2's
- 2026-12-08T19:15:03Z status=decision-pending owner=burndown by=burndown note=to_x0:route_to_Epic_12(Flow/Feed.cls_held;run-13_fix_story);recommended:routed_to_Epic_12's_Feed.cls_story
- 2026-12-09T19:53:52Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=unattended note=decision_sheet_Epic_16:Epic_12_closes_before_this_reaches_it;Epic_17_burn-down_takes_it(holding_key_17-2)
- 2026-12-10T08:20:05Z status=resolved-by:12-0-epics-10-11-and-20-deferred-cleanup by=burndown note=ci/tier2/status.test.sh_alone_on_fresh_stack_e17bd_14_PASS_rc=0(2026-12-10)+in_full_tier2_on_f7a37b9c_and_story_17.5_tree;Feed.cls_fixed_by_12.0(56b9a9cb)

### DW-470: contract/settings.json's listSettings example disagrees with what the settings area serves: id storm-warning-lookahead (served storm-look-ahead) and saves $31,660.00 and $96,134.00 (served $31,661.00 and $96,135.00, U-134); EXPERIENCE and UX-DR106 keep the old figures
- source: spec-16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: contract/settings.json:69,83,111 against StormLookAheadSetting.Key and the engine's figures; epics.md:4917 amended by U-134, UX-DR106 (epics.md:587) and EXPERIENCE.md:607 not; contract edits need a grant
- 2026-12-08T16:35:00Z status=routed owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=cr note=16.3 renders this list from the contract; its plan asks the lead for the contract and EXPERIENCE edit (U-134, DW-281)
- 2026-12-08T19:04:24Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=contract/settings.json:111_id_storm-look-ahead(orchestrator_grant);lines_69,83_arrive_with_Epic_13(U-134);settings-example.test.mjs

### DW-471: OcuDocket.Api.Settings.Declarations repeats the ordering of Api/Kpi.cls Declarations (a local sorted by place, then class name) instead of sharing one sorter (Rule 2)
- source: spec-16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: src/OcuDocket/Api/Settings.cls Declarations against src/OcuDocket/Api/Kpi.cls:85-111; sharing one sorter needs Api/Kpi.cls, an earlier epic's file outside Epic 16's footprint
- 2026-12-08T16:35:13Z status=wontfix-accepted owner=16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm by=cr note=reopen_if=a third list sorts declarations by a place parameter, or a story edits Api/Kpi.cls Declarations

### DW-472: OcuDocket.Flow.MinimumDays.Fail repeats Action.Failed's entry, log and fill calls without the candidate, because Action.Failed always fails a candidate (Rule 2, reason stated in the spec)
- source: spec-16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: src/OcuDocket/Flow/MinimumDays.cls Fail against src/OcuDocket/Flow/Action.cls Failed (:212); Action.cls is held by Epic 12; the spec's Design Notes state the reason
- 2026-12-08T16:35:13Z status=wontfix-accepted owner=16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm by=cr note=reopen_if=Action.Failed gains a path with no candidate, or a second Action subclass with no candidate copies Fail

### DW-476: DW-371 residual: the in-place region and the todo strip's container are created with their failure notice when a failure follows a ready state, so the region is not in the page from the first render there
- source: spec-16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: in-place.component.html and todo-strip.component.html put ocu-status in a state branch; hoisting changes strip.spec.ts and decision-count assertions, barred until Epic 12 Story 12.3 splits them (orchestrator 2026-12-08)
- 2026-12-08T18:17:27Z status=routed owner=burndown by=harvest note=for the orchestrator to route to Epic 12 after Story 12.3's split
- 2026-12-08T18:49:03Z occurrence=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree
- 2026-12-08T19:15:03Z status=decision-pending owner=burndown by=burndown note=to_x0:route_to_Epic_12_after_Story_12.3's_split(in-place.component,todo-strip.component;strip.spec.ts);recommended:routed_to_12.3_or_the_next_Epic_12_story
- 2026-12-09T19:53:52Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=unattended note=decision_sheet_Epic_16:to_the_moved_12.3_story_in_Epic_17(U-155;web_spec_split/status_region);Epic_17_re-owns_at_insert
- 2026-12-09T23:44:35Z status=routed owner=17-5-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=orchestrator note=U-155_story_12.3_moved_into_Epic_17_as_17.5;re-owned_at_insert
- 2026-12-10T03:08:13Z status=routed owner=17-6-split-the-two-largest-web-specs-and-keep-the-status-region-f by=split note=Story_17.5_split:web_spec_split_and_DW-476_to_17.6
- 2026-12-10T08:12:54Z status=resolved-by:17-6-split-the-two-largest-web-specs-and-keep-the-status-region-f by=adjudication note=ocu-status_first_child_of_in-place_region_and_strip_.rows_from_first_render;status-regions*.spec.ts;template-revert_mutations_red(QA);residual_orphan_Confirm_notice_filed_DW-547(escalated)

### DW-477: Eight templates (decision-list, decision-view, kpi-grid, humidity-tile, health-view, task-check, next-expiring-check, todo-strip) have only the static status-hosts.test.mjs scan for 'in the page from the first render', which cannot see persistence
- source: spec-16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree.md | severity: med | fix-risk: low | footprint: in-story
- evidence: a host moved inside an @if in one of the eight passes every test; status-regions.spec.ts covers six others
- 2026-12-08T18:17:27Z status=open owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=harvest note=in-story test gap: close in QA or review (node-identity cases like status-regions.spec.ts)
- 2026-12-08T19:04:24Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=QA_status-regions-views.spec.ts_one_node-identity_case_per_template;8_mutations_red
### DW-446: Every figure in the assembled README, the listing and the TL;DR equals the engine's figure as the screen shows it, never a hand-worked PRD figure (U-134: $31,661 and $96,135 for the shipping rule's 14- and 0-day savings): a check fails on any README figure that differs from expected/ and the screen
- source: owner answer U-134 | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: PRD addendum hand-worked figures differ by $1 from the engine (DW-281); a judge must never see two figures for one saving
- 2026-12-08T06:21:21Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=orchestrator note=U-134 condition
- 2026-12-16T06:15:46Z status=resolved-by:30-1-write-the-readme-s-whole-entry-parts by=adjudication note=build_2d6473e6+QA+review_(see_spec_30-1);README_gates_pass

### DW-447: The guide's figures equal the engine's as the screen shows them, never a hand-worked PRD figure (U-134: $31,661 and $96,135)
- source: owner answer U-134 | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: same as the README check; the guide is PRD-derived text
- 2026-12-08T06:21:21Z status=routed owner=19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=orchestrator note=U-134 condition
- 2026-12-12T23:21:23Z status=resolved-by:19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=adjudication note=delivered in bff1e97e plus review patches: no figure in Part 1 texts (part1-steps.spec.ts no-figure test), titles served

### DW-463: Executor: a write call that times out and that the product commits after the immediate re-read of row k leaves row k changed alone, rows k-1 to 1 put back and changes not stopped
- source: spec-12-0-epics-10-11-and-20-deferred-cleanup.md | severity: med | fix-risk: high | footprint: in-epic
- evidence: Client.Send answers a timeout (httpCode 0) as internal like any failure and Executor.RowKChanged re-reads row k at once, so a server-side commit that lands after the client's 30 s timeout is not seen (inference: needs a data API write slower than Client.Timeout; edge-case-hunter, code review 12.0)
- 2026-12-08T15:01:51Z status=escalated owner=burndown by=cr note=decide: a timed-out write as unknown (not-put-back, stop changes) vs accept the race; needs a Client timeout marker
- 2026-12-09T23:40:05Z status=wontfix-accepted owner=burndown by=unattended note=decision sheet Epic 12; veto U-166; reopen if the product client gains a timeout marker
- 2026-12-09T23:42:32Z note=U-166 kept by the owner via the Planner with a condition: public text names this limit; routed as DW-526 to Story 30.1
- 2026-12-14T05:35:41Z occurrence=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=spec_gate note=F3:in_the_limit_case_the_failed_log_entry_reads_Nothing_was_changed;docs/architecture.md_now_names_the_limit

### DW-464: Reconcile: a kind the budget cuts inside its analyses on every run stays the first kind and delays the other kinds' steps 3 to 6 until its analyses are started
- source: spec-12-0-epics-10-11-and-20-deferred-cleanup.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Reconcile.Run sets next to the cut kind (AC 3; spine row Reconcile bounds), so a kind whose steps 1 to 4 spend the 5 s budget each run keeps first place; bounded by the product's own task, which starts each new issue's analysis within a minute (blind-hunter, edge-case-hunter, code review 12.0)
- 2026-12-08T15:01:55Z status=by-design owner=12-0-epics-10-11-and-20-deferred-cleanup by=cr note=AC 3 and the spine row Reconcile bounds rule it; the class doc's no-starvation claim corrected in review

### DW-473: Executor journals the check-time record as a row's before-state: a product-side cascade from a row on another uid (a line change recomputing its order) could leave it stale (unverified)
- source: spec-12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside.md | severity: med | fix-risk: med | footprint: in-story
- evidence: Executor.cls WriteRow reuses records(object,uid) from Check; PurchaseOrder delete always re-reads; no case found
- 2026-12-08T16:59:20Z status=open owner=12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside by=harvest note=QA/CR: probe one cascade (line set then order row) on a stack; else adjudicate
- 2026-12-08T17:31:24Z occurrence=12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside
- 2026-12-08T17:32:32Z status=resolved-by:12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside by=adjudication note=QA_probe:line_set/create/delete_leave_order_fields;order_set_leaves_lines;ExecutorTest.TestALineRowLeavesItsOrders...(cascade_mutant_red);AD-11_plan_is_only_writer

### DW-474: No automated test runs ci/tier.sh's failed-method and failed-assert SQL on a real instance (ci/tests/tier.test.sh fakes the session)
- source: spec-12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside.md | severity: low | fix-risk: low | footprint: in-story
- evidence: ci/tier.sh:246-248; run by hand once
- 2026-12-08T16:59:20Z status=open owner=12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside by=harvest note=QA may pin it with a deliberately failing class on a stack; else wontfix-accepted with a probe
- 2026-12-08T17:32:32Z status=resolved-by:12-5-fix-the-hosted-tier-2-red-the-executor-s-172-row-run-inside by=adjudication note=ci/tier2/tier-failures.test.sh_runs_tier.sh_failure_SQL_on_real_instance(mutant_red)

### DW-478: Approve.cls's class doc still describes the oldest-pending press match after Story 12.4's DW-412 (b) (Analysis.Decided names the press id)
- source: spec-12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Flow/Approve.cls class doc; Approve.cls held by Epic 13 until it merges (orchestrator ruling 2026-12-08)
- 2026-12-08T18:20:31Z status=routed owner=burndown by=orchestrator note=fix after Epic 13 merges; do not edit Approve.cls before
- 2026-12-09T04:36:28Z owner=12-2-cancel-or-defer-the-lines-that-can-still-be-stopped by=runner note=Epic 13 merged; fix the class doc with 12.2's granted one-line Approve.cls seam
- 2026-12-09T15:59:49Z status=resolved-by:12-2-cancel-or-defer-the-lines-that-can-still-be-stopped by=adjudication note=Approve.cls class doc rewritten for the press-id match (Action.PressOf), corrected again at review
### DW-483: flake: tier 2 ConfirmTest fails when an earlier class in the same session loaded the Python bridge (The Python packages were copied after this process loaded them)
- source: spec-15-2-show-humidity-rounded-down-on-every-screen.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: HumidityTest then ConfirmTest in one session fails; ConfirmTest alone passes; 2 of 3 full tier 2 runs failed it, reruns passed; baseline unchecked
- 2026-12-08T21:02:37Z status=routed owner=burndown by=harvest note=unverified on baseline; settle at the burn-down: reproduce on 5cf12268, then make ConfirmTest own its bridge state or ci/tier.sh order-proof
- 2026-12-08T21:29:39Z occurrence=15-2-show-humidity-rounded-down-on-every-screen
- 2026-12-08T21:29:39Z status=routed owner=burndown by=cr note=tier.sh runs each class in its own session, 1-session repro is not the tier 2 cause; suspect a long-lived gate job
- 2026-12-08T21:29:39Z status=routed owner=burndown by=cr note=s152c: ConfirmTest right after HumidityFigureScopeTest failed 1/19 (state version moved); rerun 19/19: inconclusive
- 2026-12-08T22:07:43Z status=resolved-by:15-2-show-humidity-rounded-down-on-every-screen by=harvest note=cause_corrected:not_the_Python_bridge;the_first_recompute_with_2a_on_writes_pack-first-list__all(Story_15.1)_and_its_issue/listing_moves_the_state_version_inside_ConfirmTest's_first_tests;baseline_5cf12268_fails_the_same_on_a_fresh_stack;fixed_by_ConfirmTest.Rest()_in_OnBeforeAllTests(commit_ebef41aa);red_without_fix_shown
- 2026-12-08T22:22:57Z status=routed owner=burndown by=cr note=cr-2: Rest() fix shown on fresh stacks fwd+rev (s152r); tier 2 order not run; close on a green ci/tier.sh 2
- 2026-12-08T23:37:01Z status=resolved-by:15-2-show-humidity-rounded-down-on-every-screen by=burndown note=two_full_local_tier2_runs_on_merged_tree_479ffc6c:ConfirmTest_19/19_both_times(Rest()_in_OnBeforeAllTests)

### DW-486: IssueKpiDeclaration.ShownOf repeats Product/Analysis.ReplacedOf's kind-to-declaration lookup (Rule 2 copy, weak reason)
- source: spec-15-2-show-humidity-rounded-down-on-every-screen.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Both scan Subclasses.Loaded(IssueKpiDeclaration) and match KindId line for line; one shared lookup means editing Analysis.cls, a production process pinned only at tier 3
- 2026-12-08T21:29:28Z status=wontfix-accepted owner=15-2-show-humidity-rounded-down-on-every-screen by=cr note=reopen_if=a third Subclasses.Loaded KindId lookup is added, or ShownOf and Analysis.ReplacedOf stop matching alike

### DW-488: ConfirmTest.Rest repeats IssueKpiFixture.ListRecorded's recompute-then-reconcile poll loop in a test class (Rule 2, no sibling named)
- source: spec-15-2-show-humidity-rounded-down-on-every-screen.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Rest (ConfirmTest.cls L114-133) sends one Recompute then polls SendCommand(Reconcile) with Hang, as ListRecorded (IssueKpiFixture.cls L104-134) does; the spec names neither
- 2026-12-08T22:22:57Z status=wontfix-accepted owner=15-2-show-humidity-rounded-down-on-every-screen by=cr note=reopen_if=a second test class needs a settle before counting the state version (move Rest/Waiting to IssueKpiFixture)
### DW-480: Story 13.2's tier3 term (101 + 7 = 108) and Story 14.1's (101 + 5 = 106, on the feature branch) edit the same ci.yml and package-files.test.sh lines
- source: spec-13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: feature 525ba1d2/62c761e6: ci.yml '101 + 5 = 106', tier3_expired = 5, mutants 20/29/81/101; OCD-epic13 f8a97d6c: '101 + 7 = 108', tier3_shipping = 7, mutants 20/29/101
- 2026-12-08T18:30:34Z status=wontfix-accepted owner=13-2-apply-the-chosen-minimum-days-or-keep-the-3-week-rule by=cr note=reopen_if=package-files.test.sh red on the merged tree; resolve at merge: both terms, 113, one chained comment, re-aim mutants
### DW-466: ci/tier3/settled-reset.test.sh, a named shared surface of Story 14.1, has never run with the remove-expired-stock job at step 2a
- source: spec-14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th.md | severity: high | fix-risk: low | footprint: in-story
- evidence: Unverified (maybe-false): cycle log full_suite_final lists listed-install and settled-reset as FAIL_infra (stack cap, nothing started), and cr-1 says not run. A static read finds that settled-reset filters strip and decision rows by zz- uids and pins no roster; listed-install runs at steps 0 1, so the job is never loaded
- 2026-12-08T15:54:17Z status=routed owner=14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th by=cr note=maybe-false, HIGH only if red; settle at smoke: run settled-reset.test.sh with 2a on; green -> resolved-by
- 2026-12-08T16:04:50Z status=resolved-by:14-1-list-expired-stock-leave-the-packaging-lot-out-and-remove-th by=adjudication note=lead ran ci/tier3/settled-reset.test.sh with step 2a on and the job present (base stack s14sm3 from the working tree): settled_fails=0, 31 PASS; listed-install also 0 fails

### DW-469: flake: ci/install-tier/ipm.sh clean 'the step after the install' requires the background job to have polled at least once while IPM's transaction was open; on a GitHub runner the transaction ended before the first poll (RES after passed|0)
- source: ci-check/epic14-run-1 run 48101797741 job ipm-install | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: hosted run 48101797741 ipm-install: FAIL clean: the step after the install: 'RES after passed|0', jobs '1' (every other check passed); the same case locally on c4877035: 40 PASS, 0 FAIL, polled 1 time; no install or IPM code changed in Epic 14
- 2026-12-08T16:30:55Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=ci note=timing race in the check, not a product defect: assert polls >= 1 only when the transaction outlasted one poll interval, or accept polls=0 with the step passed
- 2026-12-08T18:21:19Z note=hosted run 48119192669: ipm-install passed on the same product code (confirms the flake)
- 2026-12-08T18:28:44Z status=routed owner=17-0-epic-14-deferred-cleanup by=x0 note=Contest_Planner_ruling_2026-12-08:fix_the_check's_timing_race_(run_48101797741);diagnose_first
- 2026-12-08T20:43:27Z status=resolved-by:17-0-epic-14-deferred-cleanup by=adjudication note=real-install_check_judged_by_outcome;held-transaction_check_requires_polls>=1(red_on_no-wait_and_polls+0_mutations);--ipm_clean_42_PASS;hosted_proof_at_ci-check/epic17-run-1
- 2026-12-08T18:26:08Z status=routed owner=burndown by=orchestrator note=planner_2026-12-08:flakes_not_waived;release_needs_one_fully_green_hosted_run;for_Epic_17_Story_17.0(re-own_to_its_17-0_key);diagnose_from_hosted_logs/artifacts_first;no_reruns
- 2026-12-10T07:05:21Z status=escalated owner=burndown by=burndown note=for_orchestrator:re-own_to_Epic_17's_17-0_key_when_it_exists(planner_2026-12-08);install-tier_flake_in_shared_ci/install-tier;not_Epic_18_work
- 2026-12-13T08:10:06Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=unattended note=decision_sheet_Epic_18:ipm.sh_flake_with_the_install-tier_flakes
- 2026-12-13T15:36:20Z status=resolved-by:33-3-close-the-install-and-python-unit-flakes by=adjudication note=cause:_held.cos_held_the_transaction_with_a_fixed_Hang_5,_so_the_check_needed_a_poll_inside_5s;_fix:_wait_until_the_job_is_seen_paused_(HANG_in_OcuDocket.Ops.Installer),_prints_seen=1;_Hang_0_mutant_seen=0_red

### DW-479: flake: hosted tier2 run 48119192669 failed OcuDocket.Test.Flow.ChangesTest (2 methods, names not printed) and ci/tier2/humidity-task.test.sh (the recorded storm warning read 'failed'); both passed in hosted run 48101797741 and locally on the same product code
- source: ci-check/epic14-run-2 run 48119192669 job tier2 | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: run 48119192669 tier2: 2 failed methods in ChangesTest, humidity-task FAIL 'storm-warning__recorded-sample_20261207T0200Z is failed'; local fresh stack: ChangesTest 26/26 forward and reversed; local tier2 (1084 s) passed both; run 1 passed both
- 2026-12-08T18:21:30Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=ci note=hosted-runner timing (inference, like run 13): print failed methods and assertions in tier.sh output, then reproduce under a CPU cap
- 2026-12-08T18:23:55Z status=routed owner= by=merge_gate note=diagnose_first:ChangesTest_deadline_assertions_read_the_whole-second_Press.Seconds_clock(line_564)_like_run_13;measure_with_Core.Clock.Ticks_if_so;humidity-task_failure_likely_a_cascade(recorded_storm_warning_left_failed);run_14_tier2_green
- 2026-12-08T18:24:06Z status=routed owner=burndown by=merge_gate note=correction_of_the_empty-owner_trailer_above;for_Epic_12_Story_12.4(re-own_to_its_12-4_key);diagnose_first:ChangesTest_deadline_assertions_read_the_whole-second_Press.Seconds_clock_like_run_13;measure_with_Core.Clock.Ticks_if_so;humidity-task_likely_a_cascade;run_14_tier2_green
- 2026-12-08T18:28:44Z status=routed owner=burndown by=x0 note=kept_for_Epic_12_Story_12.4_per_merge_gate(2026-12-08);its_12-4_key_is_absent_from_this_branch's_tracker_so_ledger.sh_cannot_own_it_here;needs_Core.Clock.Ticks_(Epic_12);the_orchestrator_re-owns_post-merge
- 2026-12-10T08:20:05Z status=resolved-by:12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len by=burndown note=restating_12.4's_adjudication(2026-12-08T21:57:46Z)_whose_trailers_union-merge_placed_under_DW-504's_heading:ChangesTest_x3+ExecutorTest_pass;sweep_to_Core.Clock.Ticks;humidity-task_filed_DW-481

### DW-482: browser specs: humidity-task and warehouse-task repeat the step 5/6 sequence (way, table, stepDone, home) in a local loop, not task-steps.ts helpers
- source: spec-17-0-epic-14-deferred-cleanup.md | severity: low | fix-risk: med | footprint: in-story
- evidence: pre-existing copy in humidity-task.spec.ts:139-152 and warehouse-task.spec.ts:107-120; their stepDone calls have no deterministic test (code review 1, blind-hunter)
- 2026-12-08T20:34:25Z status=wontfix-accepted owner=17-0-epic-14-deferred-cleanup by=cr note=reopen_if=a change to that loop must be made in both specs, or either loop flakes on a hosted run

### DW-490: install-probes timeout-minutes (122) and its sizing comment and package-files pin carry no term for Story 17.1's --log case
- source: spec-17-1-read-the-decision-log.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Hosted install-probes took 43.5 to 56.7 min of 122 (runs 48160810859, 48123681255, 48167596118); --log is about 3 min locally (about 6 hosted), so the job fits; the budget comment's sum omits --log
- 2026-12-08T23:22:07Z status=by-design owner=17-1-read-the-decision-log by=cr note=spec task: ci.yml gets one --log step and nothing else (ruling A(4)); the lead adds the term when merging the lanes' budgets
- 2026-12-09T04:06:46Z occurrence=17-2-open-a-settled-decision-read-only-from-its-log-entry
- 2026-12-09T07:07:25Z occurrence=17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse note=--log grows: a stage after the reset (76-126 s) and two on-screen Approves; log_seconds not measured
- 2026-12-13T10:52:16Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=owner note=Ple_nner_audit_2026-12-13he_basis
- 2026-12-14T03:19:40Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=adjudication note=ci.yml_limit_re-based_by_Story_3.5_rule_with_every_term_in_the_comment(tier3_157,install-probes_154,static_basis_31.6);package-files.test.sh_pins_and_mutants_red(spec_Verification)

### DW-491: AD-15 says a clock time shows after a catalog label; the decision log entry shows its date and time with no label (column one over Data as of)
- source: spec-17-1-read-the-decision-log.md | severity: low | fix-risk: med | footprint: in-story
- evidence: web/src/app/log/log-entry.component.html .when .at renders formatInstant(at,'date-time') with no label; epics Story 17.1 AC and UX-DR102 fix this layout; the view's zone line names the times
- 2026-12-08T23:22:07Z status=by-design owner=17-1-read-the-decision-log by=cr note=spec-bound: epics AC 3 and UX-DR102 define column one with no head row; reopens only via a spec or AD-15 amendment

### DW-492: print.css does not hide the guide's Next step pill on a decision row, so a printed list would show it once the guide marks a row on the real home view
- source: spec-17-1-read-the-decision-log.md | severity: low | fix-risk: low | footprint: in-story
- evidence: decision-row.component.html shows ocu-status-pill tone guide when NEXT_STEP_UID names the row; today only decisions/gallery/decisions-harness.ts writes NEXT_STEP_UID
- 2026-12-08T23:22:07Z status=wontfix-theoretical owner=17-1-read-the-decision-log by=cr note=real once Epic 19's guide writes NEXT_STEP_UID on the real home view; fix: hide ocu-decision-row ocu-status-pill[data-tone=guide] in print.css
- 2026-12-12T20:49:37Z status=routed owner=19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=spec_gate note=reopened: real now that Story 19.1 writes NEXT_STEP_UID on the real home view; FE-3 in 19.1 under ruling U-213
- 2026-12-12T23:21:23Z status=resolved-by:19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=adjudication note=delivered in bff1e97e plus review patches: FE-3 print.css hides the pill; gallery and stack print checks on real rows

### DW-493: Story 17.1 browser step (e): the minimum-days change as the third log entry, first in the list (AC 6's third press) waits for Epic 16's merge (Story 16.2's command); the rest of 17.1 is done
- source: spec-17-1-read-the-decision-log.md | severity: med | fix-risk: low | footprint: in-footprint
- evidence: orchestrator ruling A item 3; step (e) task unchecked in the 17.1 spec; decision-log.spec.ts has no settings-change press yet
- 2026-12-08T23:52:59Z status=routed owner=17-3-constant-sql-text-for-the-seven-allow-listed-reads by=harvest note=do_after_integrating_forward_past_Epic_16's_merge;ask_the_orchestrator_if_Epic_16_has_not_merged_when_17.2_is_done
- 2026-12-10T03:01:51Z status=resolved-by:17-3-constant-sql-text-for-the-seven-allow-listed-reads by=adjudication note=decision-log.spec.ts_(e)_min-days_change_newest_of_3_entries_no_decision_link;put-back+afterAll;15/15_full_file_on_fresh_stack(QA,CR);value_14->7->14

### DW-499: A no-answer press that ApprovePress still carries shows its failure notice and Try again on the read-only settled view; the notice's Decision log link leads there through the log entry
- source: spec-17-2-open-a-settled-decision-read-only-from-its-log-entry.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: decision-view binds [press]=carriedPress() for every origin; option-block draws the failure notice for a no-answer press even when read-only; only Try again, a new action or a reset clears it
- 2026-12-09T04:06:46Z status=escalated owner=burndown by=cr note=fix is one line in decisions/** outside grant 11107e9c (no press when settledOnly, or clear on a settled read)
- 2026-12-09T04:26:03Z status=routed owner=17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse by=orchestrator note=decided_early_by_orchestrator(planner_request_2026-12-09)
- 2026-12-09T07:08:37Z status=resolved-by:17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse by=adjudication note=carriedPress_null_under_settledOnly(6a4ee1fd);CARRIED_PRESS_unit_a_b;browser_(i)_light_dark;QA+CR_mutations_red

### DW-500: Browser tests (i) and (j) of decision-log.spec.ts rely on the earlier serial tests' Approve and Confirm, and (j) leaves its stack reset with the step list rewritten
- source: spec-17-2-open-a-settled-decision-read-only-from-its-log-entry.md | severity: med | fix-risk: high | footprint: in-story
- evidence: (i) expects zz-test-decision__zz-t02 settled and exactly 2 log entries made by the DW-419 and Confirm tests; (j) starts from the same; run alone on a fresh stack, (i) fails at its precondition
- 2026-12-09T04:06:46Z status=escalated owner=burndown by=cr note=own Approve in (i) changes the entry counts 17.1's tests pin and collides with DW-419's; a reset must run last
- 2026-12-09T04:26:03Z status=routed owner=17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse by=orchestrator note=decided_early_by_orchestrator(planner_request_2026-12-09)
- 2026-12-09T07:08:37Z status=resolved-by:17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse by=adjudication note=(i)_and_(j)_settle_own_decisions;(j)_last_restores_steps_and_restages;QA_(j)_then_(i)_same_stack_pass;17.1_tests_byte-identical

### DW-501: decision-log's hold-until-first-answer PendingTasks block is the third copy (decision-list, todo-strip); a shared helper needs a shell file outside the 17.2 grant
- source: spec-17-2-open-a-settled-decision-read-only-from-its-log-entry.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: decision-log.component.ts L46-54 repeats decision-list.component.ts L59-67 and todo-strip.component.ts L63-70 line for line
- 2026-12-09T04:06:46Z status=wontfix-accepted owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=cr note=reopen_if=a fourth view copies the block, or one copy's release rule changes without the other two

### DW-502: A press still waiting at the large-amount step may be drawn on the read-only settled view (decision-view.component.html press.asking() block for every origin)
- source: spec-17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 17.4 build-auto blind hunter; unverified; html:24 outside the 17.4 grant (Epic 16 editing decisions/**); settle by opening /log/decisions/<uid> while that uid's Approve waits at the large-amount step
- 2026-12-09T05:56:24Z status=routed owner=burndown by=harvest note=needs_decision-view.component.html_after_Epic_16_merges;verify_first
- 2026-12-09T07:07:25Z occurrence=17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse note=new evidence: the view's DestroyRef runs press.back() when left (L117-119); only the list's view sets asking
- 2026-12-10T08:20:04Z status=routed owner=17-7-epic-17-burn-down by=burndown note=chartered_into_Epic_17_burn-down_story_17.7
- 2026-12-10T10:59:40Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=stepAsking_guard_on_settled-only_view;component_tests_incl_positive_control

### DW-503: A web job that answered a signed-in call before a test stage then answers GET /v1/decisions with 500 internal for good (Story 17.4 Design Note (8)); cause unknown
- source: spec-17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Seen by the 17.4 implement stage on a stack reset, read, then staged (cause unverified; the other reads and the SC session still worked); 17.4's reset test stages before the sign-in to avoid it; DW-10 means the 500 records no cause
- 2026-12-09T07:07:14Z status=escalated owner=burndown by=cr note=unverified; settle: reset, sign in, GET /v1/decisions, Stage(3,1), GET again; real if a non-test path changes plug-ins live
- 2026-12-11T03:09:48Z status=routed owner=burndown by=merge_gate note=decided_by=unattended(category=decide):release-readiness_lane:run_the_settle_probe(reset,sign_in,GET_/v1/decisions,Stage(3,1),GET_again)_on_a_fresh_stack;real->fix_there;not_reproduced->wontfix-theoretical
- 2026-12-11T16:20:38Z occurrence=23-3-print-the-pack-list by=cr note=--log_case_23.3_cr:decision-log.spec.ts:679_reset_test_red;Stage(3,1)_after_reset.sh_answered_coded_error_internal;14_other_tests+pack-list_green
- 2026-12-12T20:27:44Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-13T13:28:10Z status=routed owner=33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=spec_gate note=split_from_33.3_(cause_found_in_33.3's_plan,_spec_Design_Notes)
- 2026-12-13T19:34:10Z status=resolved-by:33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=adjudication note=cause:_a_plant_into_the_instance's_Python_package_left_web_jobs_that_refuse_every_later_Python_call_(Bridge.Invoke's_package_fingerprint),_so_GET_/v1/decisions_answered_500;_fix:_every_test_package_write_and_removal_recycles_the_gateway's_web_jobs_(BridgeTest.RecycleWebJobs);_ci/tier3/web-jobs.test.sh_red_0/27_on_the_baseline,_27/27_after;_DW-10_(logging_the_refusal)_left_to_the_burn-down_gate

### DW-504: The DecisionViewComponent class doc and DecisionOrigin's doc do not say that an origin allowing only a settled answer shows no carried press (Story 17.4)
- source: spec-17-4-fix-the-settled-view-s-carried-press-and-make-the-log-browse.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: decision-view.component.ts class doc: the view shows the press the decision carries, for every origin; decision-origin.ts: settledOnly is only whether a settled answer may be shown; carriedPress gives null under settledOnly since 17.4
- 2026-12-09T07:07:30Z status=escalated owner=burndown by=cr note=doc-only; outside the 17.4 grant (Epic 16 edits decisions/**): fix when decision-view or decision-origin is next edited
- 2026-12-08T18:29:54Z status=routed owner=12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len by=orchestrator note=re-owned_to_12-4;scope_widened_by_Planner:diagnose_ChangesTest;sweep_every_test_timing_a_deadline_with_whole-second_clock_to_Core.Clock.Ticks;humidity-task_own_DW_burndown_if_not_a_cascade
- 2026-12-08T21:57:46Z status=resolved-by:12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len by=adjudication note=ChangesTest_x3+ExecutorTest_at_0.6cpu_pass(not_reproduced;ExecutorTest_red_was_run13,fixed_12.5);sweep_S1-S15_to_Ticks;humidity-task_not_a_cascade_filed_DW-481
- 2026-12-11T03:09:48Z status=wontfix-accepted by=merge_gate note=decided_by=unattended(category=decide):doc-only_LOW(burndown_owns_no_LOW);reopen_if=decision-view.component.ts_or_decision-origin.ts_next_edited(add_the_settledOnly_no-carried-press_sentence_then)

### DW-481: humidity-task flake: the recorded storm warning, listed by feeds.test.sh, is failed about 12 s later in hosted run 48119192669 (cause product: issue spent or not held; inference)
- source: ci-check/epic14-run-2 run 48119192669; spec-12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len.md Design Notes | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Reconcile.FailRecords/IsFailing (Reconcile.cls:409-444) fail a listed humid-period record only when its issue is spent or not held; executor.test.sh:124 restores the stack before humidity-task; run 48101797741 passed the same code
- 2026-12-08T18:41:09Z status=routed owner=burndown by=lead note=not a cascade (Story 12.4 plan 3); follow-up: IssueKpiFixture.NotListed prints the record's cause, issue status and latest analysis; for the orchestrator to route
- 2026-12-09T16:16:22Z owner=12-8-epic-12-burn-down by=burndown note=chartered into the Epic 12 burn-down story
- 2026-12-09T18:29:10Z status=resolved-by:12-8-epic-12-burn-down by=adjudication note=the asked follow-up delivered: NotListed error ends with a diagnosis (record state and cause, issue status or not held, latest analysis), NotListedTest 4/4; a recurrence is an occurrence with that line
- 2026-12-09T20:43:35Z occurrence=12-8-epic-12-burn-down note=local tier 2 on the Epic 16 merge a74aeecd: warning-shape.test.sh found the recorded storm warning failed (cause product; issue closed; latest analysis failed), the 12.8 diagnosis line; settings+warning-shape alone on a fresh stack passed
- 2026-12-12T14:12:15Z occurrence=25-3-epic-25-burn-down note=DW-632 (the product can close an open decision's one open issue) fits this entry's two failures; the link is an inference
- 2026-12-15T23:48:35Z occurrence=epic-21-run-2-local by=lead note=local_tier_2_on_the_Epic_33_integrate-forward_4e663cf1:warning-shape.test.sh_found_the_recorded_storm_warning_failed(cause_product;issue_closed;latest_analysis_2_fail)_after_133_classes;133_classes_1199_methods_pass;the_script_alone_on_a_fresh_stack_passed(32_PASS,0_fails)

### DW-485: The 4-line effect cap counts lines only: an effect of 4 lines with an over-long catalog name, unit key or money can pass detect and be refused by the 1,024-character press record
- source: spec-12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: items.py _Check.effect has no length bound on keys or money digits; PressTest pins the worked maxima (1,005 characters) with a hand-built literal
- 2026-12-08T21:23:34Z status=routed owner=12-2-cancel-or-defer-the-lines-that-can-still-be-stopped by=harvest note=12.2 presses the first real kind with rendered names: press a 4-line effect at the maxima through Decisions.Pressed, or add a text-length rule in items.py (not _Check.rows)
- 2026-12-08T21:47:57Z occurrence=12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len note=cr: PressTest calls its 1,005-character record the largest effect a candidate may state; the cap counts lines only
- 2026-12-09T15:59:49Z status=resolved-by:12-2-cancel-or-defer-the-lines-that-can-still-be-stopped by=adjudication note=items.py EFFECT_VALUE=16 refuses an over-long effect figure value; stop buying catalog test bounds rendered name/text; test_items pins it

### DW-487: A press record whose CompleteCall never made the product call (e.g. a press in the start-up window before the ready marker, refused by the change item) stays pending; a later press then finds two candidates and is refused not-open, and the first press answers no-outcome instead of failed
- source: spec-12-4-epics-10-and-20-deferred-cleanup-part-2-the-press-record-len.md (code review 1) | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Analysis.NamedPress counts every pending record a CompleteCall names; the fix belongs in Flow/Changes.cls or Flow/CompleteCall.cls (outside the grant)
- 2026-12-08T21:57:46Z status=escalated owner=burndown by=cr note=decision sheet: give a refused CompleteCall's press record its outcome (failed) in Changes/CompleteCall, or accept the not-open in the start-up window
- 2026-12-09T23:40:05Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=unattended note=decision sheet Epic 12: holding key for Epic 17 (Flow open to it after Epic 12 merged): give a refused CompleteCall's press record the outcome failed
- 2026-12-10T08:20:04Z status=routed owner=17-7-epic-17-burn-down by=burndown note=chartered_into_Epic_17_burn-down_story_17.7
- 2026-12-10T10:59:40Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=unmade_CompleteCall_ends_press_record_failed_never_overwriting;API_200_failed;ChangesTest(+QA_job-fails_case,CR_not-counted);DecisionsAreaTest_23

### DW-496: CandidateKpiFixture.QuietKinds names one real step 2a kind (stop-buying) in a shared test fixture
- source: spec-12-1-raise-stop-buying-with-its-covered-parts-options-and-notes.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: QuietKinds writes a withdrawn stop-buying__all record; each later real kind that raises under LoadHeads must be added there
- 2026-12-09T03:40:30Z status=wontfix-accepted owner=12-1-raise-stop-buying-with-its-covered-parts-options-and-notes by=cr note=reopen_if=a second real step 2a kind raises a decision under CandidateKpiFixture.LoadHeads (minimum days 14)

### DW-497: contract/decisions.json stop-buying__all examples differ from the served item (notes, second fact, option names)
- source: spec-12-1-raise-stop-buying-with-its-covered-parts-options-and-notes.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: the open and failed examples show empty notes and a fact the kind never serves; AD-28 bars a kind story from contract/
- 2026-12-09T03:40:30Z status=wontfix-accepted owner=12-1-raise-stop-buying-with-its-covered-parts-options-and-notes by=cr note=reopen_if=a test, the web build or the README reads the contract's stop-buying example as the served decision

### DW-498: stop-buying {parts} counts every covered part, also one with no line on order, in the first fact and the reason
- source: spec-12-1-raise-stop-buying-with-its-covered-parts-options-and-notes.md | severity: low | fix-risk: low | footprint: in-story
- evidence: params.parts is len(covered); on the supplied data all 10 covered parts have lines on order on both dates
- 2026-12-09T03:40:30Z status=wontfix-theoretical owner=12-1-raise-stop-buying-with-its-covered-parts-options-and-notes by=cr note=real when a dataset holds a covered part with no purchase order line on order within the horizon
- 2026-12-08T21:15:01Z occurrence=16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm

### DW-484: ci/tier3/minimum-days.test.sh and MinimumDaysFlowTest stage through CandidateKpiFixture.Load, which runs LoadHeads and ListRecorded, so a recorded storm warning that an earlier tier 3 test left failed, withdrawn or settled stops them (the tier 3 part of Story 16.2's Smoke item)
- source: spec-16-2-serve-the-settings-and-change-the-minimum-days-with-one-comm.md | severity: med | fix-risk: med | footprint: in-story
- evidence: Measured on the throwaway stack e16r2 (step 0): with the warning set failed, minimum-days.test.sh fails 'not staged: ... is failed'. Today only listed-install.test.sh's restore, which runs before it in tier 3 order, protects it.
- 2026-12-08T21:15:05Z status=routed owner=burndown by=cr note=fix: start from a restore and MinimumDaysTest.Quiet as settings.test.sh does; re-measure the tier 3 term (ci.yml, pins)
- 2026-12-08T21:16:58Z status=decision-pending owner=burndown by=adjudication note=to_x0:route_with_DW-479(shared_root:a_test_leaves_the_recorded_storm_warning_failed;Epic_12_Story_12.4)_or_an_Epic_16_follow-up;latent_today(listed-install.test.sh_restores_before_it);fix_moves_the_tier3_budget(ci.yml+package-files_pins);recommended:route_to_the_DW-479_owner
- 2026-12-09T19:53:52Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=unattended note=decision_sheet_Epic_16:Epic_12_closes_before_this_reaches_it;Epic_17_burn-down_takes_it(holding_key_17-2)
- 2026-12-10T08:20:04Z status=routed owner=17-7-epic-17-burn-down by=burndown note=chartered_into_Epic_17_burn-down_story_17.7
- 2026-12-10T10:57:49Z occurrence=17-7-epic-17-burn-down
- 2026-12-10T10:59:40Z status=wontfix-accepted by=adjudication note=recorded_fresh_restores_a_dead_warning_before_the_minimum-days_script_and_before_tier_3's_classes;residual:MinimumDaysFlowTest_inside_the_class_loop,approve.test.sh,confirm.test.sh_still_exposed_(latent;tier_3_green);reopen_if=a_tier_3_class_or_script_fails_'not_staged:...is_failed/withdrawn/settled'

### DW-489: flake: the first run of OcuDocket.Test.Flow.ApproveTest after a stack up or reload fails one or two unrelated methods (the recheck test's unlisted case, TestALeaveAsIs...) and a second run is green; also on the unchanged tree
- source: spec-16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: seen by Story 16.3's DW-418 pass on HEAD 1ef75eca and twice in its review (<INVALID OREF> on the next read); cause not found
- 2026-12-08T23:03:18Z status=decision-pending owner=burndown by=harvest note=to_x0:route_with_DW-479(first-run_flakes_on_a_fresh_stack;Epic_12_Story_12.4);recommended:diagnose_a_reconciler/listing_warm-up
- 2026-12-08T23:36:53Z occurrence=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=cr note=unlisted-case_red=failed-path_reconcile_overlapping_next_case;ApproveTest.Clean_now_settles_it;leave-as-is_part_stays
- 2026-12-09T07:13:51Z occurrence=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=cr note=leave-as-is_half=S-1_stale_cube(HoldMinimum_wrote_14,no_build);SetMinimum_now_builds;fits_first-run(inference)
- 2026-12-09T19:53:52Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=unattended note=decision_sheet_Epic_16:Epic_12_closes_before_this_reaches_it;Epic_17_burn-down_takes_it(holding_key_17-2)
- 2026-12-10T08:20:04Z status=routed owner=17-7-epic-17-burn-down by=burndown note=chartered_into_Epic_17_burn-down_story_17.7
- 2026-12-10T10:59:40Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=reproduced(first_run_on_fresh_1_2a_stack);ApproveTest.AwaitWeather_waits_on_feed_header(90s_bound);first_runs_green_fresh_and_reload;QA_ApproveTest_first_on_fresh_stack_green

### DW-505: ShippingRuleCase.ClearDecision returns nothing: when its polls run out (or a read or RecomputeTest.Settle gives up) it deletes the issue under a running analysis silently, and only a later class (AfterInstallTest, WithdrawTest) can notice
- source: spec-16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree.md | severity: med | fix-risk: med | footprint: in-story
- evidence: ShippingRuleCase.cls ClearDecision is void with no assertion; MinimumDaysTest.OnAfterAllTests and MinimumDaysFlowTest.Unstage drop it; S-3 showed such a leftover failing AfterInstallTest
- 2026-12-09T07:13:48Z status=routed owner=burndown by=cr note=re-review:status_from_ClearDecision(issue_left_or_polls_out),ADDSC_in_OnAfterAllTests,assert_in_MinimumDaysFlowTest
- 2026-12-09T07:28:24Z status=routed owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=smoke note=folded_into_rework_iteration_3(test_helper_in_the_rework's_files)
- 2026-12-09T08:42:36Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=8c5b0e86:ClearDecision+Settle_return_%Status;callers_report;pin=ShippingRuleTest.TestClearDecisionAnswersAnError...

### DW-506: MinimumDaysTest.TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows fails 'the state version moved once' on a fresh stack: the reconcile its 21-to-14 recompute queues withdraws Epic 13's real shipping-rule decision (raised at 21 by OnBeforeOneTest's Put(21)) and moves the version again about 1 s later
- source: spec-16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: e16r4 (fresh default stack, no class before it): red 3 of 3 (HEAD once, CR3 tree twice); Ens headers: Reconcile 61 -> Outcome changed=1 at +1.1 s after ZzMinimumDaysCommand 54; green in both full tier 2 runs
- 2026-12-09T07:13:48Z status=routed owner=burndown by=cr note=pre-existing(16.2_method,Epic_13_merge);risk_for_tier2;fix:assert_press.StateVersion_or_settle_reconcile_first
- 2026-12-09T07:28:24Z status=routed owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=smoke note=fresh_check_red_both_orders(f163r);rework_iteration_3_item
- 2026-12-09T08:42:36Z status=resolved-by:16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=adjudication note=8c5b0e86:MinimumDaysTest_settles_reconcile_before_count;fresh_stack_fwd+rev_11/11;cr4_confirmed_real_pin

### DW-508: MinimumDaysTest.TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows asserts ShippingRuleCase.ClearDecision before its press: the class depends on the shipping rule KPI going quiet within 40 polls and clears twice; not yet run in the full tier 2 order
- source: spec-16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree.md | severity: med | fix-risk: med | footprint: in-story
- evidence: MinimumDaysTest.cls:321 AssertStatusOK(ClearDecision(+..Mark)); worst case 40 x (3 s + Settle up to 20 s); measured calls 50-100 s; fresh e16r5 green both orders; tier 2 order not run in rework 3 (barred)
- 2026-12-09T08:38:23Z status=wontfix-theoretical owner=16-3-show-the-settings-and-change-the-minimum-days-on-sam-s-scree by=cr note=unverified med; real_if=integrate-forward tier 2 red at MinimumDaysTest.cls:321 or its OnAfterAllTests, or tier 2 over 30 min
- 2026-12-13T10:52:16Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=owner note=Planner_audit_2026-12-13rigger_met(tier2_over_30_min)
- 2026-12-14T03:19:40Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=adjudication note=ShippingRuleCase.ClearKpi_runs_DecisionPlanCase.CheckStatus_between_polls;TestClearDecisionGoesQuietWithTheMinuteTaskHeld_red_without_it,green_with(stacks_e33-4a,e33-4cr);MinimumDaysTest_passed_in_part_2

### DW-511: The invalid-minimum-days sentence says the lots call takes any whole number of 0 or more, untrue for its own cutoff refusals
- source: spec-16-4-refuse-any-minimum-days-other-than-21-14-7-and-0.md | severity: low | fix-risk: low | footprint: in-story
- evidence: the lots 400 for asOf=9999-12-31&minimumDays=1 (lots.test.sh:342) and for a default 21 past 9999-12-31 (DW-138) now say the call takes any whole number
- 2026-12-09T10:10:25Z status=by-design owner=16-4-refuse-any-minimum-days-other-than-21-14-7-and-0 by=cr note=spec-bound (Decided in-stage 1 word for word, veto U-157); for the veto: drop 'any'

### DW-512: A stored minimum days outside 21, 14, 7 and 0 cannot be changed through the API, because the old value is refused invalid-minimum-days
- source: spec-16-4-refuse-any-minimum-days-other-than-21-14-7-and-0.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Settings.cls:129 checks Valid(old); only a write around AD-11 (the data API, a test probe command) can store such a value, and a reset returns 21 (AD-12)
- 2026-12-09T10:10:29Z status=by-design owner=16-4-refuse-any-minimum-days-other-than-21-14-7-and-0 by=cr note=spec-bound: Decided in-stage 2 and the I/O row; reopen_if a writer other than the executor stores a value

### DW-494: Step 2a recompute stops every kind when one part has two unit prices (or a lot has no price): stock.unit_prices raises and plugins.detect does not isolate it. Owner (U-149): name the part and go on, not stop; pin with a tier 1 test over the supplied tables plus one line at a second price; tell Story 24.2 the one-price rule
- source: epic-13-retro-2026-12-08.md F-3 (action item 3) | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: stock.py:85-90 raises; plugins.py:212-216 no isolation; shipping_rule.py:183 first live caller
- 2026-12-09T02:13:32Z status=routed owner=12-2-cancel-or-defer-the-lines-that-can-still-be-stopped by=orchestrator note=U-149 condition: fixed before the next kind epic merges (Epic 12 merge condition); grant engine/stock.py+plugins.py to Epic 12 (uncontended 2026-12-09)
- 2026-12-09T04:36:38Z owner=12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr by=runner note=split from 12.2 per orchestrator ruling 2026-12-09 (critical path; merge condition)
- 2026-12-09T10:52:40Z status=resolved-by:12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr by=adjudication note=stock.unpriced_parts+plugins set-aside in detect/candidate/plan+recompute.run skipped; tier1 test_unpriced_part (AC1-4), tier2 PASS 91/900; residual DW-514 (12-2)

### DW-495: README docs/readme/55-shipping-rule.md:34 says approving a lower minimum days changes every figure that rests on it, but figures_2a works supply.short/covered and savings at stock.DEFAULT_MINIMUM_DAYS. Owner (U-149): cut the claim back to what the engine does before Epic 30; no README sentence may claim more than a test pins
- source: epic-13-retro-2026-12-08.md F-4 (action item 4) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: figures_2a.py:164-177; spec 13.2 Decided in-stage (5)
- 2026-12-09T02:13:32Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=orchestrator note=U-149 condition: before Epic 30; whole-README sweep for claims beyond a test
- 2026-12-15T15:31:24Z owner=30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic by=split note=split_ruling_2026-12-15(piece_4):moved_from_30-1;file_clear_of_epics_33_and_21
- 2026-12-15T16:38:34Z status=resolved-by:30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic by=adjudication note=55-shipping-rule.md:34_now_'changes_the_minimum_days_setting,_and_the_shippable_stock_follows_it'(the_figure_ci/tier3/shipping-rule.test.sh_pins);pinned_by_test_readme_whole_entry_check_(l)

### DW-507: Production.IsItemRunning counts an uncompleted process instance of a business process item as a job, so restarting OcuDocket Analysis while a decision's analysis waits for its choice fails after 60 s (test classes that orphan analyses turn AfterInstallTest red)
- source: _bmad-output/implementation-artifacts/spec-12-6-fix-forward-the-integrated-tier-2-red-epic-13-s-shippingrule.md | severity: med | fix-risk: med | footprint: src/OcuDocket/Product/Production.cls
- evidence: measured on s126 by 12.6 plan+implement: orphaned stop-buying/shipping-rule analyses keep their instance ids under the host monitor %Job node; StopItem waits 60 s; AfterInstall.StartAnalysis says did not start. 12.6 fixed the test seams (5 causes); the product path (install over a running demo holding a waiting decision) is unverified (inference)
- 2026-12-09T08:20:31Z status=escalated owner=burndown by=harvest note=Product/Production.cls not granted to Epic 12 (orchestrator question pending); for the decision sheet: grant a fix (count only real jobs) or accept
- 2026-12-09T08:43:18Z occurrence=12-6-fix-forward-the-integrated-tier-2-red-epic-13-s-shippingrule
- 2026-12-09T08:43:18Z status=escalated owner=burndown by=cr note=Epic 16 ShippingRuleCase.ClearDecision = 2nd workaround; Raise reconciles before ListNow: orphan race (unverified)
- 2026-12-09T23:40:05Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=unattended note=decision sheet Epic 12: holding key for Epic 17: Production.IsItemRunning counts only real jobs (caused four test fix-forwards in Epic 12); Epic 17 charters it first in its burn-down
- 2026-12-10T08:20:04Z status=routed owner=17-7-epic-17-burn-down by=burndown note=chartered_into_Epic_17_burn-down_story_17.7
- 2026-12-10T10:59:40Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=IsItemRunning_counts_only_rows_with_a_job;AnalysisRestartTest(own_issue_waits;mutation_red_60.29s)
- 2026-12-10T22:25:39Z occurrence=epic28_hosted_tier2(AfterInstallTest:analysis_item_did_not_start) by=lead note=ci-check/epic28-run-1_19d7b315_lacks_the_17.7_fix(1c6ed398_not_an_ancestor);status_stays_resolved-by:17-7;confirm_on_ci-check/epic17-run-1_tier2:green->keep,red->fix_in_Epic_17(own_hosted_red)
- 2026-12-10T22:22:15Z occurrence=28-1-publish-the-back-test-of-the-arrival-estimates by=ci note=hosted run 48648929024 (sha 19d7b315) tier2: AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted: 'the analysis item OcuDocket Analysis did not start'; same tree green locally; Epic 28 changed no Production/AfterInstall code; no rerun (ruling)
- 2026-12-11T01:53:01Z occurrence=ci-check/epic17-run-1 by=lead note=hosted_run_48681773968_tier2_success(46.7_min)_on_a_tree_with_the_17.7_fix:AfterInstallTest_green;stays_resolved-by:17-7;Epic_28's_red_was_on_a_branch_without_1c6ed398
- 2026-12-12T07:27:54Z occurrence=25-2-approve-a-move-change-the-supplier-on-the-moved-lines note=ShortTodayPlanTest_and_ApproveTest_each_left_one_uncompleted_analysis_in_the_25.2_implement_run_(stack_s252;_not_compared_with_a_baseline)

### DW-509: PackFirstListTest.QuietReal copies the withdrawn-record shell of CandidateKpiFixture.QuietKinds for shipping-rule__all (forced: the fixture is also edited on Epic 16's unmerged branch)
- source: spec-12-6-fix-forward-the-integrated-tier-2-red-epic-13-s-shippingrule.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: PackFirstListTest.cls QuietReal (record shell, detail JSON, Delete then Create) repeats CandidateKpiFixture.cls QuietKinds L836-845; Rule 2 copy the situation forces
- 2026-12-09T08:43:18Z status=routed owner=burndown by=cr note=Rule 2 forced copy: one fixture method that quiets a real kind by uid and kind, used by both, once Epic 16 merged
- 2026-12-09T15:58:34Z occurrence=12-2-cancel-or-defer-the-lines-that-can-still-be-stopped
- 2026-12-09T16:16:22Z owner=12-8-epic-12-burn-down by=burndown note=chartered into the Epic 12 burn-down story
- 2026-12-09T18:29:10Z status=resolved-by:12-8-epic-12-burn-down by=adjudication note=QuietFixture.Quiet/Unquiet is the one home; PackFirstListTest and StopBuyingPlanTest call it; residual CandidateKpiFixture copy = DW-522 (Epic 16 file)

### DW-510: No order-independent committed check that a tier 2 class leaves no uncompleted analysis: 12.6's quiet opt-ins and PackFirstListTest.QuietReal are observed only by AfterInstallTest, through DW-507, and a later class's Clean can mask a half regression
- source: spec-12-6-fix-forward-the-integrated-tier-2-red-epic-13-s-shippingrule.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: Removing QuietStopBuying=1 from ShippingRuleTest, or one half of QuietReal, keeps those classes green; only AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted goes red, and only while Production.IsItemRunning (DW-507) stands
- 2026-12-09T08:43:18Z status=routed owner=12-3-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=cr note=a tier 2 check that uncompleted OcuDocket_Product.Analysis rows do not grow across a class (or the tier)
- 2026-12-09T16:15:18Z owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=orchestrator note=moved_with_12.3_to_Epic_17(U-155);Epic_17_re-owns_to_the_new_story_key_at_insert
- 2026-12-09T23:44:35Z status=routed owner=17-5-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=orchestrator note=U-155_story_12.3_moved_into_Epic_17_as_17.5;re-owned_at_insert
- 2026-12-10T06:26:55Z status=resolved-by:17-5-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=adjudication note=ci/tier.sh_per-class_uncompleted-analysis_count_before/after_own_session+tier-wide_check;full_tier2_98_classes_pass_with_it;real-stack_ShippingRulePlanTest_QuietStopBuying=0_named(QA)

### DW-513: An order line the engine cannot read (no quantity or no value) still stops every step 2a plug-in that reads prices: stock.unit_prices raises naming the line, so Story 12.7's set-aside does not cover it
- source: _bmad-output/implementation-artifacts/spec-12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: stock.py unit_prices raises for such a line; remove_expired_stock filters such rows for itself (its doc: other jobs' plans create such rows); outside DW-494's wording; (inference) a job plan writing a line with an empty value would stop the recompute
- 2026-12-09T10:28:36Z status=escalated owner=burndown by=harvest note=needs a further engine grant (stock.py/plugins.py) beyond 12.7; decision sheet: extend the set-aside or accept
- 2026-12-09T10:46:06Z occurrence=12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr
- 2026-12-09T23:40:05Z status=routed owner=22-1-add-the-step-3-engine-functions by=unattended note=decision sheet Epic 12: engine change, with retro item E12 A-4 (an unreadable order line is set aside and named, not a stop)
- 2026-12-10T19:07:22Z status=resolved-by:22-1-add-the-step-3-engine-functions by=adjudication note=stock.unpriced_parts_sets_aside_a_part_with_an_unreadable_order_line_or_negative_price(reason_unreadable-line/negative-price);unit_prices_refuses_negative;tests:test_unreadable_order_line.py(both_dates,steps_0/1/2a)+remove-expired-stock_still_refuses;E12_A-4_covered

### DW-514: The step 2a set-aside clears a part-shipped order's shipped fact, so stop buying lists another part's line on it as stoppable
- source: spec-12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: stop_buying._worked finds a shipped order only via an order line with a shipment line; measured 2026-12-11: PART005 at a second price makes PART007's line stoppable, PART008 makes PART009's
- 2026-12-09T10:46:06Z status=routed owner=12-2-cancel-or-defer-the-lines-that-can-still-be-stopped by=cr note=lead: supplied orders are not Open exactly when they have a shipped line (1360/1360), so reading status keeps figures
- 2026-12-09T15:59:49Z status=resolved-by:12-2-cancel-or-defer-the-lines-that-can-still-be-stopped by=adjudication note=stop_buying stoppable needs order Open and no shipped line on the order; test_stop_buying second price on PART005/PART008 both dates; supplied figures unchanged

### DW-515: The step 2a set-aside can withdraw a kind's open record for good (AD-27) when its whole condition rests on the named part
- source: spec-12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr.md | severity: low | fix-risk: high | footprint: in-story
- evidence: plugins._set_aside removes the part's rows, so a kind whose only content is that part returns [] and the writer withdraws its open record; not seen on the supplied tables
- 2026-12-09T10:46:06Z status=by-design owner=12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr by=cr note=spec-bound: set-aside is the ruled approach; no priced part triggers it at either date; the demo reset restores

### DW-516: Module docs of jobs/remove_expired_stock.py (L2-5) and jobs/pack_first_list.py (L22-24) still say two prices make plan/detect refuse; plugins now set the part aside
- source: spec-12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: plugins.plan over the two-price tables returns remove-expired-stock's 7 operations; direct job.plan still raises; both files are contended and out of 12.7's grant
- 2026-12-09T10:46:06Z status=wontfix-accepted owner=12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr by=cr note=reopen_if=a story edits jobs/remove_expired_stock.py or jobs/pack_first_list.py: correct their two-price docs then

### DW-517: Story 24.2 one-price rule (from Story 12.7, DW-494): in a dataset every purchase order line of quantity above 0 of one part has the same exact unit price, and every part with a lot of quantity above 0 has such a line; a line 24.2 creates carries its part's unit price
- source: _bmad-output/implementation-artifacts/spec-12-7-keep-the-step-2a-recompute-going-when-a-part-has-two-unit-pr.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Story 12.7 sets a rule-breaking part aside at step 2a and names it in recompute.run skipped; the install figure compare still refuses such a dataset (spec Design Notes: Story 24.2 note)
- 2026-12-09T10:52:40Z status=routed owner=24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=harvest note=AC 6 of 12.7: a note for 24.2's plan; orchestrator writes the DW bullet post-merge
- 2026-12-12T03:38:34Z status=resolved-by:24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=adjudication note=created lines carry the part's one unit price (value=units x price, whole cents refused otherwise); stock.unit_prices unchanged after both plans; tier1 tests with mutation lines (spec Verification)

### DW-518: StopBuyingPlanTest copies ShippingRulePlanTest's Press, Approve and PlanOf verbatim (forced: their one home, ShippingRuleCase, is an Epic 16 file)
- source: spec-12-2-cancel-or-defer-the-lines-that-can-still-be-stopped.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: StopBuyingPlanTest.cls Press (15 lines) and Approve (12) equal ShippingRulePlanTest.cls L295 and L314; PlanOf (8) its L247 with the Kind; reason in the spec (Tasks, residual risks)
- 2026-12-09T15:58:34Z status=routed owner=burndown by=cr note=Rule 2 forced copy: move Press, Approve and PlanOf into ShippingRuleCase once Epic 16 merged
- 2026-12-09T16:16:22Z owner=12-8-epic-12-burn-down by=burndown note=chartered into the Epic 12 burn-down story
- 2026-12-09T18:29:10Z status=resolved-by:12-8-epic-12-burn-down by=adjudication note=DecisionPlanCase holds PlanOf/Press/Approve/Row/Record/Calls; ShippingRulePlanTest and StopBuyingPlanTest extend it; Test bodies byte-identical; residual DW-523

### DW-519: The README part of stop buying states its rule without a line's own requested delivery date or the order's Open status (both added by Story 12.2)
- source: spec-12-2-cancel-or-defer-the-lines-that-can-still-be-stopped.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: docs/readme/37-stop-buying.md 'The rule': true for the supplied dataset (no line records a date; the non-Open orders are the shipped ones), and a change is public text the spec kept unchanged
- 2026-12-09T15:58:34Z status=wontfix-accepted owner=12-2-cancel-or-defer-the-lines-that-can-still-be-stopped by=cr note=reopen_if=a loaded dataset holds a line with its own requested delivery date, or a part-shipped order with no shipment line

### DW-522: CandidateKpiFixture.QuietKinds keeps its own copy of the withdrawn-record shell that Story 12.8 moved to QuietFixture (an Epic 16 file, not editable by Epic 12)
- source: _bmad-output/implementation-artifacts/spec-12-8-epic-12-burn-down.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: 12.8 unified PackFirstListTest and StopBuyingPlanTest on QuietFixture.Quiet; CandidateKpiFixture is edited on OCD-epic16 (unmerged)
- 2026-12-09T17:23:48Z status=wontfix-accepted owner=12-8-epic-12-burn-down by=harvest note=reopen_if=a story edits CandidateKpiFixture.QuietKinds after Epic 16 merges: make it call QuietFixture.Quiet(..#QuietUid, ..#QuietKind)

### DW-523: ShippingRulePlanTest and StopBuyingPlanTest each keep the press-record, decision-log and ^OcuDocket.State clean-up, the state save and restore and the command build (12.2's copy, outside DW-518's three helpers)
- source: spec-12-8-epic-12-burn-down.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Clean in ShippingRulePlanTest.cls (L219) and StopBuyingPlanTest.cls (L111) differs only in the Who prefix; OnBeforeAllTests and Unprepare save and restore ^OcuDocket.State alike; ApproveTest, ConfirmTest, ChangesTest and two tier 3 classes keep their own clean-up; the spec keeps everything else in both classes
- 2026-12-09T18:10:04Z status=wontfix-accepted owner=12-8-epic-12-burn-down by=cr note=reopen_if=a story changes what an Approve leaves (a State node or a log table) and must edit Clean in both plan tests

### DW-524: No test asserts the record QuietFixture.Quiet writes: a no-op Quiet leaves StopBuyingPlanTest green and turns only AfterInstallTest red
- source: spec-12-8-epic-12-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: QA's mutation (spec Verification): Quiet returning OK without writing kept StopBuyingPlanTest 5/5; only the snapshot and AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted went red; a new test class would change AC 3's tier 2 counts
- 2026-12-09T18:10:07Z status=wontfix-accepted owner=12-8-epic-12-burn-down by=cr note=reopen_if=AfterInstallTest goes red with an uncompleted analysis of shipping-rule__all, or a story edits QuietFixture.Quiet
### DW-520: ShippingRuleCase.Clean clears the shipping rule's issues after each test with no wait for their analyses (pre-existing; Epic 12 rewrites Clean)
- source: spec-16-5-keep-the-full-tier-2-green-on-the-tree-merged-with-epic-15.md | severity: low | fix-risk: med | footprint: in-story
- evidence: 16.5 review: ListsCase.OnAfterOneTest runs Clean after every ShippingRuleTest/ShippingRulePlanTest test; ClearIssues with no Analyzing wait; class-end ClearRaised now builds the candidate cubes first and waits; probes show 0 open processes
- 2026-12-09T16:06:54Z status=wontfix-accepted owner=16-5-keep-the-full-tier-2-green-on-the-tree-merged-with-epic-15 by=cr note=reopen_if=a probe after ShippingRuleTest or ShippingRulePlanTest shows an open OcuDocket.Product.Analysis process

### DW-521: Tier3 MinimumDaysFlowTest.Unstage and Flow.ConfirmTest clear no candidate kind other than the shipping rule after their step 2a recomputes
- source: spec-16-5-keep-the-full-tier-2-green-on-the-tree-merged-with-epic-15.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: 16.5 review: Unstage calls ShippingRuleCase.ClearDecision only; ConfirmTest reconciles every job and clears none; no tier 2 probe or tier 3 run has shown a leftover from them
- 2026-12-09T16:06:54Z status=wontfix-accepted owner=16-5-keep-the-full-tier-2-green-on-the-tree-merged-with-epic-15 by=cr note=reopen_if=a tier 3 run or a tier 2 probe after ConfirmTest shows a candidate KPI issue still being analyzed

### DW-525: Story 16.5 set the tier2 cap to 60 in the ci.yml tier2 block granted to Epic 12, whose unmerged branch sets 45; both files conflict at merge
- source: spec-16-5-keep-the-full-tier-2-green-on-the-tree-merged-with-epic-15.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: ruling run_13_fix_owner (2026-12-08T05:39) grants ci.yml tier2 to Epic 12; OCD-epic12 45a8c773 sets 45 with its pins and mutant; git merge-tree HEAD OCD-epic12 conflicts in ci.yml and package-files.test.sh
- 2026-12-09T18:44:24Z status=escalated owner=burndown by=cr note=merge: keep 60, Epic 12's shell/tee/upload steps and pins, one 60-anchored mutant; re-measure tier 2 after
- 2026-12-09T19:53:52Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=unattended note=decision_sheet_Epic_16:keep_60(ruling);Epic_12_applies_the_spec_16.5_recipe_at_its_integrate-forward;Epic_17_closes_it_resolved-by_once_feature_ci.yml_shows_60_with_Epic_12_steps
- 2026-12-13T10:52:16Z status=resolved-by:25-3-epic-25-burn-down by=owner ature_ci.yml_tier2_is_109_min_with_Epic_12's_steps

### DW-527: Re-run Story 18.9's route and race specs on the demo with OCD_DEMO_GUIDE=named once the guide marker and its next-item naming exist (AC 1, AC 3 of Story 18.9)
- source: spec-18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: the guide's Next step marker and its naming of the next item ship with Story 19.1; 18.9's checks are skipped with their reason until then
- 2026-12-10T00:14:03Z status=routed owner=19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=spec_gate note=veto U-167; cross-epic bullet planned by the orchestrator post-merge
- 2026-12-13T12:32:10Z status=routed owner=30-4-time-newcomers-on-the-demo-script-and-the-whole-guide by=orchestrator note=stranded_on_done_19-1(flagged_by_runner_21);demo_work:re-run_18.9_route+race_specs_on_the_demo_with_OCD_DEMO_GUIDE=named_now_that_19.1_shipped
- 2026-12-17T02:43:05Z status=resolved-by:30-4-time-newcomers-on-the-demo-script-and-the-whole-guide by=adjudication note=route.spec.mjs_and_race.spec.mjs_guide_tests_run_unskipped_on_every_route_run(no_OCD_DEMO_GUIDE);route_20_PASS,presses_23_PASS(lead_smoke_after_review);the_race_test_checks_the_marker_on_the_item_the_guide's_order_names;skip_forms_pinned_in_demo-route-files.test.sh

### DW-539: The outside check's reading age takes the latest of dataTime, restoredAt and capturedAt, so on a demo restored at least hourly a stale weather reading never alerts
- source: spec-18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures.md | severity: med | fix-risk: low | footprint: in-story
- evidence: demo/outside-check.py check_reading: age = serverTime - max(dataTime, restoredAt, capturedAt); each counted press brings a restore 5 to 30 min later, which resets the reference; the weather check reads only the gateway's calls
- 2026-12-10T06:02:25Z status=decision-pending owner=burndown by=cr note=residual of DW-125, spec-bound; recommend dataTime as the reference plus a ~600 s grace after a restore or capture
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=reopen_if=the_outside_check_alerts_reading-age_on_a_demo_restored_within_the_hour

### DW-540: race.spec.mjs's guide test reads the page the race test left (serial mode): run alone it fails, so it is not self-contained (Rule 19)
- source: spec-18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures.md | severity: med | fix-risk: med | footprint: in-story
- evidence: demo/tests/browser/race.spec.mjs: the second test uses held.loser and held.text that the first test sets; run alone (--grep) it fails at held.loser
- 2026-12-10T06:02:25Z status=by-design owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=cr note=spec-bound: the guide part is its own skipped test of the race's losing tab; serial mode orders it; it fails red, never green

### DW-541: presses.py fails outcomes on a second 200 for one decision, though a press queued behind a failed (put-back) apply may then apply (AD-10, AD-11)
- source: spec-18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures.md | severity: low | fix-risk: low | footprint: in-story
- evidence: demo/presses.py run(): doubles = decisions with more than one 200; after a 200 failed the decision stays open, so a later queued press on it can apply
- 2026-12-10T06:02:25Z status=by-design owner=18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures by=cr note=spec-bound: the intent contract says at most one 200 per decision; a failed apply on the demo is rare and is itself reported

### DW-542: Epic 12's executor misses its 5 s bound on the demo's server: 172 sets applied in 8.1-8.7 s and 172 put back in 12.4-13.0 s (4 vCPU), against 1.5 and 2.3 s on an Apple silicon Mac
- source: spec-18-9-check-the-demo-route-from-outside-and-alert-on-wrong-figures.md | severity: med | fix-risk: high | footprint: out-of-footprint
- evidence: demo/executor-timing.sh on the demo 2026-12-10: TIMING applied=8.693 putback=12.999, then applied=8.130 putback=12.447 after ./reset.sh; addendum E-257; hosted run 13 failed the same bound on a 2 vCPU runner
- 2026-12-10T06:46:35Z status=escalated owner=burndown by=lead note=for the decision sheet: the fix is in Epic 12's executor (shared Flow code), or the bound is restated for the demo's server; Story 18.9 measured and recorded as U-137 ordered
- 2026-12-13T08:10:06Z status=decision-pending owner=burndown by=unattended note=inbox=U-234
- 2026-12-13T08:15:08Z status=wontfix-accepted by=owner note=U-234(b)_delegated:a_limit_of_the_demo's_server(s-4vcpu-8gb,4_shared_vCPU;not_2)_for_this_release;no_seconds_figure_in_public_text;demo/executor-timing.sh_keeps_5s_as_a_hand-run_measurement;(a)_executor_fix_after_the_release;reopen_if=an_Approve_on_the_demo_takes_over_30s_press-to-answer_or_the_172-row_apply_measures_over_15s

### DW-554: The release procedure does not name bash demo/tests/all.sh yet, which DW-82's closing (a recorded local run that the release procedure names) needs
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: demo/tests/all.sh's header and addendum E-262 say the release procedure names it; no story block of epics.md names all.sh; Story 30.5 writes the release procedure
- 2026-12-10T17:12:01Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=name bash demo/tests/all.sh, part by part against demo/tests/expected-totals.txt, as a release step (Story 18.11 review)
- 2026-12-18T01:35:52Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=Part_A:docs/release/procedure.md_step_names_bash_demo/tests/all.sh_against_expected-totals.txt

### DW-555: Superset report interactions outside the recorded browser route (Refresh dashboard, the dashboard's menus) may send chart-data requests or ask for static files that the proxy does not pass
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: med | footprint: in-story
- evidence: the chart-data rule and the static list pass only what superset.spec.mjs recorded, and that run never clicks Refresh or opens the menus (unverified)
- 2026-12-10T17:12:01Z status=open owner=18-11-epic-18-burn-down by=cr note=unverified; settle by clicking Refresh and opening the menus in superset.spec.mjs through the proxy
- 2026-12-10T20:20:57Z status=escalated owner=burndown by=harvest note=measured_by_18.11_rework_1:Refresh_dashboard_sends_9_requests(5_chart_data,3_chart_reads_by_number,1_event_log),proxy_refuses_all_9,charts_show_data_error_until_reload;0_new_files;menus_0_requests;passing_them_changes_proxy_exposure(security_posture)->decision_sheet;recommended:pass_only_the_measured_refresh_bodies_as_recorded_requests_or_accept_with_reload
- 2026-12-10T21:17:21Z status=escalated owner=burndown by=cr note=code_review_2:menus_were_opened_only,their_items(Force_refresh_among_them)_never_clicked;the_9_requests_breakdown_and_the_charts_data_error_were_observed_by_hand,not_asserted_by_superset.spec.mjs
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=veto_U-235;reopen_if=a_visitor_reports_the_Refresh_error_or_Superset_work_resumes

### DW-556: Viewer broker bodies of shapes the dashboard run did not show (a widget's query as the last element of a value, the same query twice, a click on a chart) would be refused by the broker rule's removal of the six texts
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: med | footprint: in-story
- evidence: each removal takes a query only between two %01 separators, one pass per text; dashboard.spec.mjs opens and reads only (unverified)
- 2026-12-10T17:12:01Z status=open owner=18-11-epic-18-burn-down by=cr note=unverified; settle in the DW-74 rework: click each chart in dashboard.spec.mjs and read where the six texts sit
- 2026-12-12T21:01:09Z occurrence=18-11-epic-18-burn-down note=re-review2: settled for the dashboards (dashboard.spec.mjs clicks every widget, capacity.test.sh render asserts no refused post, 58 POSTs, mutation line); NOT settled for pivot sort/page/cancel states and for the portal clicks (no committed browser test; only the uncommitted recording). lead adjudicates
- 2026-12-12T21:05:29Z status=escalated owner=burndown by=adjudication note=settled_for_the_dashboards'_clicks(dashboard.spec.mjs,capacity_render);residual:pivot_sort/page/cancel_states_and_portal_clicks_not_recorded_would_answer_404_refused;decision_sheet:record_them_in_another_pass_or_accept_them_refused(same_kind_as_DW-595)
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=veto_U-235;reopen_if=a_tour_step_or_the_outside_check_uses_an_unrecorded_pivot_state

### DW-557: update-close checks only the runner's own process: a step process (or the hold's process in begin) that outlives a runner killed alone acts after the close, and the close's own label or end failure is not reported
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: med | footprint: in-story
- evidence: run_alive tests the runner's PID only; the tier-1 died_case kills every descendant of the runner
- 2026-12-10T17:12:09Z status=wontfix-theoretical owner=18-11-epic-18-burn-down by=cr note=real if the runner dies while its step's process lives (a kill of the runner alone); nohup covers a drop, a reboot ends both

### DW-558: update-end removes demo/dataset/<id>/ and only the current id's other copies: a later deploy of a package from before Story 18.11 finds no folder its daily install checks, and a changed id leaves the earlier id's copies
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: med | footprint: in-story
- evidence: dataset_cleanup takes demo/dataset/<id>.* and demo/dataset/<id> of the current id only, as the spec's DW-332 task says
- 2026-12-10T17:12:09Z status=by-design owner=18-11-epic-18-burn-down by=cr note=spec Tasks DW-332: update-end removes <id>.* other than the current copy, and the legacy directory

### DW-559: The staging folder <dir>.update/<sha12>/ keeps a release tree after every update and is shared by packages whose deploy-host.sh is the same
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: rstage names the folder by the sha256 of deploy-host.sh, and nothing removes its tree/
- 2026-12-10T17:12:09Z status=wontfix-accepted owner=18-11-epic-18-burn-down by=cr note=reopen_if=the host's free-space alert fires while <dir>.update holds more than one tree

### DW-560: The host check's sign-out over nc is not checked against the instance (its answer is discarded)
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: host-check.test.sh running checks only the status read over nc; the tier-1 fake nc answers 200 to any request
- 2026-12-10T17:12:09Z status=wontfix-accepted owner=18-11-epic-18-burn-down by=cr note=reopen_if=the shared account's tokens or sessions grow across host-check runs

### DW-561: The order of the liveness check before the state read in update-follow, update-status and update-close is pinned by a source pattern only
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: demo-deploy-detached.test.sh section 5 reads the three function bodies with a pattern over run_field
- 2026-12-10T17:12:09Z status=wontfix-accepted owner=18-11-epic-18-burn-down by=cr note=reopen_if=a follow, status or close reports a dead runner as running while update.run holds a final result

### DW-574: The viewer broker rule refuses a request whose content type carries a charset parameter, and only Chromium and WebKit were measured (each sends the form type exactly)
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: low | footprint: in-story
- evidence: XHR string body with an author-set form type: Chromium and WebKit 27.2 sent application/x-www-form-urlencoded exactly (local run); no Firefox run; the instance decodes a charset=UTF-8 body the same way
- 2026-12-10T21:17:17Z status=escalated owner=burndown by=cr note=unverified;medium_if_real(dashboards_refused_for_that_browser);settle:one_dashboard.spec.mjs_run_in_Firefox,or_pass_exactly_;charset=UTF-8_too
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=reopen_if=Firefox_measured_and_refused_by_the_broker
- 2026-12-13T10:52:16Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=owner note=Planner_audit_2026-12-13:bullet_in_30.3
- 2026-12-17T00:44:46Z status=wontfix-accepted by=adjudication note=known_limit:not_checked_by_hand(owner_2026-12-16:'Skip_the_browser_checklist.',epic-30-hand-checks-waived);only_Chromium_and_WebKit_measured;reopen_if=a_visitor_or_the_Planner's_check_reports_a_broker_POST_refused_in_Firefox

### DW-575: Committed text and branch history outside code review 2's edits still describe the DW-74 measurement's technique (U-58)
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: low | footprint: in-story
- evidence: the spec's DW-74 task wording and Review Triage Log lines, the code of demo/tests/browser/broker-query.spec.mjs, addendum E-230, Story 18.7's spec, commits 94ef5e5e and 750fe530
- 2026-12-10T21:17:17Z status=escalated owner=burndown by=cr note=public_text_before_the_repo_goes_public:lead_rewords_the_spec_lines;owner_decides_the_measurement_code_and_a_squash_merge_for_history
- 2026-12-13T08:10:06Z status=dropped by=merge_gate note=action_item:epic-18-retro-item-147-a-5-before-the-repository-goes-public-ch(human:owner_review_before_public)
- 2026-12-18T01:36:30Z by=owner note=decided_2026-12-17T18:22Z_via_Contest_Planner:orphan_release(step_7_--orphan)_and_branch_deletion_before_the_flip_settle_the_history_part;the_action_item_stays_the_owner's_release-day_check

### DW-592: The viewer broker allow-list matches the session's event token by its shape (128 characters for the dashboards, 107 for the portal), not by value; every other part of the state must equal a recorded state
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: med | footprint: in-story
- evidence: rework 2: token differs per session; 497 dashboard and 1,330 portal bodies pass; narrowing the shape not probed
- 2026-12-11T01:35:59Z status=open owner=18-11-epic-18-burn-down by=harvest note=re-review 2 and adjudication judge it
- 2026-12-12T21:01:02Z status=wontfix-theoretical owner=18-11-epic-18-burn-down by=cr note=re-review2 source analysis(irislib): WEVENT per-session-encrypted, encodes only page.dispatcher; real target pinned in WARG_1/WARG_2; the 3 query-text slots are ZENENCRYPT under the session key and DrawHTML overwrites mdx from pinned userMDX; no slot changes the query. reopen_if=a viewer-reachable page mints a same-length token for a method running a free query

### DW-593: The committed broker states file, its generated Caddy snippet and the broker tests hold the dashboards' own request shapes (platform call and class names as the browser sends them)
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: rework 2: an allow-list must contain the allowed shapes; the same shapes are visible in any browser's network tab; no probe body or free query committed
- 2026-12-11T01:35:59Z status=open owner=18-11-epic-18-burn-down by=harvest note=U-58 check at re-review 2
- 2026-12-12T21:01:02Z status=wontfix-accepted owner=18-11-epic-18-burn-down by=cr note=the committed states hold the dashboards own call/class names (visible in any browser network tab), not the probe's; an allow-list must hold the allowed shapes. reopen_if=a committed file/comment/test/addendum carries a probe body, free-query text, bypass variant or technique (repo-public sweep is DW-575)

### DW-594: capacity-test.py busy and release-test.py post bodies that are not a recorded state to the viewer broker; the proxy now refuses them before the instance does, so the busy recording's broker answer changed and the release checks no longer reach the instance layer for those posts
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: rework 2 review: measure_busy posts an empty body; release-test has a broker form check and a loop of changed requests; no row pins the busy answer
- 2026-12-11T01:35:59Z status=open owner=18-11-epic-18-burn-down by=harvest note=re-review 2 / Fix Pack
- 2026-12-12T21:01:02Z status=wontfix-accepted owner=18-11-epic-18-burn-down by=cr note=changing capacity/release posts needs Docker verification, not a tier-1 two-way door; lead smoke E-263 re-runs those parts. reopen_if=capacity.test.sh busy or release.test.sh demo/shipped disagrees with expected-totals, or the busy RESULT is relied on to exercise the instance broker layer

### DW-595: The IRIS BI user portal's search-box text is part of the page state its later requests carry; the broker allow-list pins it to empty, so after a visitor searches, the portal's category and refresh controls answer 404 refused until the box is empty
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: high | footprint: in-epic
- evidence: rework 2, throwaway stack: 254 of 979 recorded portal bodies carry typed text; the next category request answered 404 refused and the portal showed an alert; passing visitor text widens the allow-list (security posture)
- 2026-12-11T01:35:59Z status=escalated owner=burndown by=harvest note=decision sheet: accept the lost search or allow a bounded free text value
- 2026-12-12T21:01:09Z occurrence=18-11-epic-18-burn-down note=re-review2 confirmed the measured facts: 254/979 recorded portal bodies carry search text; after a search the portal category/refresh answer 404 until the box is empty; tier-1 pins the search box (element 188) empty. stays escalated for the decision sheet
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=veto_U-235;reopen_if=a_tour_step_uses_the_portal_search

### DW-640: The viewer broker allow-list is pinned to the English page-state literals; a browser that asks for another language sends localized text the proxy refuses, breaking every dashboard and portal broker POST
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: med | footprint: in-story
- evidence: refresh states hold English literals (Dashboard Viewer, the permission message, the progress-message list) and %04en cube keys; the proxy passes Accept-Language unchanged and the install pins no language; recordings used Playwright's default (English) only
- 2026-12-12T21:01:41Z status=escalated owner=burndown by=cr note=decision sheet: pin Accept-Language to en on /csp/sc viewer paths (needs a proxy.test.sh row and Docker) or record and allow other languages; same class as DW-574/DW-595
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=reopen_if=the_demo_serves_a_non-English_page_state
- 2026-12-13T10:52:16Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=owner note=Planner_audit_2026-12-13:bullet_in_30.3
- 2026-12-17T00:44:46Z status=wontfix-accepted by=adjudication note=known_limit:not_checked_by_hand(owner_2026-12-16:'Skip_the_browser_checklist.',epic-30-hand-checks-waived);allow-list_pinned_to_English_page-state_literals;reopen_if=a_dashboard_or_portal_broker_POST_refused_with_a_non-English_browser_language

### DW-641: The viewer broker allow-list passes AddFavorite/RemoveFavorite of %DeepSee.UserPortal.Home, so any gated visitor on the shared account can toggle a favorite on one of 8 pinned items: the proxy now passes a persistent write, not only reads
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: low | footprint: in-story
- evidence: kinds portal-call-add/remove pass AddFavorite/RemoveFavorite (standardPage writes the shared account's DeepSee favorites); bounded to 8 pinned items, shared account, reset every 5-30 min and daily; not noted in E-261 or residual risks
- 2026-12-12T21:01:41Z status=escalated owner=burndown by=cr note=decision sheet (exposure posture, owner's call per common.md): accept the bounded favorites write through the proxy, or drop portal-call-add/remove from broker-states.json
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=veto_U-235;reopen_if=a_favorite_survives_a_reset

### DW-642: The 15-minute outside check has no door for the broker allow-list, so a deploy that served a wider or older broker rule would still print all PASS (DW-393 added chart-other for Superset; DW-74's broker rule has no counterpart)
- source: spec-18-11-epic-18-burn-down.md | severity: med | fix-risk: low | footprint: in-story
- evidence: outside-check.py never posts to the broker; a looser or stale broker rule is caught only by the deploy-time exposure check and release test, not by the ongoing outside check
- 2026-12-12T21:01:41Z status=escalated owner=burndown by=cr note=decision sheet: add a broker door that posts a non-state form body and requires 404 refused, or accept (exposure check + release test run at each deploy)
- 2026-12-13T08:10:06Z status=wontfix-accepted by=unattended note=veto_U-235;reopen_if=an_allow-list_change_ships_without_the_deploy_exposure_check

### DW-643: superset.spec.mjs Refresh wait counts a request that both responds and fails twice (response and requestfailed both increment answered), and a Refresh request arriving over 1s after the last can spill into the menus' counters
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: the DW-555 Fix Pack wait polls answered==asked; a request firing both events makes answered>asked so the poll times out; the 1s quiet window is below Superset's log-POST debounce; both give a false red only, never a false green
- 2026-12-12T21:01:50Z status=wontfix-accepted owner=18-11-epic-18-burn-down by=cr note=false red only; the Fix Pack assertion still falsifies (mutation Refresh click->hover). reopen_if=superset.test.sh report flakes on the refresh or menu counters

### DW-644: demo/broker-states.py has an unused SNIPPET constant and unused import re, no command to regenerate broker-states.json, and the JSON records no provenance (image tag, browsers, language, viewport, date)
- source: spec-18-11-epic-18-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: broker-states.py only renders; the recorder lives in the scratchpad per U-58/DW-593; a future image or dashboard change needs an undocumented re-record
- 2026-12-12T21:01:50Z status=wontfix-accepted owner=18-11-epic-18-burn-down by=cr note=recorder intentionally out of the tree per U-58/DW-593. reopen_if=the states must be re-recorded (image or dashboard change) and no committed procedure or provenance exists

### DW-645: The live outside check alerts saved-copy once the demo's last install is 36 h old: the daily install is off until DEMO_INSTALL_HOUR is named in the release procedure
- source: spec-18-11-epic-18-burn-down.md (lead smoke, E-263) | severity: low | fix-risk: low | footprint: in-epic
- evidence: 2026-12-12 outside-check on the demo: 12 PASS, ALERT saved-copy 226687 s > 129600 s; last install 2026-12-10 (18.9 update); deploy.conf DEMO_INSTALL_HOUR empty
- 2026-12-12T21:23:36Z status=decision-pending owner=burndown by=smoke note=human=name DEMO_INSTALL_HOUR in the release procedure (runbook: at the repo-public switch) or run an install before launch; until then the scheduled outside check would alert
- 2026-12-10T08:20:05Z status=resolved-by:16-5-keep-the-full-tier-2-green-on-the-tree-merged-with-epic-15 by=burndown note=ci.yml_tier2_timeout-minutes_60_with_Epic_12's_tee+upload_steps_on_feature_05478d25_and_OCD-epic17(ci.yml:59,96,99);decision_sheet_Epic_16_keep_60_applied
- 2026-12-13T08:10:06Z status=dropped by=merge_gate note=action_item:epic-18-retro-item-144-a-2-before-launch-name-demo_install_hour(human:host_setting)

### DW-533: Reconcile.Records' four conditions (open, unlisted, listed, closing) on both head tables have no tier 2 test of the rows they select; only the source pin (count 4) and the tier 3 reconcile classes pin them
- source: spec-17-3-constant-sql-text-for-the-seven-allow-listed-reads.md | severity: low | fix-risk: low | footprint: in-story
- evidence: verification-gap layer: a swap of two statements inside Records keeps ReconcileRulesTest's count; tier 3 ReconcileTest, CandidateReconcileTest, FailTest, WithdrawTest read each condition end to end and passed
- 2026-12-10T01:57:30Z status=open owner=17-3-constant-sql-text-for-the-seven-allow-listed-reads by=harvest note=LOW: fix-pack candidate at code review (tier 2 test per condition) or wontfix-accepted with a probe
- 2026-12-10T03:01:51Z status=resolved-by:17-3-constant-sql-text-for-the-seven-allow-listed-reads by=adjudication note=QA_ReconcileRecordsTest(+CR_rows_j,k,l):each_condition's_rows_on_both_head_tables;swap_unlisted/listed_red;closing_cause_filter_drop_red

### DW-536: Reconcile.Records holds copies of text owned elsewhere: WaitingCondition()'s text in 4 statements and the issue table SC_Data.Issue in 2, so the class doc's 'one definition' no longer holds literally and only a source count pins the copies
- source: spec-17-3-constant-sql-text-for-the-seven-allow-listed-reads.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 17.3 Decided in-stage (1): one Parameter needed edits outside the grant. ReconcileRulesTest counts the copies (4), which misses a clause added outside a copy (ReconcileRecordsTest catches it at runtime). Records' closing statements write SC_Data.Issue beside Issues.#IssueTable.
- 2026-12-10T02:59:53Z status=routed owner=burndown by=cr note=Rule 2 copy the grant forced: fold WaitingCondition and Records into one Parameter of Reconcile (needs a Flow grant)
- 2026-12-10T08:20:04Z status=routed owner=17-7-epic-17-burn-down by=burndown note=chartered_into_Epic_17_burn-down_story_17.7
- 2026-12-10T10:59:40Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=one_waiting_rule_and_one_issue_table_Parameter_in_Reconcile;test_lots_source_15/15;ReconcileRulesTest

### DW-537: The settle loop of ci/tier.sh's DW-510 uncompleted-analysis count (re-read each second up to 90 s) is run by no committed test; the fake stack in tier.test.sh answers the counts directly
- source: spec-17-5-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split.md | severity: med | fix-risk: low | footprint: in-story
- evidence: a single read in place of the loop leaves tier.test.sh green; a class whose transient analysis the product's minute task completes would then fail falsely
- 2026-12-10T05:11:27Z status=open owner=17-5-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=harvest note=in-story MED: QA pins the loop in tier.test.sh (fake count that drops after N reads)
- 2026-12-10T06:26:55Z status=resolved-by:17-5-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split by=adjudication note=QA_moved_settle_loop_into_bash(open_settle,OCD_TIER_SETTLE_SECONDS);tier.test.sh_drop/never-drop/tier-end_cases;loop-to-one-read_mutation_red;CR_pinned_90s_default

### DW-547: The todo strip's orphan Confirm notice (ocu-confirm-notice class=alone) is created together with its own live region, so a Confirm result for a job that left the strip lands in a region that was not in the page before (DW-476's 16-3 occurrence, left after Story 17.6)
- source: spec-17-6-split-the-two-largest-web-specs-and-keep-the-status-region-f.md | severity: med | fix-risk: high | footprint: in-story
- evidence: todo-strip.component.html L16/L29 render ocu-confirm-notice.alone, whose template opens its own live ocu-status; it appears with its applied or failed notice when the job leaves the strip after a press; 17.6 hoisted only the container's region
- 2026-12-10T08:07:21Z status=escalated owner=burndown by=cr note=fix_risk_high:where_a_left_job's_notice_is_announced_is_a_UX_call;DW-476's_in-place/container_part_is_17.6's
- 2026-12-11T03:09:48Z status=routed owner=burndown by=merge_gate note=decided_by=unattended(category=veto,inbox=U-192):announce_the_orphan_Confirm_result_through_the_strip's_existing_container_live_region(no_new_region);release-readiness_lane_before_30.5
- 2026-12-12T20:27:44Z status=routed owner=32-6-announce-a-confirm-result-through-the-strip-s-existing-live by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md;U-192
- 2026-12-13T01:09:19Z status=resolved-by:32-6-announce-a-confirm-result-through-the-strip-s-existing-live by=adjudication note=confirm-notice spoken mode inside the strip's container ocu-status (present before the press); alone notice in a quiet region with no role; strip-announce.spec.ts + browser decision-list.spec.ts (same container node, one live region holds the result)

### DW-548: The web gates (lint-screen, shell-gates 'gallery separation', status-hosts) recognize test code only by the .spec.ts suffix, so the *.spec-setup.ts helpers get the app-source rules
- source: spec-17-6-split-the-two-largest-web-specs-and-keep-the-status-region-f.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: web/tools/lint-screen.mjs L156/L248, shell-gates.test.mjs L187 and status-hosts.test.mjs L114 test endsWith('.spec.ts'); Story 17.6 had to reword a moved comment in strip.spec-setup.ts to pass the gallery-separation gate
- 2026-12-10T08:07:25Z status=wontfix-accepted owner=17-6-split-the-two-largest-web-specs-and-keep-the-status-region-f by=cr note=reopen_if=a *.spec-setup.ts helper fails lint-screen, shell-gates or status-hosts for test-only content

### DW-549: No test drives a CompleteCall whose job does not start (outcome failed) or a Pressed re-open that holds an applied record; only the not-ready refusal is pinned for EndUnmadeCall and the Pressed failed reply
- source: spec-17-7-epic-17-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 17.7 implement review: verification-gap layer
- 2026-12-10T10:09:56Z status=open owner=17-7-epic-17-burn-down by=harvest note=LOW two-way door: QA adds the two cases or closes with a probe
- 2026-12-10T10:59:41Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=(a)_QA_TestACallCommandThatFailsWhenRunEndsItsPressRecordFailedWithNoCode(mutation_red);(b)_CR_folded_Pressed's_applied-or-failed_rule_into_one_path(no_untested_copy)

### DW-550: Rule 19 mutation lines owed for ChangesTest never-overwrite guard (TestACallCommandTheChangeItemRefusesLeavesAPressRecordThatHasAnOutcomeAsItIs) and the toHaveCount(1) change in humidity-task.spec.ts
- source: spec-17-7-epic-17-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 17.7 implement: not run for time
- 2026-12-10T10:09:56Z status=open owner=17-7-epic-17-burn-down by=harvest note=QA demonstrates both mutations and writes the lines
- 2026-12-10T10:59:41Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=never-overwrite_test_fixed_by_QA(stale_object)+mutation_red;humidity-task_toHaveCount(1)_argued(warehouse_red_observed)

### DW-551: ChangesTest.SendCallNotReady repeats the hold-the-ready-marker-away block that the Refusal not-ready test, ConfirmTest and DecisionsAreaTest hold inline (Rule 2)
- source: spec-17-7-epic-17-burn-down.md | severity: low | fix-risk: med | footprint: in-story
- evidence: SendCallNotReady (ChangesTest) and the inline Rename(ready, held) blocks of ChangesTest's Refusal not-ready test, ConfirmTest:448 and DecisionsAreaTest:531 differ only in the command sent; unifying them rewrites four existing tests
- 2026-12-10T10:57:49Z status=wontfix-accepted owner=17-7-epic-17-burn-down by=cr note=reopen_if=a test leaves the stack's ready marker held away (ready-held-by-test present after a run) or a fifth copy of the block is added

### DW-552: ApproveTest.AwaitWeather's guard and wait have no behavioral pin: tier 2 stacks run step 0 (no weather item), so inverting the guard or dropping the AwaitFeed line stays green
- source: spec-17-7-epic-17-burn-down.md | severity: low | fix-risk: med | footprint: in-story
- evidence: release/steps is 0 and WeatherItem.Step is 1, so TestTheClassWaitsForTheWeatherItemsFirstFeedBeforeItsFirstTest runs only the 2 s bound and the call-site source check on a tier stack; the fix shows only on a steps '1 2a' first run
- 2026-12-10T10:57:49Z status=wontfix-accepted owner=17-7-epic-17-burn-down by=cr note=reopen_if=a first run of ApproveTest on a steps '1 2a' stack fails a state-version comparison, or a tier stack runs step 1
- 2026-12-13T10:52:17Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=owner ~/git/contests/contest-50/OcuDocket/note=Planner_audit_2026-12-13_real_test_once_step_1_is_on
- 2026-12-17T16:07:08Z status=wontfix-accepted by=owner note=U-284_keep(2026-12-17T15:19:42Z#874):release/steps_stays_0_on_the_build_branch;the_stepped_tree_runs_in_install-readme(x64,arm64) reopen_if=a_tier_or_install_case_runs_a_tree_whose_release/steps_lists_step_1

### DW-553: flake?: ci/tier3/approve.test.sh state-version check red once in a full tier 3 run (reads carry X-129, the Approve's answer X-128): something moved the state after the applied answer
- source: cycle-log-epic-17 smoke 17.7 | severity: med | fix-risk: low | footprint: in-epic
- evidence: full ci/tier.sh 3 on 1c6ed398 (2026-12-10T11:08Z): 12 classes 75 methods pass, approve.test.sh 1 fail; approve.test.sh alone on a fresh stack from the story tree (with review patches) passed (e17ap1); earlier full tier 3 runs on f7a37b9c and 17.3 passed it
- 2026-12-10T11:14:53Z status=open owner=17-7-epic-17-burn-down by=smoke note=classify at the re-run of full tier 3 on the final story tree after hold 3: red again -> story HIGH (rework); green -> flake entry with occurrence
- 2026-12-10T16:07:01Z status=open owner=17-7-epic-17-burn-down by=smoke note=red_again_in_full_tier3_on_story_tree(2026-12-10T16:06Z,reads_X-129_answer_X-128)->story_HIGH_rework_1
- 2026-12-10T21:15:21Z status=resolved-by:17-7-epic-17-burn-down by=adjudication note=cause:PackFirstListFlowTest.Wipe_left_pack-first-list__all_unrecorded;first_Approve's_queued_reconcile_wrote_its_issueUid_after_the_answer;fixed_60a36e7c(ReconcileTest.SettleCandidates_in_ApproveFlowTest/ConfirmFlowTest.Stage)+review_patches;full_tier3_PASS_12/76/8_3742s;check_unchanged

### DW-571: The two tier 3 stage settles (DW-553 fix) add about 1-1.5 min each to tier 3 (3742 s locally); the hosted tier3 timeout-minutes in ci.yml (contended) and its pin in ci/tests/package-files.test.sh were not checked against the added time
- source: spec-17-7-epic-17-burn-down.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: 17.7 rework 1: full tier 3 3742 s locally, 12 classes 76 methods 8 scripts; ci.yml tier3 timeout-minutes 131
- 2026-12-10T20:35:51Z status=routed owner=burndown by=harvest note=verify on the hosted ci-check/epic17-run-1 tier3 job minutes against 131; close with that evidence
- 2026-12-10T21:06:41Z occurrence=17-7-epic-17-burn-down by=cr note=cr-2: 2x3742s=124.7min, x2.1=131.0 vs timeout 131 (spec text 127 is wrong); --log restage 88s with settle vs 104s without
- 2026-12-11T01:53:01Z status=resolved-by:17-7-epic-17-burn-down by=burndown note=hosted_run_48681773968_tier3_job_67.3_min_(00:27:56-01:35:16Z)_with_the_settles_vs_timeout-minutes_131:_49%_margin;A-2_answered

### DW-572: MinimumDaysFlowTest.Stage has the same stage-list-return shape as the two stages 17.7 settled, and ci/tier3/minimum-days.test.sh makes the same state-version check on its reads
- source: spec-17-7-epic-17-burn-down.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: 17.7 rework 1 implement deferral; no red seen in three full tier 3 runs
- 2026-12-10T20:35:51Z status=wontfix-accepted owner=17-7-epic-17-burn-down by=harvest note=reopen_if=minimum-days.test.sh state-version check red in a full tier 3 run

### DW-573: DW-553 fix: the Stage call sites are pinned by a substring of the method body (a commented-out or reordered call stays green), and the scripts' checks run the settle only when an earlier class wiped the pack list's record (confirm.test.sh never, in tier 3 order)
- source: spec-17-7-epic-17-burn-down.md | severity: low | fix-risk: med | footprint: in-story
- evidence: ApproveFlowTest test reads MethodDefinition.Implementation [ SettleCandidates; approve.test.sh stages after PackFirstListFlowTest wiped the record, confirm.test.sh after approve.test.sh wrote it back
- 2026-12-10T21:06:41Z status=wontfix-accepted owner=17-7-epic-17-burn-down by=cr note=reopen_if=approve.test.sh check 4 or confirm.test.sh check 3 red with both reads one version past the answer

### DW-528: The Tableau install-tier case (ci/install-tier.sh --tableau) is not run by hosted CI: .github/workflows/ci.yml needs a --tableau mode (and its package-files pin); the two Tableau tier 2 classes already run with tier 2
- source: spec-31-1-name-the-three-read-only-sql-views-and-the-account-that-read.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: .github/workflows/ci.yml lists install-tier modes up to --bi, --repeat, --decisions and --settings; spec D15
- 2026-12-10T00:48:57Z status=routed owner=burndown by=harvest note=ci.yml is contended (Epic 12 footprint); route to the story that next owns ci.yml
- 2026-12-10T02:09:17Z occurrence=31-2-put-the-tableau-workbook-file-in-the-repository by=harvest note=deferred again by the 31.2 implement review
- 2026-12-10T07:48:42Z owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=burndown note=orchestrator_ruling_2026-12-09:the_release_freeze_story_adds_the_--tableau_install-tier_mode_to_ci.yml(contended_for_Epic_31)
- 2026-12-17T17:41:09Z status=wontfix-accepted by=merge_gate note=DW-851_ruling:the_local_--tableau_run_passed(151s,Docker_Desktop)_but_the_hosted_Linux_branch_is_unproven;kept_off_the_one_release_run reopen_if=a_Tableau_install_defect_is_reported_or_a_later_hosted_run_has_budget

### DW-529: TableauReaderRoleTest repeats eight members of BiReaderRoleTest (hooks, Account, Snapshot, SnapshotOf, RoleResources, RoleResourcesOf, Holds); spec D5 names two of them (Rule 2)
- source: spec-31-1-name-the-three-read-only-sql-views-and-the-account-that-read.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: the sibling helpers are Private and bound to BiReaderRole by literal names, and Story 8.5 files stay unchanged, so only the copy compiles; a fix to one test is not made in the other
- 2026-12-10T01:25:55Z status=wontfix-accepted owner=31-1-name-the-three-read-only-sql-views-and-the-account-that-read by=cr note=reopen_if=a helper fix lands in one of the two role tests and not the other, or Story 8.5 files open for edit

### DW-530: TableauViewsTest and test_tableau_views state 94 late sales orders and six suppliers as literals beside expected/ (AD-21)
- source: spec-31-1-name-the-three-read-only-sql-views-and-the-account-that-read.md | severity: low | fix-risk: low | footprint: in-story
- evidence: TableauViewsTest asserts sales.late-orders = 94 and six suppliers in five places, test_tableau_views asserts 6 and 24; the same methods also compare the views with the files
- 2026-12-10T01:26:06Z status=by-design owner=31-1-name-the-three-read-only-sql-views-and-the-account-that-read by=cr note=the 94 is the owner U-162 check; the six-supplier asserts are Rule 19 size guards against empty loops

### DW-531: LateShipments, OrdersAtStake and the tier 1 oracle restate OnTime.Timeliness and AR-31 (SQL, Python) instead of calling them; AD-4 is held by equivalence tests
- source: spec-31-1-name-the-three-read-only-sql-views-and-the-account-that-read.md | severity: low | fix-risk: med | footprint: in-story
- evidence: LateShipments.cls and OrdersAtStake.cls ViewQuery, test_tableau_views late_shipments; pinned by the row-by-row Timeliness test, the per-supplier KPI counts and the oracle-vs-on_time_share tests
- 2026-12-10T01:26:09Z status=by-design owner=31-1-name-the-three-read-only-sql-views-and-the-account-that-read by=cr note=spec D1, D2, D14 and the lead AD-4 ruling: one rule, restated in SQL and pinned equal row by row

### DW-532: deliveries.on_time_share raises on a delivered supply shipment with no requested date, while OnTime.Timeliness and LateShipments call it Late
- source: spec-31-1-name-the-three-read-only-sql-views-and-the-account-that-read.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: deliveries.py on_time_share raises ValueError for it; OnTime.Timeliness returns Late; spec D14; the supplied data has no such shipment (tier 1 test)
- 2026-12-10T01:26:12Z status=wontfix-theoretical owner=31-1-name-the-three-read-only-sql-views-and-the-account-that-read by=cr note=real only if a loaded dataset has a delivered supply shipment with no requested arrival; deliveries.py is held by Epic 12

### DW-534: Unverified: the workbook's connection-customization names driver 'genericjdbc'; Tableau may not apply it to the IRIS JDBC connection, and then the D3 guard (CAP_QUERY_GROUP_BY_DEGREE=no) is lost
- source: spec-31-2-put-the-tableau-workbook-file-in-the-repository.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: bi/tableau/OcuDocket.twb:13 <driver name='genericjdbc' />; Tableau's help says vendor and driver match the class name (genericjdbc), while the cited 2026.1 reference saved <driver name='sqlite' /> for jdbc:sqlite
- 2026-12-10T02:32:27Z status=routed owner=31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=cr note=maybe-false; settle at the Planner's check: a table shown as one row means it did not apply; then use the driver name Tableau saves
- 2026-12-10T05:51:18Z status=routed owner=31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=adjudication note=part1_addressed_without_Tableau(customization_kept_in_Tableau's_saved_form,tier1_check;stack:named_GROUP_BY_106/87_vs_ordinal_1/1);settled_only_by_the_Planner's_second_check(31.3_part_2):one-row_table=not_applied->name_the_driver_Tableau_saves;full_tables->resolved-by:31-3
- 2026-12-10T07:11:46Z status=resolved-by:31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=owner note=U-171:_Tableau_groups_by_column_name;_106/87_Golden_Oven_Bakery,_17/1_North_Pole_Confections_match_JDBC

### DW-535: The workbook's Data pane names the logical tables by their view names (LateShipments, OrdersAtStake), not plain words
- source: spec-31-2-put-the-tableau-workbook-file-in-the-repository.md | severity: low | fix-risk: low | footprint: in-story
- evidence: bi/tableau/OcuDocket.twb object-graph object captions 'LateShipments' and 'OrdersAtStake'; the dashboard shows only D4's captions; renaming is public text outside U-168
- 2026-12-10T02:32:32Z status=wontfix-accepted owner=31-2-put-the-tableau-workbook-file-in-the-repository by=cr note=reopen_if=the Planner's Tableau check (Story 31.3) reports the Data pane names, or the owner asks for plain table names

### DW-538: The Suppliers view's class doc still says it serves the Tableau workbook's supplier filter; after 31.3 D2 the workbook no longer reads it
- source: spec-31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: src/OcuDocket/BI/Tableau/Suppliers.cls:1-2 'for the supplier filter of the Tableau workbook'; the workbook reads only LateShipments and OrdersAtStake; 31.3 part 1 may not edit the view classes
- 2026-12-10T05:47:19Z status=wontfix-accepted owner=31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=cr note=reopen_if=a README part says the workbook reads the Suppliers view, or a later story edits Suppliers.cls

### DW-543: The workbook's Supplier control is a fixed list of six names, so a supplier added to the data later does not appear in it
- source: spec-31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: bi/tableau/OcuDocket.twb:27-36 parameter Supplier param-domain-type list, six static members (31.3 part 1 D2: no Tableau-written XML for a refreshing list)
- 2026-12-10T07:27:39Z status=wontfix-accepted owner=31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=harvest note=reopen_if=the supplied dataset gains or renames a supplier (tableau-views.json supplier names differ from the parameter members; tier 1 test_tableau_workbook pins them equal)

### DW-544: The README part says to change the port in the connection of each data source; the workbook stores the port in both jdbcurl and a port attribute, and which field Tableau honors was not checked
- source: spec-31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f.md | severity: med | fix-risk: low | footprint: in-story
- evidence: docs/readme/16-tableau.md paragraph 5; U-171: the Planner set port 1973 in both data sources and the workbook connected; which field was edited is not recorded
- 2026-12-10T07:27:39Z status=open owner=31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=harvest note=code review settles the wording against U-171's verified procedure
- 2026-12-10T07:43:42Z status=resolved-by:31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=cr note=patched: the part says change the port in the URL; Tableau JDBC form has URL, no port field (help page); U-171 set both

### DW-545: No screenshot of the Tableau workbook opened and filtered is stored or tracked for the README's BI part
- source: spec-31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f.md | severity: med | fix-risk: low | footprint: in-story
- evidence: epics.md Story 31.3 user statement asks the BI part to show the workbook opened and filtered; U-171: no screenshots (capture failed); AC 2 stores only the Planner's
- 2026-12-10T07:43:46Z status=decision-pending owner=burndown by=cr note=human=Contest Planner: hand over a screenshot of the opened and filtered workbook, or the owner rules none is needed
- 2026-12-10T07:45:53Z status=by-design by=owner note=U-171(relay):_'there_are_no_images_to_store'(window_capture_failed);AC2_stores_only_what_the_Planner_hands_over,and_the_Planner_handed_over_none

### DW-546: The README part does not mention the two Access Denied messages Tableau showed before it asked for the password
- source: spec-31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f.md | severity: low | fix-risk: low | footprint: in-story
- evidence: U-171 (cycle log 2026-12-10T07:11:43Z): connected after the password, two Access Denied before the prompt, expected; the part has only the U-170 line
- 2026-12-10T07:43:49Z status=wontfix-accepted owner=31-3-fix-what-the-tableau-check-finds-and-write-the-bi-evidence-f by=cr note=reopen_if=a reviewer or the Planner reports stopping at the Access Denied messages before the password prompt
### DW-526: README and docs name the one limit of Epic 10's all-or-nothing guarantee: a write that times out and that the product commits late can leave one row changed; no public text claims an unconditional all-or-nothing guarantee
- source: merge_gate Epic 12 (DW-463, U-166) | severity: med | fix-risk: low | footprint: README, docs/ (Story 30.1 known-limits text)
- evidence: owner answer U-166 via the Contest Planner 2026-12-09
- 2026-12-09T23:42:32Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=merge_gate note=condition of keeping DW-463 wontfix-accepted
- 2026-12-12T08:36:27Z occurrence=25-2-approve-a-move-change-the-supplier-on-the-moved-lines note=docs/readme/39-move-suppliers.md claimed an unconditional put-back; it now names the limit, pinned by its test
- 2026-12-13T07:58:34Z occurrence=26-2-confirm-the-chase-mark-every-listed-shipment-as-chased by=cr note=docs/readme/56-chase-overdue-shipments.md says the marks are written all together or not at all (if one fails none stays); text ruled U-232 keep, so not changed here
- 2026-12-14T05:17:48Z status=routed owner=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=orchestrator note=split_to_Story_30.6(Planner_delegation_2026-12-14:Epic_30_early_start,wording_only)
- 2026-12-14T07:09:50Z status=resolved-by:30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=adjudication note=docs/architecture.md_step_5_says_a_failed_change_puts_every_row_back,names_the_one_limit(commits_late),the_stop_when_rows_cannot_be_put_back;step_6_logs_effect_before_and_after,stands_until_a_reset;no_undo;no_docs/readme_part_states_an_unconditional_guarantee(39-move-suppliers_already_names_it);pinned_by_wording-readme
- 2026-12-16T07:17:59Z occurrence=30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc by=cr note=56-chase-overdue-shipments.md:11 still claims Confirm marks 'all together or not at all' with no commits-late limit
- 2026-12-16T07:25:34Z status=routed owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=occurrence_from_30.13_review:56-chase-overdue-shipments.md:11_says_Confirm_writes_all_together_or_not_at_all_and_names_no_late-commit_limit(U-166);fix_in_30.2's_claims_check
- 2026-12-17T00:42:13Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=56-chase-overdue-shipments.md_states_Confirm's_one_limit(late-committed_write_can_leave_one_shipment_marked),pinned

### DW-581: web/src/app/strip/strip.spec.ts restates the soft goods reference sentences (16,823 units, $91,446.00, group line) as its own fixture; nothing checks it against soft-goods.json
- source: spec-27-1-work-the-shippable-stock-of-soft-goods-by-category.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: test_soft_goods_figures.py exempts it in STATES_THEM; the file is Epic 17's held file and predates this story
- 2026-12-10T22:51:15Z status=wontfix-accepted owner=27-1-work-the-shippable-stock-of-soft-goods-by-category by=harvest note=reopen_if=expected/supplied/2026-12-11/soft-goods.json's figures change, or Epic 17 releases strip.spec.ts and a check of README-stated figures is wanted there
- 2026-12-10T23:20:55Z occurrence=27-1-work-the-shippable-stock-of-soft-goods-by-category
- 2026-12-10T23:20:55Z status=wontfix-accepted owner=27-1-work-the-shippable-stock-of-soft-goods-by-category by=cr note=also web/components/strip.spec.ts, web/tools/contract-examples.mjs; reopen_if=the soft-goods.json figures change
- 2026-12-12T21:11:32Z by=integrate_forward note=the_feature_split_web/src/app/strip/strip.spec.ts;the_soft_goods_sentences_fixture_now_lives_in_strip-reading.spec.ts;test_soft_goods_figures.py_STATES_THEM_key_follows_it(merge_resolution_2026-12-12)

### DW-582: The soft goods figure scan matches a unit count only in its comma form and money only with its cents, so a bare count passes
- source: spec-27-1-work-the-shippable-stock-of-soft-goods-by-category.md | severity: low | fix-risk: low | footprint: in-story
- evidence: python/tests/test_soft_goods_figures.py forms(): a count without its comma or a value without cents is not looked for; the spec's task names exactly these forms
- 2026-12-10T23:20:55Z status=by-design owner=27-1-work-the-shippable-stock-of-soft-goods-by-category by=cr note=the spec's task fixes the forms (comma counts, cents); reopens only by a spec amendment

### DW-583: AC 2's clause that soft-goods.json holds the epics' reference figures has no automated check
- source: spec-27-1-work-the-shippable-stock-of-soft-goods-by-category.md | severity: low | fix-risk: low | footprint: in-story
- evidence: the reference test compares the module with files the module wrote; AD-21 forbids stating the figures anywhere else, so the epics' figures were compared once at implementation
- 2026-12-10T23:20:56Z status=by-design owner=27-1-work-the-shippable-stock-of-soft-goods-by-category by=cr note=AD-21: no second statement of the figures may exist to compare with

### DW-584: SoftGoodsCategoriesSetting Shown and Joined render step 1's humidity.task.and, so steps 2a and soft-goods without 1 would fail GET /v1/settings
- source: spec-27-1-work-the-shippable-stock-of-soft-goods-by-category.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Api.Settings lists the row through Shown -> Joined -> Render(humidity.task.and); the key's catalog is step 1's; the spec reuses step 1's words by decision
- 2026-12-10T23:20:56Z status=wontfix-theoretical owner=27-1-work-the-shippable-stock-of-soft-goods-by-category by=cr note=real if release/steps or OCUDOCKET_STEPS turns soft-goods on without step 1

### DW-585: A bad soft-goods-categories or minimum-days setting silently gives no soft goods block, like data the engine refuses
- source: spec-27-1-work-the-shippable-stock-of-soft-goods-by-category.md | severity: low | fix-risk: med | footprint: in-story
- evidence: engine categories() and _minimum() raise ValueError, which ocudocket_io.soft_goods.block answers as None, the same as a part with two prices
- 2026-12-10T23:20:56Z status=by-design owner=27-1-work-the-shippable-stock-of-soft-goods-by-category by=cr note=the spec maps every engine ValueError to no block; no command changes the categories

### DW-588: No CI job runs web/browser/soft-goods.spec.ts: the install tier runs browser specs by name from ci/install-tier/*.sh (Epic 17 held), so the soft goods step-on/off views are checked only by local runs
- source: spec-27-2-show-the-soft-goods-figure-in-the-storm-warning-and-task-che.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: ci/install-tier/{dashboards,decisions,demo,offline,screen,settings}.sh each name their spec; no job runs a bare playwright test; wiring is one install-tier case with steps 1 2a soft-goods
- 2026-12-11T00:32:55Z status=escalated owner=burndown by=harvest note=for the decision sheet: wire it once Epic 17 releases ci/install-tier/*, or accept local-only coverage
- 2026-12-12T20:53:21Z occurrence=27-2-show-the-soft-goods-figure-in-the-storm-warning-and-task-che
- 2026-12-13T00:14:27Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=owner note=U-214
- 2026-12-13T15:36:20Z status=resolved-by:33-3-close-the-install-and-python-unit-flakes by=adjudication note=--settings_runs_web/browser/soft-goods.spec.ts_on_a_second_fresh_install_with_steps_1_2a_soft-goods_(soft_goods_seconds=104);_install-probes_limit_127->132_min_with_its_basis;_package-files_pin

### DW-637: ci/tests/shippable-readme.test.sh states reference figures as mutant text (m-units, m-lots, m-fourteen), against AD-21
- source: spec-27-2-show-the-soft-goods-figure-in-the-storm-warning-and-task-che.md | severity: high | fix-risk: low | footprint: out-of-footprint
- evidence: AD-21: nothing but expected/ states an expected figure; a changed expected file breaks the test a second place; 27.2 derives its mutants from expected/ at run time
- 2026-12-12T20:53:25Z status=routed owner=burndown by=cr note=derive the mutant texts from expected/ at run time, as soft-goods-readme.test.sh now does
- 2026-12-12T21:01:09Z owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=burndown note=overflow(Epic_27_remainder_1<=cap_8,no_repeat_occurrences,no_charter):derive_shippable-readme.test.sh_mutant_texts_(m-units,m-lots,m-fourteen)_from_expected/_at_run_time_as_soft-goods-readme.test.sh_does;30-2_checks_the_assembled_README
- 2026-12-17T00:42:13Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=shippable-readme.test.sh_reads_reference_figures_from_expected/,no_mutant_figure_text

### DW-638: AREAS descriptions name only the Humidity area: the comment above AREAS in ci/readme.py and the python pin's test name and docstring
- source: spec-27-2-show-the-soft-goods-figure-in-the-storm-warning-and-task-che.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci/readme.py L38 says (the API's Humidity area) above a two-owner AREAS; test_readme_humidity.py's pin name says humidity; both lines are outside the 27.2 grant
- 2026-12-12T20:53:31Z status=wontfix-accepted owner=27-2-show-the-soft-goods-figure-in-the-storm-warning-and-task-che by=cr note=reopen_if=AREAS gains a third owner while the L38 comment still names only the Humidity area

### DW-639: soft-goods.spec.ts repeats openHome, expectQuiet and read verbatim from humidity-task.spec.ts and settings.spec.ts (Rule 2, forced copy)
- source: spec-27-2-show-the-soft-goods-figure-in-the-storm-warning-and-task-che.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: the helpers are module-local in held web/browser files; U-185 allows only the new spec under web/ and no existing web/ file may change
- 2026-12-12T20:53:31Z status=wontfix-accepted owner=27-2-show-the-soft-goods-figure-in-the-storm-warning-and-task-che by=cr note=reopen_if=web/browser gets a shared helper module, or a sign-in or quiet-rule change must be repeated in this spec
### DW-564: ci/stack.sh reload over a saved copy taken before Story 22.2: a new process reaching Flow/Lists.cls TableRows between the code load and RunDeclarations reads SC_Data.SupplyShipment.ocuChasedTime before the attribute exists
- source: spec-22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: 22.2 plan ordering trace (TableRows ordering, reload bullet); window closes once the declarations run; no consumer on a fresh stack
- 2026-12-10T19:30:56Z status=routed owner=burndown by=lead note=orchestrator ruling 2026-12-10 (TableRows ordering accepted, decide): file low, owner burndown
- 2026-12-10T21:19:01Z occurrence=22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase
- 2026-12-11T05:37:50Z status=wontfix-accepted by=burndown note=reopen_if=ci/stack.sh reload or restore (or the demo reset) logs a TableRows SQL error on SC_Data.SupplyShipment.ocuChasedTime; window exists only over a saved copy taken before Story 22.2 and closes once the declarations run; LOW not fix-pack sized (Rule 15)

### DW-565: Hardening: Flow/Executor.cls could refuse, before its first write, any field the product object's data model definition does not list (the data API drops unknown fields with a 201, tracker #50)
- source: spec-22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: DW-426 option (a), not taken; 22.2 detects a misspelled ocuChasedTime by test read-back (option b)
- 2026-12-10T19:30:56Z status=routed owner=burndown by=lead note=orchestrator ruling 2026-12-10 (DW-426 (b), decide): file (a) as later hardening, owner burndown
- 2026-12-11T05:37:50Z status=wontfix-accepted by=burndown note=reopen_if=a product write with a misspelled or unknown field is accepted silently (DW-426's read-back test in ChasedTimeAttributeTest fails) or a kind's write is found dropped; measured 22.2: the product refuses an unknown PATCH field; LOW hardening, fix-risk med (Rule 15)

### DW-569: A row cell cannot carry a catalog key, so a kind that lists a shipment on the way (Stories 23.1, 26.1) can fill the fixed overdue text 'longer than any delivery on record' only as free text from the rules core (AD-15)
- source: spec-22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: python/ocudocket/items.py L39-45 (a cell is a figure or {text}); Flow/Shape.cls FigureOf L795-817 (held by Epic 17) shows a text cell as it is; 22.2 lets the contract carry the text as a text cell
- 2026-12-10T20:35:42Z status=routed owner=22-3-build-the-pack-list-display by=harvest note=needs Flow/Shape.cls (held by Epic 17): a key cell rendered by the formatter; with 22.3's other post-Epic-17 server parts
- 2026-12-11T05:26:36Z status=resolved-by:22-3-build-the-pack-list-display by=adjudication note=items.keyed+Shape.RowsOf_key_branch;pinned_by_test_items_and_KeyCellTest(mutations_in_spec_Verification);spine_Items_of_step_2a_amended

### DW-570: No test drives Approve or Confirm with a malformed pack list in the plan's record (failed entry with no record, nothing applied); PackListTest pins EntryOf plus Check only
- source: spec-22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: PackListTest.TestAMalformedPackListMakesTheEntryCheckRefuseTheEntry; ApproveTest.cls is held by Epic 17; the first step 3 producer (23.1) adds the Approve and Confirm cases
- 2026-12-10T20:35:42Z status=routed owner=23-1-raise-short-today-with-its-two-packing-options by=harvest note=first step 3 kind that produces a pack list
- 2026-12-11T10:36:39Z status=routed owner=23-2-approve-short-today-record-the-pack-list-and-mark-the-late-s by=spec_gate note=declined_by_23.1_plan(no_plan_or_record_in_23.1);23.2_adds_plan+record;epics.md_bullet_added
- 2026-12-11T14:20:53Z status=resolved-by:23-2-approve-short-today-record-the-pack-list-and-mark-the-late-s by=adjudication note=Approve_half:ShortTodayPlanTest(c)_malformed_pack_list_in_the_plan's_record->failed_entry,no_record,nothing_applied(mutation_recorded);Confirm_half_unreachable_today(no_job_plan_returns_a_record);reopen_if_a_job's_plan_returns_a_log_record

### DW-576: contract-step-3.test.sh pin (e) allows ocuChasedTime in python/ only in ocudocket_io/tables.py, so the first plan module under python/ocudocket that names it (Story 23.2 short-today, Stories 26.1/26.2 chase) turns the pin red
- source: spec-22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Task 11 fixes the scan to tables.py in python/; Story 23.2's AC sets ocuChasedTime to @now in its plan under python/ocudocket; the pin's FAIL line names the file
- 2026-12-10T21:18:59Z status=by-design owner=22-2-add-the-pack-list-block-to-the-contract-and-declare-ocuchase by=cr note=spec-bound (Task 11); the plan story adds its module to ALLOWED when the pin names it
### DW-562: The tier 3 CI job's time limit has no term for ci/tier3/mcp-reads.test.sh, which installs its own stack
- source: spec-29-1-read-sam-s-decisions-and-the-task-figures-through-mcp-tools.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: mcp-reads.test.sh installs its own stack (steps 1, 2a) and runs npm ci; ci.yml tier3 timeout-minutes 131 sums one term per such script, none for it; measured once 2026-12-10: 126 s (install 118 s)
- 2026-12-10T19:17:50Z status=escalated owner=burndown by=cr note=ci.yml (held): tier3 timeout-minutes 131->136, comment: 126 s local, x2 = 4.2 min, rounded up to 5 (Story 29.1)
- 2026-12-10T20:15:10Z occurrence=29-2-approve-a-decision-through-mcp-naming-the-option-and-its-amo by=harvest note=ci/tier3/mcp-approve.test.sh_also_installs_its_own_stack_and_Chromium:183-238_s_locally;ci.yml_tier3_timeout_needs_a_term_for_it_too
- 2026-12-10T23:16:40Z occurrence=29-4-epic-29-burn-down by=harvest note=mcp-reads.test.sh_now_also_runs_the_README_blocks(npm_ci+canned):125-130_s_locally(was_113-118)
- 2026-12-11T01:49:21Z status=routed owner=burndown by=merge_gate note=decided_by=unattended:add_the_two_MCP_tier3_scripts'_terms_to_ci.yml_tier3_timeout-minutes_in_the_first_ci.yml_edit_after_Epic_17_merges(release-readiness_story)
- 2026-12-12T07:27:54Z occurrence=25-2-approve-a-move-change-the-supplier-on-the-moved-lines note=ci/tier3/move-suppliers.test.sh_(own_stack,_about_155_s_locally)_also_has_no_term_in_the_tier_3_job's_time_limit
- 2026-12-12T20:27:44Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-14T03:19:40Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=adjudication note=ci.yml_limit_re-based_by_Story_3.5_rule_with_every_term_in_the_comment(tier3_157,install-probes_154,static_basis_31.6);package-files.test.sh_pins_and_mutants_red(spec_Verification)
- 2026-12-13T07:58:34Z occurrence=26-2-confirm-the-chase-mark-every-listed-shipment-as-chased by=cr note=ci/tier3/chase-overdue-shipments.test.sh installs its own stack: 134-135 s locally (install 96, reset 12; runs 129-176 s); ci.yml tier3 and package-files.test.sh (held) need a term

### DW-563: The MCP server starts only after npm ci and node tools/generate.mjs, and the generator needs python3 and ci/contract.py
- source: spec-29-1-read-sam-s-decisions-and-the-task-figures-through-mcp-tools.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: mcp/src/session.ts imports ../generated/api.ts (gitignored); tools/generate.mjs runs python3 ci/contract.py via web/tools/common.mjs runCi; without it node src/server.ts dies with ERR_MODULE_NOT_FOUND
- 2026-12-10T19:17:53Z status=routed owner=29-3-run-the-canned-request-with-one-command-and-no-model by=cr note=the one command must generate the client (or check first) and the README part must name python3 beside Node.js
- 2026-12-10T22:03:31Z status=resolved-by:29-3-run-the-canned-request-with-one-command-and-no-model by=adjudication note=mcp/canned-request.mjs_checks_every_package_(line_P)_and_always_runs_generate()_(writes_a_missing_or_changed_client;line_G_on_failure);docs/readme/45-mcp.md_names_Node.js_26_and_Python_3;pinned_by_mcp/test/canned-request.test.mjs_client-missing,no-python3,packages-missing_rows_(50c0284b+review)

### DW-566: The spine's AD-25 does not record the reading Story 29.2 took with the owner (one read before the press, a list after not-open, the tool's guard lines)
- source: spec-29-2-approve-a-decision-through-mcp-naming-the-option-and-its-amount.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: AD-25 says each tool wraps one call and holds no wording of its own; approve_decision calls getDecision, approveDecision and listDecisions and has six guard lines in mcp/src/lines.ts; the reading is only in the spec, so later reviews flag it as an AD-25 violation (this review's acceptance layer did)
- 2026-12-10T20:34:23Z status=escalated owner=burndown by=cr note=lead: write the owner-recorded AD-25 reading into the spine (Rule 20), then close
- 2026-12-11T01:49:21Z status=routed owner=burndown by=merge_gate note=decided_by=unattended(veto_U-190):orchestrator_amends_AD-25_light_path_with_the_AD-17_Tableau_sentence_after_Epics_17,18_merge
- 2026-12-13T08:11:01Z status=resolved-by:29-2-approve-a-decision-through-mcp-naming-the-option-and-its-amount by=orchestrator note=AD-25_reading_written_into_the_spine_2026-12-13(U-190,U-181)

### DW-567: A transport failure on the approve tool's press returns only the no-answer line, with no hint that the press may have applied
- source: spec-29-2-approve-a-decision-through-mcp-naming-the-option-and-its-amount.md | severity: low | fix-risk: med | footprint: in-story
- evidence: tools.ts approve(): an ApiError of status 0 on the press gives 'OcuDocket did not answer at <origin>.' only; the screen shows shell.failure.no-answer there; the API's no-outcome body (deadline 45 s, under the gateway's 60 s and the server's 120 s) carries the log sentence; a repeat press is refused not-open with the list (AD-10)
- 2026-12-10T20:34:23Z status=wontfix-accepted owner=29-2-approve-a-decision-through-mcp-naming-the-option-and-its-amo by=cr note=reopen_if=the contract serves shell.failure.no-answer, or a tool press ends 'did not answer' with its log entry written

### DW-568: ci/tier3/mcp-approve.test.sh repeats the own-stack setup of ci/tier3/mcp-reads.test.sh, a setup that recurs in eight tier 3 scripts
- source: spec-29-2-approve-a-decision-through-mcp-naming-the-option-and-its-amount.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: tree copy, ci/stack.sh up, the attempt=1 check, the account from .env, npm ci and the generator: about 70 of mcp-reads.test.sh's 125 lines recur; the same setup is in listed-install, remove-expired-stock, settled-reset, shipping-rule and stop-buying (held by Epic 17)
- 2026-12-10T20:34:23Z status=wontfix-accepted owner=29-2-approve-a-decision-through-mcp-naming-the-option-and-its-amo by=cr note=reopen_if=a fix to the own-stack setup lands in one tier 3 script and not in another

### DW-577: Owner-recorded text of Story 29.3 (README part 45-mcp.md and line G) says more or less than the product does
- source: spec-29-3-run-the-canned-request-with-one-command-and-no-model.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 45-mcp.md: port may differ with nothing changed (install picks next free); 'exactly as the API serves it' is a re-serialization; the client is written only when it differs; mcp-canned runs only in mcp/ (run_block runs blocks from the repo folder); step 1 omits npm ci after an update; G names Python 3 for every GeneratorError. Replacements: spec Review Findings.
- 2026-12-10T21:56:18Z status=escalated owner=burndown by=cr note=owner text: six proposed replacements (a)-(f) in the 29.3 spec Review Findings; no patch by the reviewer
- 2026-12-10T22:15:53Z occurrence=retro-epic-29 by=retro note=45-mcp.md:3_'Each_tool_calls_OcuDocket's_API_and_returns_the_API's_answer_as_served'_overstates:get_on_time_share_keeps_only_OcuOnTime;approve_decision_makes_up_to_three_calls_and_has_guard_lines_of_its_own
- 2026-12-11T01:49:21Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=merge_gate note=decided_by=unattended(veto_U-191):apply_the_seven_45-mcp.md_wording_corrections
- 2026-12-14T05:17:48Z status=routed owner=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=orchestrator note=split_to_Story_30.6(Planner_delegation_2026-12-14:Epic_30_early_start,wording_only)
- 2026-12-14T07:09:50Z status=resolved-by:30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=adjudication note=45-mcp.md_line_3(retro),(a),(b),(c),(e)_applied;(d)_declined_superseded_by_29.4(blocks_run_as_one_script_from_the_repo_folder);(f)_line_G_reworded_true_for_every_cause(mcp/src/lines.ts);ci/mcp-tests.sh_159_PASS,canned-request.test.mjs_line_G_test

### DW-578: flake: ci/tests/python-unit.test.sh dataset-cache tests (python/tests/dataset_cache.py readers, e.g. test_readers/test_reference_figures) fail while another lane fills the shared host dataset cache (a .part file present); pass on an unchanged rerun
- source: cycle-log-epic-29.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: 2026-12-10: Story 29.2 code review (first python-unit run failed one test, a .part file in the shared cache; rerun 1216 pass) and Story 29.3 implement handoff (two dataset-cache tests failed; later rerun passed); no Python file in Epic 29's diff
- 2026-12-10T22:06:38Z status=escalated owner=burndown by=burndown note=cross-lane race on the shared host cache; fix belongs to whoever owns python/tests/dataset_cache.py (read only after a completed fetch, or per-lane cache); for the decision sheet
- 2026-12-11T01:49:21Z status=routed owner=burndown by=merge_gate note=decided_by=unattended:python-unit_dataset-cache_cross-lane_flake=release-readiness_python-unit_flake_family(Planner:fixed_not_waived_before_30.5);per-lane_cache_or_read_after_fetch
- 2026-12-11T11:49:44Z occurrence=23-1-raise-short-today-with-its-two-packing-options note=lead_tier1_fresh_check:first_forward_and_first_reversed_run_each_errors=1(name_not_captured:output_piped_to_tail,A-4_miss),concurrent_with_a_stack_install;three_later_runs_OK_214/214;inference:cold_dataset_cache
- 2026-12-11T14:21:23Z note=CORRECTION_of_the_2026-12-11T11:49:44Z_occurrence_by_23-1:not_a_flake;the_lead's_zsh_did_not_word-split_the_module_list,so_unittest_got_one_bad_module_name(_FailedTest);the_explicit_runs_passed;that_occurrence_does_not_count
- 2026-12-12T20:27:44Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md;the_python-unit_flake
- 2026-12-13T13:28:10Z status=routed owner=33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=spec_gate note=split_from_33.3_(cause_found_in_33.3's_plan,_spec_Design_Notes)
- 2026-12-13T19:34:10Z status=resolved-by:33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=adjudication note=cause:_every_dataset_cache.load_folder()_rewrote_the_shared_cache's_load/_and_its_cleanup_removed_another_process's_in-flight_.part;_fix:_readers_build_load/_privately_per_process_(hashes_still_checked);_test_dataset_cache_red_on_the_old_helper,_green_after;_python-unit_1748_green_while_a_300-fetch_loop_filled_the_same_cache_copy;_fetch-vs-fetch_race_left_as_DW-722_(ci/dataset.py_held_by_Epic_21)
- 2026-12-13T17:48:19Z occurrence=34-4-handle-a-failed-recompute-after-approve-and-confirm-and-guar note=runner_34_integrate_forward_python-unit:test_agreement.test_a_date_whose_figures_neither_reader_works:host_cache_no_verified_salesShipmentLines.csv;rerun_pending

### DW-579: The README part docs/readme/45-mcp.md tags its two command blocks ci-run: mcp-packages and mcp-canned, but no check ever runs them (run_block is never called for either; static-checks only requires the marker; readme-part.test.mjs compares text), and Story 30.2's ACs check presence only
- source: epic-29-retro-2026-12-10.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: ci/install-tier/lib.sh:45 run_block (held by Epics 17/18) never called with mcp-packages or mcp-canned; ci/static-checks.sh:142 marker-only; tier 3 runs npm ci --ignore-scripts and its own runNode instead
- 2026-12-10T22:15:53Z status=escalated owner=burndown by=burndown note=for the decision sheet: either a held-file edit (an install-tier mode that runs the two blocks with Node on a fresh install) or route to Story 30.3's clean-machine rehearsal
- 2026-12-10T22:34:37Z status=routed owner=29-4-epic-29-burn-down by=burndown note=U-186_owner:_close_before_30.2;chartered_into_burn-down_Story_29.4;no_held_file
- 2026-12-10T23:44:53Z status=resolved-by:29-4-epic-29-burn-down by=adjudication note=U-186:mcp/test/stack/readme-blocks.mjs_extracts_mcp-packages+mcp-canned_from_docs/readme/45-mcp.md_and_reads.mjs_runs_them_in_one_shell_on_ci/tier3/mcp-reads.test.sh's_fresh_install;lead_smoke_2026-12-10_'PASS_README_blocks';stub_pins_in_mcp/test/readme-blocks.test.mjs;no_held_file

### DW-586: The README shell of the mcp-reads tier 3 check has no timeout: a stalled npm ci or canned request holds reads.mjs and the tier 3 script
- source: spec-29-4-epic-29-burn-down.md | severity: low | fix-risk: med | footprint: in-story
- evidence: runReadmeBlocks (mcp/test/stack/readme-blocks.mjs) waits on close with no timer; reads.mjs and ci/tier3/mcp-reads.test.sh have none; bounded by npm's own fetch timeouts and the tier3 job's timeout-minutes; a kill of bash leaves npm and node holding the pipes, so a fix needs a process group
- 2026-12-10T23:32:32Z status=wontfix-accepted owner=29-4-epic-29-burn-down by=cr note=reopen_if=an mcp-reads tier 3 log shows no README blocks PASS/FAIL line 10 min after mcp_reads_install_seconds=

### DW-587: The README check does not assert that OCD_README_ROOT is a fresh folder (no mcp/node_modules, no mcp/generated)
- source: spec-29-4-epic-29-burn-down.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Fresh by construction: sdir is ci/stack.sh's own release-tree copy (ignored files excluded), pinned by text in readme-blocks.test.mjs; npm ci deletes node_modules and the canned request regenerates the client on every run, so a warm folder cannot make a broken block pass
- 2026-12-10T23:32:36Z status=wontfix-theoretical owner=29-4-epic-29-burn-down by=cr note=real_if=the packages block stops being npm ci, or the canned request skips generation when a client already exists
### DW-580: flake: ApproveTest:TestAnApproveWhoseIssueHasLeftTheWorkflowSpendsLessThanOutsideWaitSecondsOutsideItsWait spent 3.831 s outside its wait (OutsideWait 3 s) on a hosted 2 vCPU runner; passed locally on the same tree
- source: ci:48648929024 | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: hosted run 48648929024 job tier2 (sha 19d7b315); local tier2 969/969 on the same source tree (fdd54442); Epic 28 changed no Flow code
- 2026-12-10T22:22:15Z status=routed owner=burndown by=ci note=timing budget on the hosted runner (same family as DW-445); diagnose from the hosted tier 2 log artifact; no rerun (ruling)
- 2026-12-11T03:05:59Z occurrence=ci-check/epic17-run-2 by=lead note=hosted_run_48693836998_job_tier2(a01889c7):ApproveTest:...OutsideItsWait_spent_3.835s_outside_its_wait_vs_OutsideWait_3s;tree_unchanged_from_run-1(e967d116)_whose_tier2_was_green;no_rerun(orchestrator_ruling_2026-12-11)
- 2026-12-12T09:43:07Z occurrence=epic-24 hosted run 48951703566 (d1fff113): 3.833 s outside its wait (OutsideWait 3 s); runner about 1.4x slower than Epic 23's (tier_seconds 3704 vs 2697)
- 2026-12-12T09:45:47Z by=lead note=epic-24 hosted run 48951703566 (3.833 s vs 3 s): a bare raise of the 3 s limit is not a fix
- 2026-12-12T20:27:44Z status=routed owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-13T06:54:27Z status=resolved-by:33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=adjudication note=product_fix:Action.OutsideWait_3->4_(veto_U-227;measured_0.4CPU_after-wait_2.8s_of_3s);ApproveTest_checks_after-wait<OutsideWait-0.2_and_whole-outside<5s_separately_by_Ticks();0.4CPU_5/5_green_(after-wait_<=3.01s,whole<=4.34s);hosted_proof_at_ci-check/epic33-run-1;new_side_effect_tier3_approve_check5_margin_filed_as_DW-676
- 2026-12-13T03:04:17Z occurrence=ci-check/epic18-run-1(run_49051474980,3.832s_outside,integrated_Epic_18_head_78767441)
- 2026-12-14T13:00:38Z occurrence=ci-check/epic26-run-1(run_49276244093,2f926855):4.036s_outside_wait_vs_3s
- 2026-12-14T10:53:45Z occurrence=epic-34(ci-check/epic34-run-1_run_49254690690_tier2:_4.241_s_outside_its_wait,OutsideWait_3_s)
- 2026-12-15T02:10:40Z occurrence=ci-check/epic21-run-1(run_49426811253,tier2,4105bbc3:3.832_s_outside_its_wait,OutsideWait_3_s)
- 2026-12-14T19:18:31Z occurrence=33-11-plan by=lead note=timing_data(Planner:no_work):at_0.3CPU_only_ApproveTest's_2_timing_tests(queued_and_outside-wait)_missed_their_bounds;both_pass_at_0.6CPU(common.md_standard)

### DW-589: web/src/app/log/settled-decision.spec.ts WAY BACK: four tests (lines 305, 325, 341, 355) time out at 5000 ms in the full npm test on a loaded runner: hosted run 48681773968 job static (ci/tests/web.test.sh); reproduced locally in docker node:26.13.1-bookworm-slim --cpus=1 full ng test; green alone and on an unloaded host
- source: ci-check/epic17-run-1 | severity: high | fix-risk: low | footprint: in-epic
- evidence: hosted run 48681773968 static job: Tests 4 failed | 903 passed; local repro: docker --cpus=1 full ng test -> the same 4 time out; the file alone at --cpus=1 passes (2.8 s)
- 2026-12-11T01:06:11Z status=routed owner=17-2-open-a-settled-decision-read-only-from-its-log-entry by=ci note=fix-forward story chartered after 17.7 (U5 fix-forward, veto); re-owned to the new key at insert
- 2026-12-11T01:06:48Z status=routed owner=17-8-keep-the-log-s-way-back-tests-green-on-a-loaded-runner by=lead note=fix-forward_story_inserted
- 2026-12-11T01:53:01Z status=resolved-by:17-8-keep-the-log-s-way-back-tests-green-on-a-loaded-runner by=adjudication note=cause:shared-components.spec.ts:497_fake_setInterval_kills_jsdom's_rAF_interval_in_the_shared_worker(isolate_false);fix:WAY_BACK_beforeEach_answers_rAF_on_a_microtask(no_timeout_raise);docker_--cpus=1_full_ng_test_24/24;M1-M4_red;hosted_proof:ci-check/epic17-run-2

### DW-590: web/src/app/shell/shared-components.spec.ts:497 (takes no focus ... ten minutes, with no timer) fakes setInterval while jsdom creates its animation-frame interval, which then never fires for later spec files in the same vitest worker (isolate false), so a later test that waits on a real jsdom frame can time out on a one-worker runner
- source: spec-17-8-keep-the-log-s-way-back-tests-green-on-a-loaded-runner.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: 17.8 plan measured in docker --cpus=1: that test plus the WAY BACK tests reproduce the four 5000 ms timeouts; 17.8 makes the WAY BACK tests answer the frame themselves
- 2026-12-11T01:17:02Z status=wontfix-accepted owner=17-8-keep-the-log-s-way-back-tests-green-on-a-loaded-runner by=harvest note=reopen_if=a test that waits on a real jsdom animation frame times out in a hosted or one-CPU full ng test

### DW-591: No test asserts that ScrollKeeper.place requests an animation frame before scrollTo; with the 17.8 rAF spy the WAY BACK tests would stay green if place() dropped its frame wait
- source: spec-17-8-keep-the-log-s-way-back-tests-green-on-a-loaded-runner.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: 17.8 implement review layers; gap predates the story (17.2)
- 2026-12-11T01:29:28Z status=wontfix-accepted owner=17-8-keep-the-log-s-way-back-tests-green-on-a-loaded-runner by=harvest note=reopen_if=a scroll position applied before the drawn entries is seen in a browser test or by a reader
- 2026-12-11T01:45:15Z occurrence=17-8-keep-the-log-s-way-back-tests-green-on-a-loaded-runner
### DW-596: flake: ci/tier3/shipping-rule.test.sh's own-stack install passed only on its second attempt on a hosted runner (attempt=2, 336 s), which the script counts as a failure; every check after the install passed; the first attempt's cause is not printed
- source: cycle-log-epic-29.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: hosted run 48681122072 (ci-check/epic29-run-1, 9f466039) job tier3 149631925331: 'FAIL install: the stack's install did not pass on its first attempt (attempt=2)', shipping_rule_fails=1, all other 9 tier 3 scripts and 12 classes passed (tier_seconds=4865); no Epic 29 file in that script's path; no rerun (owner quota cut)
- 2026-12-11T01:47:37Z status=escalated owner=burndown by=burndown note=for the decision sheet: inference, more own-stack installs per tier 3 job (Epic 29 added two, DW-562) may load the runner; the script should print the first attempt's tail so the cause is known; held ci/tier3/* (Epic 17)
- 2026-12-11T01:49:22Z status=routed owner=burndown by=merge_gate note=decided_by=unattended:release-readiness_story_after_Epic_17_merges(ci/tier3_held_by_17);print_first_attempt_tail;fixed_not_waived_before_30.5
- 2026-12-12T20:27:44Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-13T06:58:26Z occurrence=ci-check/epic18-run-2(run_49071062353,tier3_stop-buying.test.sh_install_attempt=2)
- 2026-12-13T15:36:20Z status=routed owner=burndown by=adjudication note=instrumented_by_33.3:_ci/stack.sh_saves_the_first_attempt's_exit_code,seconds,tail,container_state,last_log_lines_(passwords_masked)_before_removal;_ci/tier.sh_and_ci/install-tier.sh_print_it_and_FAIL;_the_cause_itself_is_not_yet_seen_(no_attempt-2_since);_decided_at_the_burn-down_gate_after_the_epic's_runs_(reported_U-241)
- 2026-12-13T20:34:38Z by=lead note=U-241_reproduction:_20_own-stack_installs_(10_shipping-rule-style,10_stop-buying-style:_ci/stack.sh_up_--from_the_release_tree_of_efb050ba)_each_capped_at_0.6_CPU_from_its_container's_start,_one_at_a_time_on_the_lane's_second_stack:_20/20_attempt=1,_105-128_s,_no_first-attempt_block;_not_reproduced;_capture_in_place_(33.3);_per_U-241_Epic_33_may_merge_with_DW-596_open
- 2026-12-14T05:00:28Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=burndown note=overflow:not_reproduced_in_20_local_installs_at_0.6CPU(U-241);the_first-attempt_capture_is_in_place(33.3);on_the_release_run_an_install_that_needs_its_second_attempt_is_reported_with_the_saved_evidence_and_diagnosed,_not_waived_silently(U-241)
- 2026-12-14T08:21:07Z occurrence=epic-34-integrated-local(ci/tier3/short-today.test.sh_own-stack_install_attempt=2_on_merged_tree_1eabbb6a;all_later_checks_passed;rerun_alone_unchanged_green_short_today_fails=0)
- 2026-12-14T11:13:43Z occurrence=epic-34(ci-check/epic34-run-1_run_49254690690_tier3_short-today.test.sh_install_attempt=2,393_s);first-attempt_cause_seen_locally_on_the_same_head_(stack_up.log):'the_package_did_not_load:_SC_Data.Carrier_(carriers.csv)_holds_0_rows_after_the_load,_and_the_dataset's_manifest_says_3';second_attempt_on_a_new_volume_passed;every_later_check_passed
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=flake_watch_closed:release_run_50167149289_green_13/13,first_attempt,no_rerun,no_attempt=2;reopen_if=the_same_test_red_or_attempt=2_on_a_hosted_run

### DW-597: flake: tier 2 per-class unfinished-analysis check (ci/tier.sh), ApproveTest, zz-test-decision__all, 90 s settle; hosted run 48693836998
- source: ci:48693836998 | severity: med | fix-risk: low | footprint: in-epic
- evidence: hosted run 48693836998 job tier2 (sha a01889c7): 'OcuDocket.Test.Flow.ApproveTest left 1 uncompleted analyses (0 before it, 1 after it): IssueUid F83D469A-F507-11F1-97EE-52C4903992DA CandidateUid zz-test-decision__all' after the 90 s OCD_TIER_SETTLE_SECONDS settle; the tier-wide count after the scripts passed (transient); same tier 2 tree green on run-1 48681773968 (e967d116); same job missed DW-445 and DW-580 budgets (loaded runner)
- 2026-12-11T03:07:19Z status=routed owner=burndown by=ci note=release-readiness timing story with DW-445, DW-580, DW-489 (Planner option a, 2026-12-11; owner=burndown as DW-580 carries today; DW-445 sits on 18-9). Conditions: fixed, not waived, before 30.5. The story first confirms the diagnosis from this run's hosted tier 2 log artifact: when the analysis on zz-test-decision__all actually finished, and that nothing was stuck; if it was stuck, it is a product defect and goes to the Planner. Preferred fix: the check waits on the analysis task itself, with a hard cap. Fallback only: a settle budget set from measured loaded-runner data, with the basis written in ci/tier.sh. A bare raise is not a fix.
- 2026-12-11T10:02:04Z occurrence=ci:48747915265 note=hosted tier2 on b152f2d8 (Epic 22 ci-check run 1): OcuDocket.Test.Flow.StopBuyingPlanTest left 1 uncompleted analyses (0 before, 1 after) IssueUid 7A5B8E7F-F543-11F1-BDA2-8607393F0549 CandidateUid stop-buying__all
- 2026-12-12T08:36:27Z occurrence=25-2-approve-a-move-change-the-supplier-on-the-moved-lines note=MoveSuppliersPlanTest, 1 of 5 runs, stuck for good: ListNow before the analysis waits; the product then closes the issue
- 2026-12-12T09:10:05Z status=routed owner=25-3-epic-25-burn-down by=merge_gate note=Planner_grant_2026-12-12:_Press_waits_on_the_condition_the_reconciler_uses,_in_DecisionPlanCase_and,_if_it_has_the_same_fault,_ApproveTest;_close_only_if_every_recorded_occurrence_is_covered
- 2026-12-12T10:13:31Z occurrence=48951703566 note=hosted_tier_2_of_Epic_24_(d1fff113):_OrderShortPartsPlanTest_(order-short-parts__all,_open_16_min_after_the_test:_stuck)_and_StopBuyingPlanTest;_the_ApproveTest_occurrence_has_its_own_entry_DW-631_(a_different_fault);_this_entry_closes_on_the_five-run_proof_at_0.6_CPU_for_every_DecisionPlanCase_class
- 2026-12-12T09:43:07Z occurrence=epic-24 hosted run 48951703566: StopBuyingPlanTest left stop-buying__all (and OrderShortPartsPlanTest left order-short-parts__all, still open 16 min later): the plan test classes clear an issue without awaiting its workflow task (no AwaitTask), so on a slow runner its analysis waits for good
- 2026-12-12T09:45:47Z by=lead note=hosted run 48951703566, answers: (a) the stuck order-short-parts__all analysis failed only its own class (54 of 112 in run order); the 15 classes between it and StopBuyingPlanTest (70) were not reported, StopBuyingPlanTest was reported for the stop-buying__all analysis it left itself (1 before, 2 after), and none of the 42 classes after it was reported or failed (AnalysisRestartTest, 73, passed), so no DW-600 occurrence; ApproveTest and ExecutorTest failed on timing and ran before both; the tier-wide check passed. (b) the log does not time the settles: by ci/tier.sh each of the two reported classes used its whole 90 s limit, so at least 180 s of the 63 min (from the code, not measured); a wait that ended inside the limit prints nothing; no final wait (0.3 s between the last script and the tier total)
- 2026-12-12T09:45:47Z by=lead note=correction to the epic-24 occurrence: its stated cause (no AwaitTask before cleanup) was an inference and does not hold; Epic 25's code review measured that a wait at cleanup does not help because the issue already reads closed; the fix is DecisionPlanCase Press in Story 25.3 (orchestrator, 2026-12-12)
- 2026-12-13T03:04:17Z occurrence=ci-check/epic18-run-1(run_49051474980,OrderShortPartsPlanTest_left_1_uncompleted_analysis)
- 2026-12-12T14:09:52Z occurrence=25-3-epic-25-burn-down note=local_full_tier_2_on_the_merged_tree_(Epic_24+25):_OrderShortPartsPlanTest_left_1_(issue_46268DAC,_order-short-parts__all,_created_13:38:12_UTC,_its_issue_row_already_deleted)._Not_one_of_the_four_pressed_issues:_it_is_the_issue_of_TestTheFullOrderAsksFirst...,_which_calls_Raise_without_Press,_so_EndAnalysis_never_runs;_the_clean-up_(IssueKpiFixture.ClearIssues)_deletes_an_issue_it_cannot_yet_close_and_orphans_the_analysis
- 2026-12-12T16:32:47Z occurrence=25-3-epic-25-burn-down note=third path, cause corrected: the test's failed Approve makes no completeissueworkflow call, so the reconcile's kpiissues closes the issue under the waiting analysis; a real failed press leaves none (measured 3 ways); stays open for the lead's proof
- 2026-12-12T22:33:49Z status=resolved-by:25-3-epic-25-burn-down owner=25-3-epic-25-burn-down by=burndown note=0.6 CPU proof (proof06.sh 5, fresh stack of 9953eaff capped at NanoCpus 600000000, 2026-12-12 21:31-22:33Z, 3724 s): MoveSuppliers, OrderShortParts, ShippingRule, ShortToday, StopBuying PlanTest and ApproveTest, 5 rounds each = 30 runs, 30 passed, 0 failed, uncompleted analyses before=0 after=0 on every run, no DW-632 signature. Covers every recorded occurrence (ApproveTest 48693836998, StopBuyingPlanTest 48747915265 and 48951703566, MoveSuppliersPlanTest 25.2, OrderShortPartsPlanTest 48951703566 and local, the Raise-without-Press and failed-Approve paths). The teardown ended 1 analysis in 4 tests every round (20 ended lines, all logged): OrderShortParts TestAFailedApproveWithoutAPress..., TestAnIssueTheProductClosedUnderAnOpenDecision..., TestTheFullOrderAsksFirst...; StopBuying TestCancelAndDeferEachSet...; none survived its class. Tier 2 local 2807 s and tier 3 4283 s on the merged tree also clean.

### DW-598: GET /v1/kpis answered 500 on a throwaway stack with the step list '0 1 2a 3' (Story 22.3 implement stage); cause not investigated
- source: _bmad-output/implementation-artifacts/spec-22-3-build-the-pack-list-display.md | severity: med | fix-risk: med | footprint: out
- evidence: implement stage report; web/browser/pack-list.spec.ts opens #/log directly to avoid the home view's console error; settle with GET /v1/kpis on a stack with steps 0 1 2a 3
- 2026-12-11T04:49:43Z status=routed owner=burndown by=harvest note=out of 22.3's footprint (Api KPI area); the lead re-checks it at the epic's full tier 2/3 run
- 2026-12-11T05:37:50Z status=wontfix-accepted by=burndown note=measured 2026-12-11 by the Epic 22 lead: GET /v1/kpis answers 500 internal on a bare ci/stack.sh stack with steps '0 1', '0 1 2a' and '0 1 2a 3' alike, and equally on a stack from the feature head 0ca8df9f (pre-existing, not step-3 specific; steps '0' answer 404); the checks that prepare the KPI sources (tier 2 kpis/step-one/stock-kpis, install tier screen/on-time, browser kpi-tiles/dashboards) assert 200; reopen_if=GET /v1/kpis answers 500 on a README install (install tier screen or on-time case) or on the demo host with step 1 on
- 2026-12-13T10:52:16Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=owner note=Planner_audit_2026-12-13:bullet_in_30.3
- 2026-12-15T02:10:40Z occurrence=ci-check/epic21-run-1(run_49426811253,install-probes,--settings,4105bbc3):shippable-stock.spec.ts_light_mode_console_500_on_a_fresh_steps_1_2a_install
- 2026-12-17T00:44:46Z status=resolved-by:30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=adjudication note=rehearsal_49778391326:home_view_and_four_task_checks_matched_on_x64,arm64(Docker)_and_IPM_with_the_release_steps(records_in_docs/rehearsal/49778391326/)

### DW-599: flake: ConfirmTest OnBeforeAllTests (Rest) failed with '3 records of the head objects still wait to be listed after 60 reconciles' in a full local tier 2
- source: cycle-log-epic-22.md | severity: med | fix-risk: low | footprint: out
- evidence: local tier 2 on 4a056964 (python-unit and static ran beside its first minutes): class failed, 24 methods not run; ConfirmTest alone 24/24 and after SettledRecordTest 24/24 on a fresh stack; full tier 2 rerun on the same head PASS 1000/1000
- 2026-12-11T07:03:36Z status=routed owner=burndown by=lead note=release-readiness timing family (Planner ruling 2026-12-11); Epic 17 class; not Epic 22's files
- 2026-12-11T10:04:00Z status=routed owner=burndown by=merge_gate note=not a duplicate of DW-445 DW-580 DW-489 DW-597 DW-170 or DW-578 (checked by summary); release-readiness timing group with DW-597 and DW-600 (Planner option a 2026-12-11, delegation). Conditions: fixed, not waived, before 30.5; diagnosed with DW-597 and DW-600 (a class leaving work unlisted or an analysis unfinished can starve ConfirmTest's Rest); if stuck rather than slow it goes to the Planner; the fix includes isolation with a test that proves it; a longer settle alone is not a fix
- 2026-12-12T20:27:44Z status=routed owner=33-2-close-the-unfinished-analysis-and-reconcile-flakes-in-tier-2 by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-13T12:59:55Z status=resolved-by:33-2-close-the-unfinished-analysis-and-reconcile-flakes-in-tier-2 by=adjudication note=cause:_ConfirmTest.Rest_waited_on_the_product's_minute_task_(SC.Tasks.MasterTask)_to_mark_job_analyses_completed;_reproduced_with_the_task_held_(5_records_unlisted_after_60);_fix:_Rest_runs_ProductTasks.CheckAnalysis_between_reconciles_(cap_60_kept),_give-up_names_each_waiting_row;_forced_test_green_at_0.6CPU_(rest_5.5s,4_reconciles);_five_full_tier2_runs_at_0.6CPU_are_the_epic's_proof
- 2026-12-13T18:42:41Z by=lead note=AC_proof_(U-239):_five_full_tier_2_runs_at_0.6_CPU_(NanoCpus_600000000)_of_6b818e27,_one_at_a_time_on_a_second_lane_stack:_all_PASS_118_classes_1084_methods_19_scripts;_tier_seconds_3406,3325,3246,3296,3355;_uncompleted-analysis_checks_per_class_and_whole_tier_clean_(leftover_fails=0);_no_AnalysisRestartTest_or_ConfirmTest_failure;_no_DW-597_or_DW-632_signature;_ConfirmTest_rest_5.6-6.7s_(4-5_reconciles);_AnalysisRestartTest_wait_3.3-5.7s;_log_scratchpad_e33-proof332.txt
- 2026-12-13T18:34:50Z occurrence=34-4-handle-a-failed-recompute-after-approve-and-confirm-and-guar note=34.4_implement:ConfirmTest_OnBeforeAllTests_Rest_once_after_reload_on_e344;passed_on_next_run_unchanged

### DW-600: flake: AnalysisRestartTest:TestAnAnalysisThatWaitsForItsChoiceDoesNotKeepTheItemFromRestarting assert 'the analysis of the issue waits for its choice' failed in a full local tier 2
- source: cycle-log-epic-22.md | severity: med | fix-risk: low | footprint: out
- evidence: local tier 2 on 4a056964 beside python-unit and static; the class alone 1/1 on a fresh stack; full tier 2 rerun on the same head PASS; same family as DW-507/DW-597 (analysis completion timing)
- 2026-12-11T07:03:36Z status=routed owner=burndown by=lead note=release-readiness timing family (Planner ruling 2026-12-11); Epic 17 class; not Epic 22's files
- 2026-12-11T10:02:04Z occurrence=ci:48747915265 note=hosted tier2 on b152f2d8: same assert red (the analysis of the issue waits for its choice), 9 min after StopBuyingPlanTest left an analysis uncompleted (DW-597 occurrence in the same run); locally red once beside python-unit/static, green alone and on a full rerun on the same head
- 2026-12-11T10:04:00Z status=routed owner=burndown by=merge_gate note=release-readiness timing group with DW-445 DW-580 DW-489 DW-597 (Planner option a 2026-12-11, delegation). Conditions: fixed, not waived, before 30.5; its diagnosis is checked together with DW-597's from hosted log 48747915265, and if either is stuck rather than slow it goes to the Planner; if it is a knock-on of an earlier class's unfinished analysis, one class is leaking state into the next, so the fix includes isolation (an analysis left unfinished by one class cannot fail a later class) with a test that proves it; a longer settle alone is not a fix
- 2026-12-12T10:13:31Z occurrence=25-3-epic-25-burn-down note=record_only,_known_windows_the_25.3_fixes_do_not_cover:_ShippingRuleTest,_StopBuyingListTest,_QuietStopBuyingTest_(tier_2,_list_before_the_analysis_waits,_never_press);_FailTest,_WithdrawTest,_DecisionStopTest,_CandidateReconcileTest_(tier_3,_ApproveTest's_window;_tier_3_does_not_count_analyses)
- 2026-12-12T20:27:44Z status=routed owner=33-2-close-the-unfinished-analysis-and-reconcile-flakes-in-tier-2 by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-13T06:58:26Z occurrence=ci-check/epic18-run-2(run_49071062353,tier2,head_af2eba8f_with_Epic_25)
- 2026-12-15T02:10:40Z occurrence=ci-check/epic21-run-1(run_49426811253,tier2,4105bbc3)
- 2026-12-13T12:59:55Z status=resolved-by:33-2-close-the-unfinished-analysis-and-reconcile-flakes-in-tier-2 by=adjudication note=cause:_AnalysisRestartTest's_wait_depended_on_two_minute-task_runs_(start,mark_workflow),_not_a_knock-on_(green_with_a_leftover;_hosted_49071062353_failed_with_none);_fix:_list_via_DecisionPlanCase.ListNow,_status_check_on_demand,_own_issue_only;_forced_test_(task_held)_red_before/green_after;_windows:_tier2_ShippingRuleTest,StopBuyingListTest,QuietStopBuyingTest_can(measured)->ShippingRuleCase_teardown;_tier3_FailTest,WithdrawTest_cannot(warnings);_DecisionStopTest,CandidateReconcileTest_can(inference),tier3_only,recorded;_five_full_tier2_runs_at_0.6CPU_are_the_epic's_proof
- 2026-12-13T18:42:41Z by=lead note=AC_proof_(U-239):_five_full_tier_2_runs_at_0.6_CPU_(NanoCpus_600000000)_of_6b818e27,_one_at_a_time_on_a_second_lane_stack:_all_PASS_118_classes_1084_methods_19_scripts;_tier_seconds_3406,3325,3246,3296,3355;_uncompleted-analysis_checks_per_class_and_whole_tier_clean_(leftover_fails=0);_no_AnalysisRestartTest_or_ConfirmTest_failure;_no_DW-597_or_DW-632_signature;_ConfirmTest_rest_5.6-6.7s_(4-5_reconciles);_AnalysisRestartTest_wait_3.3-5.7s;_log_scratchpad_e33-proof332.txt

### DW-601: Pack-list layout in the real log (Epic 22 retro A-1, U-193): measure the pack list's slot width in the log at 1280 and 1440 px; if the seven-column table does not show at 1440, reconcile UX-DR104 and Story 22.3 AC 1 to the stacked layout (spec text only) and add a browser smoke check that the stacked layout reads cleanly at 1280; if it fits at 1440, nothing changes
- source: _bmad-output/implementation-artifacts/epic-22-retro-2026-12-11.md | severity: med | fix-risk: low | footprint: out
- evidence: retro F-1: slot about 654 px at 1024 and about 750 px at the 70 rem maximum (inference from tokens), under the component's 52 rem table threshold (spec 22.3 Design Notes, Decided in-stage 4)
- 2026-12-11T10:04:16Z status=routed owner=burndown by=merge_gate note=release-readiness group (owner as DW-597), U-193 answered 2026-12-11T10:03:25Z#595 by the Contest Planner (delegation): no new story; a full-width layout goes back to the Planner only as a one-line style change with its own browser test, anything larger is not done
- 2026-12-12T20:27:44Z status=routed owner=33-5-measure-the-pack-list-in-the-real-log by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-13T23:34:01Z status=resolved-by:33-5-measure-the-pack-list-in-the-real-log by=adjudication note=measured_slot_750px_at_1280_and_1440(spec_Design_Notes);UX-DR104_and_Story_22.3_AC1_amended(ddbd46f2);pack-list.spec.ts_DW-601_test_pins_stacked_layout_at_1280_and_1440_against_served_text(mutations_red,_stack_e33cr_5_passed);DESIGN.md_rows_held_by_epic34_go_to_burndown_33.8

### DW-602: Short today raises a part that plugins set aside for breaking the one-price rule: _set_aside drops its lots but not its due sales lines, so it reads 0 shippable and is short
- source: spec-23-1-raise-short-today-with-its-two-packing-options.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Probe (tier 1): PART016 given a second purchase order price -> plugins.unpriced names it (two-prices) and plugins.detect returns short-today__PART016 beside PART001; the supplied dataset has no unpriced part. Fix-risk med: the cure changes the plug-in contract (plugins.py, Epics 10/12) or adds a kind-side heuristic.
- 2026-12-11T11:45:22Z status=escalated owner=burndown by=cr note=contract call: _set_aside passes set-aside parts to modules, or the kind skips a part with no price and no lot
- 2026-12-11T22:23:46Z status=wontfix-accepted owner=burndown by=merge_gate note=Epic 23 decision sheet, unattended ruling (veto U-198): no supplied-dataset part has two purchase prices; reopen_if a dataset holds a part with two purchase prices that is also short
- 2026-12-12T05:42:32Z occurrence=epic-24-retro F-2: with a second price on PART001 order short parts states 'Short by 433 ... for 8 days' and 0 delivered each week in its facts and week table, and fact.no-price names only the price (order_short_parts.py:318,331,408; plugins.py:171-185); latent: no supplied part has two prices
- 2026-12-11T22:26:52Z status=wontfix-accepted owner=burndown by=owner note=U-198 kept (relay, delegation); reopen_if extended to any dataset shipped or demoed, the second dataset included. Check result 2026-12-11: the second dataset does not exist yet (Epic 21 backlog, held by the quota cut), so it cannot be checked now; the check is a bullet under Story 21.2 (before the generated dataset is committed). The supplied dataset has no part with two purchase prices.
- 2026-12-12T08:36:27Z occurrence=25-2-approve-a-move-change-the-supplier-on-the-moved-lines note=a hidden line of a set-aside part makes its order read whole, so move suppliers changes its supplier; same reopen_if
- 2026-12-13T17:31:13Z occurrence=21-2-commit-one-generated-dataset-with-its-manifest note=checked_on_data/second(seed_1,2026-12-11):every_part_one_purchase_price;part_short_today_PART011;no_part_both;reopen_condition_not_met;pinned_by_python/tests/test_second_dataset.py

### DW-603: FigureGateTest doc still says the gate reads the kinds' files only with step 2a on, though it now names short-today.json (a step 3 kind's); the inserted line breaks the wrap width
- source: spec-23-1-raise-short-today-with-its-two-packing-options.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: src/OcuDocket/Test/Ops/FigureGateTest.cls doc comment, sentence after the file list; the file is held (Epic 27) and the U-177 grant covered only the list and ten to eleven.
- 2026-12-11T11:45:25Z status=wontfix-accepted owner=23-1-raise-short-today-with-its-two-packing-options by=cr note=reopen_if=FigureGateTest.cls is next edited (Epic 27's U-177 union adds soft-goods.json); fix the sentence then

### DW-604: The screen leads the notice of an applied oldest first (short today's leave-as-is) with Recorded. although it now marks a shipment chased and records a pack list; UX lists Recorded. for a leave-as-is that changes nothing
- source: spec-23-2-approve-short-today-record-the-pack-list-and-mark-the-late-s.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: web/src/app/decisions/approve-press.ts L136 picks the lead from the leave-as-is label alone; EXPERIENCE.md 'Done, leave as is' row says nothing changed in the data, while R-1 (U-195) lets short today's oldest first chase and record
- 2026-12-11T14:03:55Z status=decision-pending owner=burndown by=cr note=owner wording call: keep Recorded. and amend the UX row (recommended, no code) or lead with Done. (web change, display story)
- 2026-12-11T22:23:51Z status=by-design owner=burndown by=merge_gate note=Epic 23 decision sheet, unattended ruling (veto U-199): keep Recorded. (the next sentences state the chase and the record); EXPERIENCE.md Done-leave-as-is row amended with marker; no code

### DW-605: ShortTodayPlanTest overrides DecisionPlanCase.PlanOf only to ask for the part's subject in place of all, and repeats StopBuyingPlanTest's JournalRows and Entries instead of extending the shared base
- source: spec-23-2-approve-short-today-record-the-pack-list-and-mark-the-late-s.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: DecisionPlanCase.PlanOf pushes the subject all; ShortTodayPlanTest.PlanOf is the same method with Part(); JournalRows and Entries are word for word StopBuyingPlanTest's; the base exists so that a fix lands once
- 2026-12-11T14:04:00Z status=wontfix-accepted owner=23-2-approve-short-today-record-the-pack-list-and-mark-the-late-s by=cr note=reopen_if=a fix to how a plan test asks for a plan, or counts journal rows or log entries, has to be made in more than one PlanTest class

### DW-606: Printed log: when the open pack list's entry is not the first, the hidden entry before it still matches ocu-log-entry + ocu-log-entry, so the printed entry's top rule doubles the box's top border
- source: spec-23-3-print-the-pack-list.md | severity: low | fix-risk: med | footprint: in-story
- evidence: decision-log.component.css 'ocu-log-entry + ocu-log-entry { border-top }' matches across a display:none sibling; print.css hides that sibling but does not reset the rule
- 2026-12-11T16:00:17Z status=wontfix-accepted owner=23-3-print-the-pack-list by=cr note=reopen_if=a printed pack-list page shows a doubled rule above its entry (owner or print smoke); fix is a :not(... ~ ...) reset

### DW-607: Every kind's leave-as-is option now depends on the plug-in (Flow/Approve.cls Recheck, Story 23.2 R-1): one path for every option; accept Decided 10 for every kind; amend U-195's wording to match; add gone-decision cases to StopBuyingPlanTest and ShippingRulePlanTest; before 30.5
- source: epic-23-retro-2026-12-11.md (F-1, A-1) | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Approve.cls L152-159 no longer returns early for leave-as-is; Decided 10 pinned only by ShortTodayPlanTest (h); owner ruling U-197 at=2026-12-11T20:58:42Z#604
- 2026-12-11T20:59:44Z status=routed owner=burndown by=retro note=release-readiness timing group (as DW-597); owner U-197
- 2026-12-12T20:27:44Z status=routed owner=32-5-give-every-kind-s-leave-as-is-option-one-path by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-13T12:59:51Z status=resolved-by:32-5-give-every-kind-s-leave-as-is-option-one-path by=adjudication note=one path in Approve.cls since 23.2 pinned by ci/tests/leave-as-is-one-path.test.sh; gone-decision test per kind (5) via DecisionPlanCase GoneOf/ApproveGone; Decided 10 for every kind

### DW-608: Short today chases shipments past their requested delivery date while its rows flag the engine-overdue ones (Dec 14: 3 chased vs 4 overdue): chase the shipments the engine's overdue rule marks (AD-4) so rows and chase name the same shipments; reconcile Story 23.2's AC (and FR-15 if its words differ) with an AMENDED marker; add a Dec 14 test where the overdue rows equal the chased shipments; no Dec 11 figure changes; before 30.5
- source: epic-23-retro-2026-12-11.md (F-2, A-2) | severity: med | fix-risk: low | footprint: in-footprint
- evidence: short_today.py L224 (rows: engine overdue) vs L235-238 (chase: requested < as_of); expected/supplied/2026-12-14/short-today.json L19-22; product call ruled under delegation U-197 at=2026-12-11T20:58:42Z#604
- 2026-12-11T20:59:44Z status=routed owner=burndown by=retro note=release-readiness timing group, or the next story that edits short_today.py; owner U-197
- 2026-12-12T20:27:44Z status=routed owner=32-4-chase-the-shipments-the-engine-s-overdue-rule-marks by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-12T23:39:47Z status=resolved-by:32-4-chase-the-shipments-the-engine-s-overdue-rule-marks by=adjudication note=short_today.py _overdue takes the rows' deliveries.is_overdue flag for the chase, chased param and chased.* figures; test_short_today_chase + MondayPlanTest uid compare + ShortTodayChaseTest (Dec 14, 4 shipments); Dec 11 unchanged; Dec 14 chased 3->4 / 1080->1047 (U-217)

### DW-620: move-suppliers: the recommended option's reason always claims the other lines' lateness creates no short part; only the risk note switches when the lateness probe finds one (and the 'fewer late'/'other lines' clauses read oddly when allLate equals late or no other line exists)
- source: spec-25-1-raise-move-suppliers-with-the-unreliable-supplier-setting.md | severity: med | fix-risk: low | footprint: in-story
- evidence: option.move-short.reason fixed text vs note.risk/note.risk-only switch in move_suppliers.py _option; supplied data: lateness.new-short=0, nothing shown wrong today
- 2026-12-12T04:45:55Z status=open owner=25-1-raise-move-suppliers-with-the-unreliable-supplier-setting by=harvest note=lead: code review to patch with a reason variant that drops only the false clause (decide: text claims only what holds; U-204 content kept where it holds)
- 2026-12-12T05:39:27Z occurrence=25-1-raise-move-suppliers-with-the-unreliable-supplier-setting
- 2026-12-12T05:41:02Z status=resolved-by:25-1-raise-move-suppliers-with-the-unreliable-supplier-setting by=adjudication note=reason_and_keep_reason_follow_the_lateness_probe_(M27-M40,_spec_Decided_in_review);_residual_(every_unreliable-supplier_line_for_a_short_part:_move-short_equals_move-all)_is_theoretical:_never_on_the_supplied_data_at_any_setting_(at_least_28_other_lines);_reopen_if=a_dataset_where_otherLines_is_0

### DW-621: move-suppliers: MoveSuppliersListTest copies ShortTodayListTest's Pass, Waits, AwaitTask, Figures, StateOf, IssueOf and Records
- source: spec-25-1-raise-move-suppliers-with-the-unreliable-supplier-setting.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: The shared home (ShortTodayListTest.cls) is held, so the spec forced the copy; Epic 24's order short parts list test would be a third. A fix to the analysis wait must then be made in each.
- 2026-12-12T05:39:27Z status=routed owner=burndown by=cr note=move them to a shared case class once the hold lifts
- 2026-12-12T08:36:27Z occurrence=25-2-approve-a-move-change-the-supplier-on-the-moved-lines note=MoveSuppliersPlanTest repeats ShortTodayPlanTest's state, KPI and QuietUids handling (held; spec-forced)
- 2026-12-12T08:49:50Z status=routed owner=26-3-test-the-full-five-decision-list-and-the-monday-journey by=burndown note=overflow:_the_shared_home_(ShortTodayListTest,_ShortTodayPlanTest)_is_held_by_Epic_24_until_it_merges;_26.3_tests_all_five_step_3_decisions_and_can_move_the_helpers_to_one_shared_case_class
- 2026-12-13T04:15:13Z occurrence=26-1-list-the-overdue-shipments-as-a-job note=ChaseOverdueShipmentsListTest copies ShortTodayPlanTest's chased-mark helpers and MoveSuppliersListTest's setup (held)
- 2026-12-13T12:31:20Z occurrence=32-5-give-every-kind-s-leave-as-is-option-one-path
- 2026-12-13T17:54:20Z status=routed owner=26-4-test-the-step-3-decisions-across-each-other-s-approvals by=spec_gate note=split_of_26.3:moved_with_its_bullet_to_Story_26.4_(unattended_ruling,decide)
- 2026-12-14T04:55:28Z status=resolved-by:26-4-test-the-step-3-decisions-across-each-other-s-approvals by=adjudication note=906edad9+review:StepThreeCase_holds_the_eight_helpers;four_list_tests_extend_it;test_quiet_step_three_pins_single_definition(mutation_red)

### DW-622: move-suppliers: note.move-short's 'About {late} expected late' can read as counting only the moved lines
- source: spec-25-1-raise-move-suppliers-with-the-unreliable-supplier-setting.md | severity: low | fix-risk: low | footprint: in-story
- evidence: On the supplied data it renders 'gets 12 lines (...). About 26 expected late.'; 26 counts every line. The owner kept the text (U-205, Decided 11).
- 2026-12-12T05:39:27Z status=wontfix-accepted owner=25-1-raise-move-suppliers-with-the-unreliable-supplier-setting by=cr note=reopen_if=the veto window or a demo viewer reads the 26 as counting the moved lines
- 2026-12-12T05:41:02Z status=routed owner=25-2-approve-a-move-change-the-supplier-on-the-moved-lines by=adjudication note=lead_ruling_(decide;_U-205_allows_tightening_wording;_U-204_condition:_must_read_as_sound):_the_option_notes_state_the_expected-late_count_out_of_all_lines,_e.g._About_{late}_of_all_{allLines}_lines_expected_late;_25.2_edits_this_catalog
- 2026-12-12T08:38:33Z status=resolved-by:25-2-approve-a-move-change-the-supplier-on-the-moved-lines by=adjudication note=option_notes_read_About_{late}_of_all_{allLines}_expected_late_(catalog,_tier_1_catalog_test,_MoveSuppliersListTest_a)

### DW-623: move-suppliers: the catalog test pins texts that are not Fixed word for word, against the Catalogs convention
- source: spec-25-1-raise-move-suppliers-with-the-unreliable-supplier-setting.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Option names, agree and record texts, column headings, keep's texts and the fallback are pinned in test_move_suppliers_catalog.py, as test_short_today_catalog.py does.
- 2026-12-12T05:39:27Z status=wontfix-accepted owner=25-1-raise-move-suppliers-with-the-unreliable-supplier-setting by=cr note=reopen_if=a non-Fixed text changes and a word-for-word pin there is the only red

### DW-626: A press object read back in the same process after a save may be stale (MoveSuppliersPlanTest test g; a fresh open of OcuDocket.Store.Press after the save would settle it)
- source: spec-25-2-approve-a-move-change-the-supplier-on-the-moved-lines.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Seen once in the implement stage, not reproduced outside the test; Store/Press.cls is not changed by this story
- 2026-12-12T07:27:54Z status=open owner=25-2-approve-a-move-change-the-supplier-on-the-moved-lines by=harvest note=lead: code review verifies (test-side or product-side) and patches the test or files the product question
- 2026-12-12T08:36:27Z status=resolved-by:25-2-approve-a-move-change-the-supplier-on-the-moved-lines owner=25-2-approve-a-move-change-the-supplier-on-the-moved-lines by=cr note=test-side: test (g) held the object, %OpenId returns it; product clears it (Press.Await); red without Kill press

### DW-627: move-suppliers: after the order short parts decision's full order is approved first, the recommended move drops from 12 lines to 4 and leaves with unreliable suppliers the Gingerbread Cookies lines whose worst lateness on record makes that part short (90 units on January 31), because the option moves only parts short now (PRD 4.4's fixed policy)
- source: epic-25-retro-2026-12-12.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Measured with the engine on Epic 24's kind plus Epic 25's, December 11 and 14: full order then move leaves 128509.00 and PART004 short if those suppliers run 6 days late; move then order leaves 122933.50 and no new short part; move_suppliers.py _worked: moved uses short, not the lateness probe's result
- 2026-12-12T09:02:13Z status=decision-pending owner=burndown by=retro note=recommended: the recommended option also moves the lines of any part the lateness check finds newly short (12 lines again in that state; no figure of December 11 or 14 as installed changes); alternative: keep PRD 4.4's policy and add a note naming the part
- 2026-12-12T09:02:14Z status=decision-pending owner=burndown by=unattended note=inbox=U-210
- 2026-12-13T00:13:31Z status=routed owner=26-0-epic-25-deferred-cleanup by=merge_gate note=owner_U-210_option_A(via_Planner,#638):widen_the_recommended_move_to_newly_short_parts;four_conditions_in_Story_26.0
- 2026-12-13T02:07:23Z status=resolved-by:26-0-epic-25-deferred-cleanup by=adjudication note=move_suppliers._worked_widened_to_newly_short_parts(one_pass);ApprovalOrderTest_both_orders_both_dates(same_12_lines,$122933.50_left,no_newly_short_after);expected/_unchanged;reason_newly-short(U-219);PRD_4.4_AMENDED(prd.md:373)

### DW-628: U-209 condition (1): no test pins that a move leaves every supplier's delivered and on-time counts, and every shipment and shipment line, unchanged
- source: cycle-log-epic-25.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Owner answer U-209; the tier 3 script and the move suppliers tests never read on-time
- 2026-12-12T09:09:31Z status=routed owner=burndown by=burndown note=to Story 25.3
- 2026-12-12T09:10:05Z owner=25-3-epic-25-burn-down by=burndown note=chartered
- 2026-12-12T13:12:28Z status=resolved-by:25-3-epic-25-burn-down by=adjudication note=proof_in_spec-25-3_Verification

### DW-629: U-209 condition (2): the README does not say that an order whose supplier changes may hold lines the earlier supplier already delivered, which stay recorded against it
- source: cycle-log-epic-25.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: Owner answer U-209; docs/readme/39-move-suppliers.md
- 2026-12-12T09:09:31Z status=routed owner=burndown by=burndown note=to Story 25.3
- 2026-12-12T09:10:05Z owner=25-3-epic-25-burn-down by=burndown note=chartered
- 2026-12-12T13:12:28Z status=resolved-by:25-3-epic-25-burn-down by=adjudication note=proof_in_spec-25-3_Verification

### DW-631: flake: ApproveTest: the product's minute task can raise its own issue for zz-test-decision__all between the cube build and the issue the test adds by SQL; the Approve then closes that extra issue while its analysis runs, and the analysis stays unfinished
- source: spec-25-3-epic-25-burn-down.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Forced on a stack: 3 of 3 left an analysis without the fix, 0 of 2 with it; the hosted leftover's issue time (02:10:00.35 UTC, run 48693836998) fits, so the link to that occurrence rests on timing
- 2026-12-12T10:13:31Z status=routed owner=25-3-epic-25-burn-down by=burndown note=Planner ruling option A 2026-12-12: closed by the forced test in 25.3; reopen_if=an unfinished analysis reported in ApproveTest on any hosted run
- 2026-12-12T13:12:28Z status=resolved-by:25-3-epic-25-burn-down by=adjudication note=forced_ApproveTest_test_in_the_suite;_the_link_to_the_hosted_occurrence_48693836998_rests_on_timing;_reopen_if=an_unfinished_analysis_reported_in_ApproveTest_on_any_hosted_run

### DW-632: The product can close the one open issue of a decision that is still open, when the reconcile's kpiissues call and the product's minute task work the same KPI at the same moment; the next reconcile then fails the decision with the cause product and it is not raised again before a reset
- source: spec-25-3-epic-25-burn-down.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Measured on throwaway stack cr253: real reconcile beside the product's task within 0.25 s, 1 of 250 new decisions lost (0 of 60 without the task); two processes, 100 open records a round, 1,539 of 6,200 closed as noLongerValid. Fits DW-481's two sightings (inference). Reconcile.cls ReconcileKind and FailRecords, Issues.Raise
- 2026-12-12T13:06:47Z status=escalated owner=burndown by=cr note=for the Planner: product fault that reaches production code; no test fix covers it; options in the spec, Design Notes
- 2026-12-12T14:12:15Z status=routed owner=burndown by=owner note=ruled by the Contest Planner (delegation), 2026-12-12: its own story, first in release readiness, before 30.5; Epic 25 does not wait for it. Conditions: (1) fixed, not accepted. (2) Measure first: when an open decision's issue was closed and nobody pressed, raise it again; never bring back a decision Sam settled or the engine withdrew; a bounded number of tries, then a state that is visible, not silent; each occurrence recorded where an operator can see it; a forced test built on the signature. (3) Second choice, measured only if the first fails: do not raise while the product's task runs. (4) Letting only the product's task raise issues (AD-7) is not on the table; if both fail, the measurements go to the Planner. (5) The story leaves a short reproduction that uses only documented calls and no product source; filing a report is the owner's. Signature in test runs: the record failed with cause product, its issue closed, no press; anything else is a real failure. No two open issues for one decision rests on measurement (0 of 7,440, and 0 of 250 through the real reconcile), because no guard in the product can be cited.
- 2026-12-12T16:32:47Z occurrence=25-3-epic-25-burn-down note=measured on cr2s: this close also leaves the decision's analysis, task and process waiting (1 uncompleted, unchanged 148 s after the record failed, cause product); closeissue does not end them once the issue is closed, so the fix must end them too
- 2026-12-12T16:33:29Z by=cr note=the 25.3 measurement forced the close (the record hidden from the KPI for one kpiissues call, then open again); it did not reproduce the race itself
- 2026-12-13T00:13:31Z status=routed owner=32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=orchestrator note=Planner_resume_plan_2026-12-12:Epic_32_first_story;conditions_in_cycle_log_14:12:05Z+15:48:50Z
- 2026-12-13T09:07:48Z status=resolved-by:32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=adjudication note=first fix (re-raise) holds: forced ReraiseTest 13/13 x3 + 0.6 CPU; race 300 decisions: 9 closes met, all re-raised, 0 failed, 0 two-issue, 0 uncompleted; bound 3 via the event-log try count; reproduction KpiIssuesCloseRepro (documented calls; DW-481 link an inference); AD-7 amended per U-221

### DW-633: StopBuyingPlanTest: the test of the failed settle write reads the record's state (open) before the Approve's queued reconcile fails it, because Press has closed the issue; the order rests on time
- source: spec-25-3-epic-25-burn-down.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: StopBuyingPlanTest.TestAnApproveOfKeepWhoseSettleWriteFailsIsAppliedAndTheErrorIsInTheEventLog: two SQL reads against a reconcile of about 0.2 s; green in every run; spec 25.3 forbids editing the class
- 2026-12-12T13:06:47Z status=wontfix-accepted owner=25-3-epic-25-burn-down by=cr note=reopen_if=that test reports the record failed where it expects open

### DW-634: The CommandSource comments of StopBuyingPlanTest and ShortTodayPlanTest still say a test record has no product issue; DecisionPlanCase.Press now needs one and closes it
- source: spec-25-3-epic-25-burn-down.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: StopBuyingPlanTest.cls:45 and ShortTodayPlanTest.cls:59 (held by Epic 24); spec 25.3 forbids both edits; comments only
- 2026-12-12T13:06:47Z status=wontfix-accepted owner=25-3-epic-25-burn-down by=cr note=reopen_if=a story edits either class: correct the comment as MoveSuppliersPlanTest has it
### DW-609: Order short parts: the cautious quantity of a part can exceed its full quantity when its shortfall at the end of the month is larger than at the horizon (no cap in _worked)
- source: spec-24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w.md | severity: med | fix-risk: low | footprint: in-story
- evidence: order_short_parts.py _worked takes cautious from days[through].short and full from the horizon's short with no cap; not reachable in the supplied dataset (both dates measured)
- 2026-12-12T00:04:51Z status=open owner=24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w by=harvest note=for the 24.1 code review: cap cautious at full, with a test
- 2026-12-12T00:47:47Z status=resolved-by:24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w by=cr note=cautious capped at full in _worked; test_the_cautious_order_of_a_part_is_never_more_than_its_full_order, mutation red

### DW-610: Order short parts: a short part with no unit price (no lot on hand and no purchase order line) raises a bare KeyError from stock.unit_prices in _worked
- source: spec-24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: order_short_parts.py _worked reads price = prices[part] for every short part; every supplied short part has a price
- 2026-12-12T00:04:51Z status=routed owner=24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=harvest note=Story 24.2 owns the one-price rule (DW-517) and E13 F-3 (a part with two unit prices or a lot with no price): decide and pin what a short part with no price does, with a tier 1 test
- 2026-12-12T00:47:47Z occurrence=24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w
- 2026-12-12T03:38:34Z status=resolved-by:24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=adjudication note=a short part with no one unit price is not ordered, adds nothing to cost or money at risk, named in fact.no-price (veto U-202); E13 F-3 pinned with a second-price line; tier1 tests with mutation lines

### DW-611: Order short parts: the full order is the carried shortfall at the horizon, not its peak from the worked-from day, so a later delivery that lowers the carried shortfall leaves short days after the order arrives, and a part whose horizon shortfall rounds to 0 orders nothing yet sets the deadline
- source: spec-24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: order_short_parts._worked: full = _units(each["short"]) (the horizon day); supply.supply carries unmet need and a delivery lowers it (Dec 11 PART008: 121 on 12-22, 0 on 12-23, 335 on 12-24). Not reached in the supplied data: peak from workedFrom equals the horizon shortfall for both parts on both dates (measured).
- 2026-12-12T00:47:43Z status=routed owner=24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=cr note=decide the order size with 24.2 no-short-day-after-delivery check (peak from workedFrom); spec-bound rule in 24.1
- 2026-12-12T03:38:34Z status=resolved-by:24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=adjudication note=full order = peak carried shortfall from the delivery day; a part whose full quantity rounds to 0 is not ordered and sets no deadline; test_the_full_quantity_is_the_peak... red under the horizon mutation

### DW-612: Spine Conventions row "Items of step 2a" does not record the stored week column form {key, fallback} (both own-kind keys, Shape.WeeksOf HeadingOf, items.headings) added by Story 24.1 under U-194
- source: spec-24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: items.py module doc now reads weeks {columns: [key or {key, fallback}]}; ARCHITECTURE-SPINE.md L548 still lists only plain keys for week columns, while the row-cell and parameter key forms each carry an AMENDED clause (Rule 20).
- 2026-12-12T00:47:43Z status=escalated owner=burndown by=cr note=Rule 20: lead amends the spine row (planning artifact, outside review authority)
- 2026-12-12T09:47:32Z status=resolved-by:24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w owner=burndown by=merge_gate note=the spine row Items of step 2a carries the week-column form with its AMENDED marker (verified at the merge, b283c2cb)

### DW-613: Executor.Resolved sends a decimal string as a JSON number for a property the product declares numeric, for every kind's set and create (the data API refuses a decimal string for orderValue/value)
- source: spec-24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: src/OcuDocket/Flow/Executor.cls Resolved + IsNumber; measured: decimal string -> internal; tier 2/3 plan-applying classes green
- 2026-12-12T02:50:05Z status=by-design owner=24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=harvest note=lead ruling, veto U-203: the items keep money as a decimal string (spine); the executor converts at the product boundary

### DW-614: Order short parts: when an ordered part's peak carried shortfall exceeds its horizon shortfall, the horizon-based figures (fact.part short, money at risk, cautious remaining) diverge from the peak-based order
- source: spec-24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho.md | severity: low | fix-risk: low | footprint: in-story
- evidence: order_short_parts._after takes remaining as horizon shortfall less cautious units (Task 3), fact.part short stays the horizon value; a part short mid-window whose horizon shortfall rounds to 0 is ordered with a fact 'short by 0'; peak = horizon on the supplied data, both dates (measured)
- 2026-12-12T03:37:11Z status=wontfix-theoretical owner=24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=cr note=real once a dataset or as-of date makes an ordered part's peak exceed its horizon shortfall; then decide remaining = full less cautious

### DW-615: Rule 2: the per-kind tier 3 decision scripts repeat their helpers (session, get, post, validate, jq, expected, field, gate, facts, decision_listed) and the release-tree assembly instead of sourcing one shared file
- source: spec-24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: ci/tier3/order-short-parts.test.sh shares about 159 distinct lines with short-today.test.sh, which shares about 157 with stop-buying.test.sh; the spec names short-today.test.sh's pattern
- 2026-12-12T03:37:15Z status=escalated owner=burndown by=cr note=unify into one sourced ci/tier3 helper file; changes Epics 12, 13, 23 and 24 scripts, each re-run on its own stack
- 2026-12-12T09:47:32Z status=wontfix-accepted owner=burndown by=merge_gate note=Epic 24 decision sheet (decide): test-script duplication only; one shared helper would change and re-run four merged epics' tier 3 scripts before the freeze for no product gain; reopen_if after the contest the tier 3 decision scripts are next reworked

### DW-616: Rule 2: OrderShortPartsPlanTest copies Source from ShippingRulePlanTest and JournalRows and Entries from ShortTodayPlanTest and StopBuyingPlanTest instead of DecisionPlanCase holding them
- source: spec-24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: OrderShortPartsPlanTest.Source, JournalRows, Entries equal ShippingRulePlanTest.Source and ShortTodayPlanTest.JournalRows/Entries line for line; the spec cites the siblings' pattern
- 2026-12-12T03:37:18Z status=wontfix-accepted owner=24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho by=cr note=reopen_if=a fourth DecisionPlanCase subclass copies Source, JournalRows or Entries

### DW-617: U-201 condition: a test pins every supplier, part and basket name of OcuDocket.Text.OrderShortParts to the dataset's own name, title-cased only (never reworded); the kind's texts pass the public-text review
- source: inbox U-201 (owner answer #623) | severity: med | fix-risk: low | footprint: in-epic
- evidence: test_order_short_parts_catalog checks the keys exist, not that the words equal the dataset's names
- 2026-12-12T03:48:07Z status=routed owner=24-3-epic-24-burn-down by=burndown note=owner condition after review; Story 24.3
- 2026-12-12T05:29:22Z status=resolved-by:24-3-epic-24-burn-down by=adjudication note=OrderShortParts catalog names = the dataset's own (units included, no case change; .many plural only for singular count nouns); test_order_short_parts_catalog reads names from the dataset and requires them exactly (title-cased-unit and over-plural mutations red); public-text review done (veto U-206); README part 39 aligned

### DW-618: U-203 condition (1): Executor refuses a malformed decimal string for a property the product declares numeric before the call, never sends it (plus the existing number and string sides), with a test and mutation
- source: inbox U-203 (owner answer #625) | severity: med | fix-risk: low | footprint: in-epic
- evidence: Executor.Resolved sends a non-matching string as a string today; the product then answers internal
- 2026-12-12T03:48:07Z status=routed owner=24-3-epic-24-burn-down by=burndown note=owner condition after review; Story 24.3
- 2026-12-12T05:29:22Z status=resolved-by:24-3-epic-24-burn-down by=adjudication note=Executor refuses a non-decimal string for a numeric property in WriteRow before the row's read, journal and call (nothing sent: recordSent), earlier rows put back in reverse, logged failed; ExecutorTest refusal tests count reads (mutation red); number and string sides pinned (U-203)

### DW-619: U-203 condition (2): record in docs/handoff/ocudocket-bmad-handoff.md platform facts that the data API answers internal to a decimal string for orderValue and a line's value (takes a JSON number); evidence only, nothing filed
- source: inbox U-203 (owner answer #625) | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: measured by Story 24.2's implement stage on a throwaway stack
- 2026-12-12T03:48:07Z status=routed owner=24-3-epic-24-burn-down by=burndown note=owner condition after review; Story 24.3; handoff doc is a footprint extension
- 2026-12-12T05:29:22Z status=resolved-by:24-3-epic-24-burn-down by=adjudication note=docs/handoff/ocudocket-bmad-handoff.md section 6 'The product's data API': answers internal to a decimal string for orderValue and a line's value, takes a JSON number (measured 2026-12-12, Story 24.2); evidence only, nothing filed

### DW-624: Order short parts as of December 18 to 31: the cautious option orders 0 units for $0.00 (its delivery day is after the month end), yet it is offered and approving it settles as 'You ordered what is needed through December 31...'; the decision is then spent until a reset
- source: epic-24-retro F-1 | severity: med | fix-risk: med | footprint: in-epic
- evidence: order_short_parts.py:241 (_peak after through is empty), :435 always offered, :509 empty plan; Approve.cls:86,92 applies an empty non-leave-as-is plan; measured as of 2026-12-18: amount 0.00, 0 operations; not on Dec 11 (default) or Dec 14
- 2026-12-12T05:42:32Z status=decision-pending owner=burndown by=retro note=product call: recommended: leave the cautious option out when it orders 0 units or equals the full order (the full order then recommended, or order nothing when full costs at least the money at risk); spec-24-1 says 'always offered'
- 2026-12-12T09:47:32Z status=routed owner=burndown by=owner note=U-208 (relay, delegation), release readiness, before 30.5: leave the cautious option out when it would order 0 units or the same units as the full order. (1) when left out because nothing ordered now can arrive by the month end, one plain note sentence says so, dates from the engine, public-text review; Order nothing stays. (2) a test at an as-of date of December 18 to 31: option absent, note present, no press can settle the decision as an order of 0 units. (3) fresh-install figures for December 11 and 14 stay byte-identical; if one moves it goes to the Planner. (4) every live copy that says the cautious option is always offered (PRD, epics, UX, spec, README part) amended with a marker; mockups untouched
- 2026-12-12T20:27:43Z status=routed owner=32-2-leave-out-an-order-short-parts-cautious-option-that-would-or by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-12T22:10:59Z status=resolved-by:32-2-leave-out-an-order-short-parts-cautious-option-that-would-or by=adjudication note=order_short_parts.py offers cautious only when 0<units<full; note on order-nothing; plan/plug-in/API refuse it; LateDecemberTest + OrderShortPartsLateTest (Dec 21, 400 invalid-request, no write); Dec 11/14 expected unchanged

### DW-625: The two step 3 decisions name the same part differently: order short parts uses the dataset name with its unit ('Candy Canes (12 ct)', owner answer U-201), short today says 'candy cane' / 'Revenue per candy cane' although one unit is a 12-count pack
- source: epic-24-retro F-6 | severity: low | fix-risk: low | footprint: in-epic
- evidence: src/OcuDocket/Text/OrderShortParts.cls:78-79 vs src/OcuDocket/Text/ShortToday.cls:63-67
- 2026-12-12T05:42:32Z status=decision-pending owner=burndown by=retro note=product call: does U-201 (dataset names, never reworded) also cover short today? recommended: yes, as a release-readiness text change (touches its README part and tier 1-3 strings)
- 2026-12-12T09:47:32Z status=routed owner=burndown by=owner note=U-208 (relay, delegation), release readiness, before 30.5: yes, short today follows U-201 (dataset name exactly, units included, no case change, same plural rule) in its catalog, the pack list on screen and in print, the README part and the tests. One naming helper for both kinds if it crosses no held file and no AD-28 line; otherwise two catalogs and a test that both name every part the same way. U-196's per-part headings take the dataset name: heading wording goes in a veto item. Then list, without fixing, any other public text that words a part its own way and send the list to the Planner
- 2026-12-12T20:27:43Z status=routed owner=32-3-name-each-part-by-its-dataset-name-in-short-today by=orchestrator note=Planner_resume_plan_2026-12-12(delegation):Epic_32/33_release_readiness;DW-n_bullet_in_epics.md
- 2026-12-13T02:05:55Z occurrence=26-0-epic-25-deferred-cleanup
- 2026-12-13T02:58:52Z status=resolved-by:32-3-name-each-part-by-its-dataset-name-in-short-today by=adjudication note=ShortToday.cls names all 16 parts by dataset name (U-201 rule); test_part_names.py cross-checks both kinds' catalogs; README part and tier 3 headings; U-216 holds the words

### DW-630: flake: ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget put back in 5.347 s against 5 s on a slow hosted runner
- source: ci:48951703566 | severity: med | fix-risk: low | footprint: in-epic
- evidence: hosted run 48951703566 (d1fff113); capped at --cpus 0.6 locally: base 5f86f5b0 4.213/4.129 s, head d1fff113 4.264/4.192 s, so Epic 24's executor change adds nothing measurable; the runner was about 1.4x slower than Epic 23's
- 2026-12-12T09:43:07Z status=routed owner=burndown by=ci note=flake family of the release-readiness timing group (DW-458's budget, Story 12.5)
- 2026-12-12T09:45:47Z status=dropped by=lead note=duplicate of DW-445
- 2026-12-15T02:10:40Z occurrence=ci-check/epic21-run-1(run_49426811253,tier2,4105bbc3:5.298_s_against_5_s)

### DW-646: OrderShortPartsLateTest repeats about 100 lines of OrderShortPartsListTest's raise, await and clean helpers (Rule 2 copy forced while the sibling is held)
- source: spec-32-2-leave-out-an-order-short-parts-cautious-option-that-would-or.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: OrderShortPartsLateTest.cls OnBeforeAllTests, Restore, StateOf, IssueOf, Pass, Waits, AwaitTask, Features, Raise, Listed repeat OrderShortPartsListTest.cls; spec Design Notes: copied because the sibling is held by Epic 25 and pins December 11
- 2026-12-12T21:58:01Z status=routed owner=burndown by=cr note=extract one order-short-parts tier 2 base both classes extend, once Epic 25 merges and the sibling is no longer held
- 2026-12-13T09:22:10Z owner=32-5-give-every-kind-s-leave-as-is-option-one-path by=spec_gate note=32.5 reshapes the DecisionPlanCase-family test helpers; OrderShortPartsListTest is free since Epic 25 merged: extract one order-short-parts tier 2 base (or helper) that OrderShortPartsLateTest and OrderShortPartsListTest both use
- 2026-12-13T12:59:51Z status=resolved-by:32-5-give-every-kind-s-leave-as-is-option-one-path by=adjudication note=OrderShortPartsCase holds the shared raise/await/clean helpers; List and Late extend it

### DW-647: Short today's by-revenue texts would read 'per unit of unit' for a short part the catalog has no words for (Shape's unit.one fallback inside 'per unit of {part}')
- source: spec-32-3-name-each-part-by-its-dataset-name-in-short-today.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: spec Design Notes: Fallback (unchanged keys, new rendering); no part of the supplied dataset reaches it
- 2026-12-12T22:33:40Z status=wontfix-accepted owner=32-3-name-each-part-by-its-dataset-name-in-short-today by=spec_gate note=reopen_if=a served dataset (the second dataset included) has a short-today part uid without short-today catalog words

### DW-653: Short today's overdue row cell reads 'Longer than any delivery on record' (PRD FR-21 wording, contract example) while the overdue rule is 'at least as long as' (PRD glossary, deliveries.is_overdue >=): on Dec 14 two of the four chased shipments are on the way exactly the longest delivery
- source: spec-32-4-chase-the-shipments-the-engine-s-overdue-rule-marks.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Text/ShortToday.cls:51 short-today.row.overdue; prd.md:502 vs :142; Dec 14 5b2b1e26 and a91f55ee shipped 12-07 = 7 days = longest delivery 7; README part 38 now states the >= rule
- 2026-12-12T23:38:01Z status=decision-pending owner=burndown by=cr note=wording call (cell text vs rule); reaches Story 32.3's catalog, contract/decisions.json example, FR-21 and Epic 26's job
- 2026-12-13T17:42:47Z status=routed owner=26-3-test-the-full-five-decision-list-and-the-monday-journey by=merge_gate note=U-240_A-1:reword_short-today.row.overdue_to_the_engine's_rule_first_at_26's_re-dispatch
- 2026-12-14T00:12:39Z status=resolved-by:26-3-test-the-full-five-decision-list-and-the-monday-journey by=adjudication note=8cefd29b:both_row.overdue_texts,contract_example+Row,README56,pins;grep_old_words_only_KeyCellTest+handoff;mutations_observed(QA)
### DW-648: No CI path runs web/browser/guide-part1.spec.ts: no install tier names it, and default.sh runs every browser spec without OCD_SCREEN_STACK, so it skips
- source: spec-19-1-add-part-1-s-four-steps-and-the-item-the-guide-names.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: grep of ci/ finds no guide-part1; every other stack spec is named in an install-tier script; of the tiers only --settings starts its stack with OCUDOCKET_STEPS=1 2a
- 2026-12-12T23:19:33Z status=routed owner=19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use by=cr note=wire it, with 19.3's route specs, into a tier whose stack starts with OCUDOCKET_STEPS=1 2a (as settings.sh does)
- 2026-12-13T00:44:20Z occurrence=19-2-go-on-to-the-four-tasks-when-nothing-is-open-and-finish-with
- 2026-12-13T00:44:20Z status=routed owner=19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use by=cr note=also wire 19.2's guide-part1-nothing-open.spec.ts, with OCD_SCREEN_RESET_DIR, in the same 1 2a tier
- 2026-12-13T02:51:25Z status=resolved-by:19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use by=adjudication note=Epic 19's four stack specs run in ci/install-tier/settings.sh (--settings) after the settings specs; install-tier-cli.test.sh pins the order; --settings tier rc=0 all PASS at implement and review

### DW-649: Part 1's named item can mix a new decision list answer with the old strip answer, or the reverse, between the two reloads of one state version move
- source: spec-19-1-add-part-1-s-four-steps-and-the-item-the-guide-names.md | severity: low | fix-risk: med | footprint: in-story
- evidence: versionedLoad keeps state ready while it reloads (shell/versioned-load.ts), so the both-ready guard in namedItemNow holds only for each load's first answer; the pick corrects itself at the second answer
- 2026-12-12T23:19:41Z status=wontfix-accepted owner=19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=cr note=reopen_if=a browser test sees the marker or step 1's line change twice on one state version move

### DW-650: Steps 2 and 3 take their words from whatever steps 1 and 2 recorded, so opening a settled or failed decision or a non-confirming job first gives then approve or then confirm for an item without that control
- source: spec-19-1-add-part-1-s-four-steps-and-the-item-the-guide-names.md | severity: low | fix-risk: low | footprint: in-story
- evidence: decisions/guide.ts reads only hasNotes from step 1's record, and decision-open or job-rows-open of any item completes step 1 (ruling R-2; anything the reader opens counts)
- 2026-12-12T23:19:41Z status=by-design owner=19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=cr note=spec-bound by ruling R-2 (steps 2 and 3 follow the reader's own records); reopens only by a spec amendment

### DW-651: Story 19.1's spec helpers copy siblings: the gallery press() is components/guide.spec.ts's and the stack read() is pack-list.spec.ts's (and three more stack specs')
- source: spec-19-1-add-part-1-s-four-steps-and-the-item-the-guide-names.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: Playwright spec files cannot import another spec's helpers without registering its tests; one shared helper means editing other epics' specs (AC 7)
- 2026-12-12T23:19:41Z status=wontfix-accepted owner=19-1-add-part-1-s-four-steps-and-the-item-the-guide-names by=cr note=reopen_if=a shared browser or gallery helper module is added, or a third spec copies press()

### DW-652: At 320 px the sticky app header is 671 px tall in a 700 px high page (227 px at 375 px), so it covers the home view's rows at every scroll position
- source: spec-19-1-add-part-1-s-four-steps-and-the-item-the-guide-names.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: measured by code review 1 of 19.1 on a ci/stack.sh stack with steps 1 2a, guide on and off; a Playwright click on the marked row at 320x700 is intercepted by ocu-app-header .group.start
- 2026-12-12T23:19:41Z status=escalated owner=burndown by=cr note=the shell header, not Epic 19's; the DW-337 and DW-346 checks measure sideways scroll only, never the header's height
- 2026-12-13T08:15:40Z status=escalated owner=burndown by=unattended note=ruled by U-236 (owner, 2026-12-13): option (a), below about 600 px the app header wraps and is not sticky; browser test at 320x700 and 375x700 (marked row clickable, header not sticky), no change at 1024 px and wider; the orchestrator routes it to the release-readiness lane at Epic 19's merge gate
- 2026-12-13T12:26:27Z status=routed owner=34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=merge_gate note=U-236_A-1_option_a(below_~600px_wraps,not_sticky;browser_test_320x700,375x700;no_change_at_1024+)
- 2026-12-13T15:03:41Z status=resolved-by:34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=adjudication note=app-header_static_below_37.5rem;guide-part1.spec.ts_320x700/375x700_marked_row_clicked_after_scroll,header_not_sticky;600/768/1024_sticky_unchanged

### DW-654: Epic 19's stack spec copies the API read, the settle and the reset.sh runner from decision-log.spec.ts and reset.spec.ts instead of one shared helper
- source: spec-19-2-go-on-to-the-four-tasks-when-nothing-is-open-and-finish-with.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: guide-part1-nothing-open.spec.ts read(), words() and runReset() repeat decision-log.spec.ts L82-95 and L710; the spec forced the copy (AC 6: no edit to another epic's files)
- 2026-12-13T00:44:24Z status=routed owner=19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=cr note=Rule 2 spec-forced copy: when 19.4 adds its reset specs, export one Epic 19 browser helper and use it here
- 2026-12-13T07:44:13Z status=resolved-by:19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=adjudication note=shared helper web/browser/guide-route.ts holds the API read/post, settle, reset runner and page helpers; every Epic 19 stack spec imports it (mutation: renamed settleAll export reds nothing-open spec)
### DW-656: flake: demo/tests/capacity.test.sh busy failed once (the hold command did not print HELD; screen-when-full and units-back had no control) while tier 1 and other lanes' stacks ran; it passed 14/14 alone
- source: integrate suite 2026-12-12 (Epic 18, all.sh on d90c7f47) | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: all.sh run on the merged tree: busy exit 1, 8 PASS 6 FAIL; rerun alone 14 PASS, RC 0
- 2026-12-13T01:30:22Z status=routed owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=integrate note=flake; demo license hold under load; not a code change of the merge
- 2026-12-14T05:00:28Z status=escalated owner=burndown by=burndown note=decision_sheet:demo/tests/capacity.test.sh_is_under_demo/**,which_Epic_33_may_not_touch(common_rules);passed_14/14_alone,failed_once_under_other_lanes'_load;recommended:route_to_the_demo's_owner_(Story_30.4_or_30.5)_or_wontfix-accepted_reopen_if=busy_fails_in_a_run_with_no_other_stacks
- 2026-12-15T21:29:56Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=merge_gate note=demo_capacity_flake(demo/tests/capacity.test.sh,passed_14/14_alone);re-run_it_alone_and_under_load_in_the_rehearsal;flake_only_unless_it_fails_alone
- 2026-12-16T05:05:33Z status=routed owner=30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=lead note=split_ruling_2026-12-16:Story_30.3's_automated_rehearsal_moved_to_30.15
- 2026-12-16T10:42:40Z status=routed owner=30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=adjudication note=the_rehearsal_records_it(30.15);the_reading_and_verdict_come_from_the_hosted_run's_records_in_30.17
- 2026-12-16T10:57:38Z status=routed owner=30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=lead note=hosted_rehearsal_49778391326_capacity_job(alone_on_its_runner):same_3_FAILs(busy:hold_did_not_print_HELD,screen-when-full,units-back);failed_ALONE,so_not_only_a_load_flake;the_test_drops_the_hold_command's_own_lines;classification_to_the_Planner
- 2026-12-16T18:07:18Z status=wontfix-accepted by=adjudication note=30.17:capacity-test.py_now_prints_the_hold's_own_lines_(RESULT_hold-line/hold-end,masked,pinned);one_local_busy_run_alone_uncapped_PASS(busy2,screen-when-full3,units-back1);hosted_alone_1/1_fail_is_a_known_limit_of_the_measurement,no_visitor-facing_hold-path_defect;reopen_if=a_capacity_busy_run_fails_again_(its_RESULT_hold-*_lines_name_the_cause)

### DW-666: Hosted static job: the demo deploy tier-1 tests fail on Linux: the fake ssh in ci/tests/demo-deploy-lib.sh does not take rsync 3.2's -l <user> option, so the host name runs as the command (host.test: not found); 6 files, 210 FAIL lines
- source: ci-check/epic18-run-1 (run 49051474980) | severity: high | fix-risk: low | footprint: in-epic
- evidence: hosted static log: demo-deploy(58),-update(67),-checks(27),-dataset(26),-detached(26),-superset(6) FAIL; rsync error code 127; macOS openrsync passes user@host and hides it
- 2026-12-13T03:04:18Z status=open owner=18-11-epic-18-burn-down by=ci note=story red (Epic 18 test fixture); proposed [CI] rework item
- 2026-12-13T04:13:20Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=fake_ssh_skips_-l/-p_with_values(demo-deploy-lib.sh,demo/tests/deploy.test.sh);ubuntu24.04_rsync_3.2.8_red_before_0_FAIL_after;sshshape_case_red_on_macOS_with_old_parser;hosted_proof_pending_run-2

### DW-667: Hosted static job exceeds its 45-minute cap once Epic 18's 29 demo tier-1 files run in it: 61 of 74 files reached at 44.5 min, the demo files took 1,553 s of 2,667 s (demo-capacity-test 644 s, demo-deploy-detached 288 s) while failing fast
- source: ci-check/epic18-run-1 (run 49051474980) | severity: high | fix-risk: med | footprint: out-of-footprint
- evidence: static job 01:30-02:16 cancelled at timeout-minutes 45 in 'Tier 1 shell tests'; feature has no demo-* tier-1 files
- 2026-12-13T03:04:18Z status=open owner=18-11-epic-18-burn-down by=ci note=story red; the fix edits .github/workflows/ci.yml (shared): a demo tier-1 job of its own, or a larger cap; for the orchestrator
- 2026-12-13T04:13:20Z status=resolved-by:18-11-epic-18-burn-down by=adjudication note=demo-tier1_job(49min,Story_3.5_rule_from_1553s);static_45;ci/tier1-files.sh_one_list;package-files_pins_exactly-one-job_71_PASS;hosted_times_pending_run-2
### DW-635: The tier 2 CI job is at its time limit: split it (for example by class list, two stacks) so that its headroom returns
- source: ci:48951703566 | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Hosted 63 min (48951703566, Epic 24); local 2619 s with Epic 24 and 3269 s with Epic 25 (single runs, about 90 s of it a settle wait); hosted estimate with Epic 25 58 to 76 min; limit raised 75 to 109 in Epic 25
- 2026-12-12T14:12:15Z status=routed owner=burndown by=burndown note=release readiness, before 30.5 (Planner ruling 2026-12-12)
- 2026-12-13T00:13:31Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=orchestrator note=Planner_resume_plan_2026-12-12:Epic_33
- 2026-12-13T03:06:07Z occurrence=epic-18 by=orchestrator note=Planner_2026-12-13:Epic_18_adds_a_demo-tier1_job_to_ci.yml(static_keeps_45);Epic_33_inherits_and_integrates_it;the_split's_one-job-per-file_check_covers_it
- 2026-12-14T03:19:40Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=adjudication note=tier2_is_a_two-part_matrix(ci/tier.sh_2_--part_1|2);parts_1079s/1887s_at_0.6CPU_both_PASS;limit_72_per_part_by_rule;hosted_proof_on_ci-check/epic33-run-1

### DW-636: The tier 2 run log never shows what the plan tests' teardown ended: ci/tier.sh keeps only the RES lines of a class's session, so a test that starts leaving analyses is ended, logged and not seen
- source: spec-25-3-epic-25-burn-down.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: DecisionPlanCase.EndRaised logs class, test and count in the unit-test output; ci/tier.sh session() pipes every session through grep '^RES ' and class_out is read for the counts only; since the teardown ends the leftover, the per-class count no longer shows it either (measured: Press without EndAnalysis, StopBuyingPlanTest 5 of 5, count 1 then 1)
- 2026-12-12T16:32:47Z status=escalated owner=burndown by=cr note=for the lead: 25.3's intent forbids a ci/tier.sh change; print the teardown lines, best with DW-635
- 2026-12-13T00:13:31Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=merge_gate note=Planner_2026-12-12:with_the_tier_2_split(Epic_33);runner_rec=print_teardown_lines_in_ci/tier.sh
- 2026-12-13T12:52:29Z occurrence=33-2-close-the-unfinished-analysis-and-reconcile-flakes-in-tier-2 note=ShippingRuleCase.EndRunning's 'ended N uncompleted analysis(es)' line has no _seconds=, so ci/tier.sh drops it
- 2026-12-14T03:19:40Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=adjudication note=ci/tier.sh_prints_RES_teardown_lines(uncompleted_analysis(es));printed_in_part_2;phrase_pinned_in_tier.test.sh

### DW-655: move-suppliers: the served reason.newly-short sentence of the real item (key and date placeholders through the real OcuDocket.Flow.Shape, the full-order-first state) is pinned only by the tier 1 Python mirror and the synthetic KeyParamTest kind
- source: spec-26-0-epic-25-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: no tier 2 test serves the real move-suppliers item in the full-order-first state; python/tests/test_move_suppliers_catalog.py re-implements Shape's key rendering
- 2026-12-13T01:13:05Z status=routed owner=26-3-test-the-full-five-decision-list-and-the-monday-journey by=harvest note=serve it on a stack with Epic 25 retro A-2's both-orders test (DW-621's shared case class)
- 2026-12-13T02:05:55Z occurrence=26-0-epic-25-deferred-cleanup
- 2026-12-13T17:54:20Z status=routed owner=26-4-test-the-step-3-decisions-across-each-other-s-approvals by=spec_gate note=split_of_26.3:moved_with_its_bullet_to_Story_26.4_(unattended_ruling,decide)
- 2026-12-14T04:55:28Z status=resolved-by:26-4-test-the-step-3-decisions-across-each-other-s-approvals by=adjudication note=906edad9:OrderAndMoveTest_SERVED_REASON_serves_reason.newly-short_through_real_Shape.ItemOf_in_the_full-order-first_state(90_Gingerbread_Cookies_(10_ct)_Sunday_January_31_2027_from_the_engine);mutation_red

### DW-657: spine Conventions row 'Items of step 2a' (amended under U-220) says a key entry's placeholders are filled 'from the same item's typed parameters (never another key ...)', while the ruled move-suppliers design fills {newPart} from a key parameter of the same object
- source: spec-26-0-epic-25-deferred-cleanup.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: spine line 548 vs move_suppliers._option newPart=items.keyed(...) and Shape.Lay laying plain keys before the placeholder keys; read literally the row forbids the A1 reason, and a later story could make Shape refuse it
- 2026-12-13T02:05:55Z status=routed owner=26-0-epic-25-deferred-cleanup by=cr note=for the lead (planning text): reword to 'from the other parameters of the same object (a typed value or a key without placeholders; never another key with placeholders, never free text: U-81 stands)'
- 2026-12-13T02:07:23Z status=resolved-by:26-0-epic-25-deferred-cleanup by=adjudication note=spine_Conventions_row_Items_of_step_2a_reworded_by_the_lead_as_the_note_suggests(typed_value_or_key_without_placeholders);lint_ok

### DW-658: Shape.Lay: each own-kind key parameter now costs two more catalog lookups (HoldsPlaceholders' Has and Names before KeyText's Has and Render); Renderer.CatalogEntries caches nothing
- source: spec-26-0-epic-25-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-story
- evidence: measured on a throwaway stack (cr260, step 0 catalogs): Has 0.21-0.27 ms and Names 0.21-0.27 ms per call, so about 0.5 ms more per key parameter laid
- 2026-12-13T02:05:55Z status=wontfix-accepted owner=26-0-epic-25-deferred-cleanup by=cr note=reopen_if=the decision list takes over 3 s to show (NFR-8) or a catalog lookup measures above 1 ms on a stack with every step on

### DW-659: move-suppliers: a part short today but not horizon-short that the delayed probe makes short would be named in reason.newly-short with 'though that part is not short now'
- source: spec-26-0-epic-25-deferred-cleanup.md | severity: low | fix-risk: low | footprint: in-story
- evidence: PART001 is short today and not in supply.supply short on Dec 11 and 14 (measured), so the first triage row's premise is false; PART001 is never newly short for delays of 6 to 90 days, fresh and full-order-first, both dates (measured)
- 2026-12-13T02:05:55Z status=wontfix-theoretical owner=26-0-epic-25-deferred-cleanup by=cr note=real when a dataset has a part short today but not horizon-short with lines at an unreliable supplier whose delay makes it short

### DW-662: short today's row cell short-today.row.overdue reads 'Longer than any delivery on record' (capital L) while the fixed wording and the chase job's row.overdue read 'longer than any delivery on record'
- source: spec-26-1-list-the-overdue-shipments-as-a-job.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: src/OcuDocket/Text/ShortToday.cls short-today.row.overdue vs EXPERIENCE figure-rows and contract Row example (lower case); ShortToday.cls is held by Epic 32
- 2026-12-13T02:34:13Z status=wontfix-accepted owner=26-1-list-the-overdue-shipments-as-a-job by=harvest note=reopen_if=the two cells show side by side on one screen with different case, or a public-text review asks for one form

### DW-669: chase-overdue-shipments: Story 26.2's plan names ocuChasedTime in jobs/chase_overdue_shipments.py, so pin (e) of ci/tests/contract-step-3.test.sh must list the module or tier 1 CI goes red
- source: spec-26-1-list-the-overdue-shipments-as-a-job.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: 26.1's module doc named the attribute and the pin failed (FAIL outside tests only ChasedTimeAttribute.cls, Lists.cls, tables.py and short_today.py name ocuChasedTime: python/ocudocket/jobs/chase_overdue_shipments.py); 26.1's review reworded the doc. A set of ocuChasedTime in 26.2's plan (as short_today.py's CHASED_ATTRIBUTE) names it again.
- 2026-12-13T04:15:37Z status=routed owner=26-2-confirm-the-chase-mark-every-listed-shipment-as-chased by=cr note=add the module to ALLOWED and to header line (e) of contract-step-3.test.sh; run every ci/tests/*.test.sh before commit
- 2026-12-13T08:08:20Z status=resolved-by:26-2-confirm-the-chase-mark-every-listed-shipment-as-chased by=adjudication note=ci/tests/contract-step-3.test.sh_pin_(e)_lists_jobs/chase_overdue_shipments.py;test_passes(e1bfbaf7)

### DW-687: short today's rows guard chasedAt with items._real_instant, a private helper of the plug-in interface; items.py has no public instant predicate
- source: spec-26-2-confirm-the-chase-mark-every-listed-shipment-as-chased.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: python/ocudocket/kinds/short_today.py:230 (held, exact grant) calls items._real_instant; the check must equal the one items.rows applies to chasedAt; cross-module _ calls are this code base's convention (stop_buying._whole/_money/_names, plugins._modules)
- 2026-12-13T07:58:39Z status=wontfix-accepted owner=26-2-confirm-the-chase-mark-every-listed-shipment-as-chased by=cr note=reopen_if=items._real_instant is renamed or changes meaning, or short_today.py is granted again (then add a public instant predicate to items.py and call it there)
### DW-671: EndLeft answers OK with 0 when the issue's latest analysis is not Waiting (e.g. still running), so Reraise could start a second analysis beside it
- source: spec-32-1-raise-a-decision-again-when-the-product-closes-its-only-open.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Edge Case Hunter, code read only; forced and race runs never closed an issue under a running analysis
- 2026-12-13T06:28:57Z status=open owner=32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=harvest note=unverified; code review to settle (patch a guard or close with evidence)
- 2026-12-13T09:07:48Z status=resolved-by:32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=adjudication note=patched in the 32.1 code review: running analysis held up to 120 s then failed with the warning; ReraiseTest TestAnIssueWhoseAnalysisStillRunsIsLeftUntilTheAnalysisHasSettled

### DW-672: Reraise does not wait for the new analysis row or read it back after runissueanalysis, so a slower product could read the open issue as spent and fail the record in the next run
- source: spec-32-1-raise-a-decision-again-when-the-product-closes-its-only-open.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Edge Case Hunter and Verification Gap, inference; on stacks the row existed when the reconcile answered (13/13, 0.6 CPU, race 9/9)
- 2026-12-13T06:28:57Z status=open owner=32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=harvest note=unverified; code review to settle
- 2026-12-13T09:07:48Z status=resolved-by:32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=adjudication note=patched in the 32.1 code review: Reraise reads the new analysis back within 5 s; IssuesTest TestReraiseReadsTheAnalysisItStartedBack

### DW-673: The job and weather-warning kinds share the re-raise path but no test forces a product close on them (decisions only)
- source: spec-32-1-raise-a-decision-again-when-the-product-closes-its-only-open.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Verification Gap; spec names jobs and warnings as inference
- 2026-12-13T06:28:57Z status=open owner=32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=harvest note=a forced close of the test job kind and the warning kind would settle it
- 2026-12-13T09:07:48Z status=resolved-by:32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=adjudication note=patched in the 32.1 code review: tier 3 ReconcileTest forces the close on the warning kind; the job kind shares the same no-task path and record type (closed with evidence)

### DW-684: A recovery of step 4b started inside the reconcile's budget makes up to four product calls in a row, so the Reconcile bounds sum (one call after the budget) holds only while each call answers fast
- source: spec-32-1-raise-a-decision-again-when-the-product-closes-its-only-open.md | severity: med | fix-risk: high | footprint: in-story
- evidence: Recover checks Spent once per record, then EndLeft (status write, closeissue) and Reraise (status write, runissueanalysis) run; a stop between them leaves the issue closed manual or open with a terminated analysis, so the next run fails the record. Measured fast on stack cr321a (each read-back at once).
- 2026-12-13T07:41:06Z status=escalated owner=burndown by=cr note=owner: amend Reconcile bounds to name the recovery, or build a resumable recovery (Story 32.1 code review)
- 2026-12-13T17:42:47Z status=routed owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=merge_gate note=U-240_A-3:no_resumable_recovery;Conventions_row_Reconcile_bounds_names_the_4_calls+timeouts+worst-case_sum;Spent_check_if_needed
- 2026-12-14T05:40:08Z status=resolved-by:34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=adjudication note=recovery_calls_gated_by_the_run_budget_(close_phase_outside,veto_U-250_kept);stop=failed_recovery,no_resume(U-240);spine_row_Reconcile_bounds:re-raise_recovery;ReraiseTest_(d),(e),SpentRun_tests_red_first

### DW-685: AD-6 still says nothing raises a candidate a second time, beside AD-7's amended re-raise of the same issue (Story 32.1)
- source: spec-32-1-raise-a-decision-again-when-the-product-closes-its-only-open.md | severity: low | fix-risk: low | footprint: in-story
- evidence: ARCHITECTURE-SPINE.md AD-6 Rule 'Each candidate is raised once between restores ... Nothing raises it a second time.' and AD-7 Rule 'raises the same issue again ... at most 3 times'; the spec reads the same issue as no second raise.
- 2026-12-13T07:41:06Z status=wontfix-accepted owner=32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=cr note=reopen_if=a later plan reads AD-6 as forbidding the re-raise of the same issue that AD-7 now allows

### DW-686: At the bound a failed EndLeft writes the warning that says the reconcile could not raise the issue again, although no raise was due
- source: spec-32-1-raise-a-decision-again-when-the-product-closes-its-only-open.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Reconcile.Recover writes the third U-224 text for any failed call; at the bound only EndLeft runs. The record fails in that run either way, with its error in the text.
- 2026-12-13T07:41:06Z status=by-design owner=32-1-raise-a-decision-again-when-the-product-closes-its-only-open by=cr note=U-224 fixes the three warning texts; a fourth for the bound would be new public text

### DW-694: Story 32.5's per-kind 'data unchanged' assertions in the gone-decision tests have never been seen red: the recorded mutation is caught first by the shared failure shape
- source: spec-32-5-give-every-kind-s-leave-as-is-option-one-path.md | severity: med | fix-risk: low | footprint: in-story
- evidence: implement review layers; unverified (no mutation reaches only the per-kind data check)
- 2026-12-13T11:39:42Z status=open owner=32-5-give-every-kind-s-leave-as-is-option-one-path by=harvest note=code review: demonstrate a mutation that reaches the per-kind data check, or close with evidence
- 2026-12-13T12:59:51Z status=resolved-by:32-5-give-every-kind-s-leave-as-is-option-one-path by=adjudication note=QA mutation turned each kind data-unchanged assertion red (five kinds); CR confirmed
### DW-660: guide-part1.spec.ts does not restore the stack itself: in the --settings tier its start state comes from the route specs' closing reset.sh (tier order), not from its own reset
- source: spec-19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: web/browser/guide-part1.spec.ts:57 beforeAll writes the step list only; never resets or waits for stop-buying__all open (verification-gap, 19.3 implement)
- 2026-12-13T02:11:38Z status=routed owner=19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=harvest note=Rule 19 hermeticity; fix with DW-654's shared helper in 19.4 (reset at start like the route specs)
- 2026-12-13T02:39:22Z occurrence=19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use
- 2026-12-13T07:44:13Z status=resolved-by:19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=adjudication note=guide-part1.spec.ts beforeAll now runs its own freshList through the shared helper

### DW-661: settings.sh's duration-line rule is pinned only by text greps in install-tier-cli.test.sh and by the end-to-end tier run; no unit test runs settings_spec against stubbed spec output
- source: spec-19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use.md | severity: low | fix-risk: low | footprint: in-story
- evidence: ci/tests/install-tier-cli.test.sh:85; the rule-dropped mutation was seen red
- 2026-12-13T02:11:38Z status=wontfix-accepted owner=19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use by=harvest note=reopen_if=a --settings tier run passes while a route spec prints no guide_route_*_seconds line

### DW-663: install-probes timeout-minutes (127), its sizing comment and the package-files pin carry no term for Epic 19's four stack specs in --settings (settings_seconds 291 against the 119 the budget holds)
- source: spec-19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 19.3 tier run: settings_seconds=291 (119 before); by the job's own rule (twice the local time, rounded up to 5 min) the settings term is 10 min, not 5 (127 to 132); ci.yml and package-files.test.sh are held; the CI step name still names the settings specs only
- 2026-12-13T02:39:20Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=cr note=for Epic 33 to weigh with the other limits; no 19.x story may change a CI time limit (owner ruling)
- 2026-12-13T12:26:27Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=merge_gate note=U-236_A-3:a_term_for_Epic_19's_specs_in_install-probes(--settings_grew_119->751s_locally)
- 2026-12-13T19:08:17Z occurrence=21-3-install-with-the-second-dataset-by-one-setting
- 2026-12-14T03:19:40Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=adjudication note=install-probes_154_counts_Epic_19's_--settings_specs_in_its_hosted_basis(1245s_on_run_49128825016);the_step_name_wording_(names_the_settings_specs_only)_left_unchanged_on_purpose:cosmetic,_beside_Epic_21's_granted_line

### DW-664: A failed API call of a stack spec prints its Authorization header (Basic base64 of the account) in Playwright's call log, and the install tiers mask only the plain password
- source: spec-19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: playwright-core coreBundle.js _sendRequest logs every request header into the error's call log; the Basic-auth read helpers of the other stack specs (decision-log.spec.ts and others) keep it; settings.sh, log.sh and default.sh sed the plain password only; guide-route.ts now reports such a failure by its first line
- 2026-12-13T02:39:26Z status=wontfix-accepted owner=19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use by=cr note=reopen_if=a stack spec signs its API calls with an account that is not the documented default (.env.example), or a tier log shows an authorization header

### DW-665: No check requires every web/browser stack spec (one that skips without OCD_SCREEN_STACK) to be named by an install-tier case, so a new stack spec can go unwired as guide-part1.spec.ts did (DW-648)
- source: spec-19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use.md | severity: low | fix-risk: low | footprint: in-story
- evidence: install-tier-cli.test.sh pins the four Epic 19 specs by name only; the 19.4 reset, nothing-open and demo stack specs will need wiring by hand
- 2026-12-13T02:39:29Z status=wontfix-accepted owner=19-3-test-the-whole-guide-route-in-a-browser-clean-and-from-a-use by=cr note=reopen_if=a web/browser/*.spec.ts that skips without OCD_SCREEN_STACK is named by no ci/install-tier/*.sh

### DW-674: AC 5's only recorded mutation reds at the sign-in; no mutation shows the post-reset snapshot equality, the listed equality, the empty log or the reset-number check can fail
- source: spec-19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi.md | severity: med | fix-risk: low | footprint: in-story
- evidence: web/browser/guide-route-restore.spec.ts; the reset.sh-without-restore mutation stops at sign-in before the product comparisons (implement self-review)
- 2026-12-13T06:50:14Z status=open owner=19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=harvest note=Rule 19: demonstrate each comparison can fail with a test-side mutation (e.g. snapshot taken before the Approve's effect, or a forced extra log row), not a product change
- 2026-12-13T07:44:13Z status=resolved-by:19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=adjudication note=QA recorded six test-side mutations, each red at the AC 5 check it names (snapshot, listed equality, empty log, log view, reset number, Failed pill)

### DW-675: The restore spec's Approve 'in flight' at reset.sh is best effort (about a 2 s margin); a faster or slower machine turns it into a settled Approve or fails the pre-reset check
- source: spec-19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi.md | severity: low | fix-risk: med | footprint: in-story
- evidence: pressRecorded confirms no outcome before reset.sh starts; the state after a restore equals the capture either way
- 2026-12-13T06:50:14Z status=wontfix-accepted owner=19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi by=harvest note=reopen_if=the restore spec's pre-reset 'no outcome yet' check fails on a run, or a hosted run shows the press settled before reset.sh

### DW-683: A 2xx answer with an empty body comes back from the generated transport as undefined, and the Approve and Confirm presses read it as (answer).data, which raises a TypeError; measured only for the status read during a restart (FE-7 guards that one)
- source: spec-19-4-test-the-route-across-a-reset-with-a-browser-open-with-nothi.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: web/src/generated/api.ts:183 returns undefined for an empty body; approve-press.ts:126 and confirm-press.ts:115 read run.value.data; 19.4 measured GET /v1/status answered 200 with no body during reset.sh
- 2026-12-13T07:38:56Z status=escalated owner=burndown by=cr note=unverified for a POST: 19.4 CR-1's restore run printed in_flight_answer=200 applied; a press sent mid-outage is unmeasured
- 2026-12-13T08:15:40Z status=escalated owner=burndown by=unattended note=ruled by U-236 (owner, 2026-12-13): approved; guard the Approve and Confirm presses' answer read as FE-7 guards readStatus, red-first, so an empty 2xx answer shows the no-answer notice; measure only if cheaper than the guard; the orchestrator routes it at Epic 19's merge gate
- 2026-12-13T12:26:27Z status=routed owner=34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=merge_gate note=U-236_A-2(guard_the_Approve/Confirm_answer_read_as_FE-7,red-first;measure_only_if_cheaper)
- 2026-12-13T15:03:41Z status=resolved-by:34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=adjudication note=pressAnswer_guard_in_approve-press.ts_used_by_both_presses;red-first_unit_cases(undefined,null,no_data)+browser_route_stub_200_empty
### DW-682: tier 3 approve.test.sh: the queued Approve answered 503 no-outcome on hosted run 49071062353 (the integrated Epic 18 head with Epics 24 and 25)
- source: ci-check/epic18-run-2 (run 49071062353) | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: tier3 log: FAIL approve: the queued Approve answered 503 {code:no-outcome}; Epic 18 changes no src/ or ci/tier3 file; ApproveTest and decision plan classes changed in the merged Epics 24-25
- 2026-12-13T06:58:27Z status=escalated owner=burndown by=ci note=inherited red, not Epic 18 code; for the orchestrator to route (Epic 25 or Epic 33) and to judge flake or regression
- 2026-12-13T07:06:35Z status=escalated owner=burndown by=ci note=correction:Epic_18_changes_three_src_files(Ops/DemoSetting.cls_15_lines_BI_reader_left_out_of_the_password_change;Test/Ops/BiReaderRoleTest.cls;Test/Ops/DemoSettingTest.cls),none_on_the_Approve_path;no_ci/tier3_file;Planner_2026-12-13:completion_on_local_gates;to_Story_33.6_after_merge
- 2026-12-13T08:10:06Z status=escalated owner=33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=orchestrator note=Planner_2026-12-13:own_item_in_Story_33.6;stays_escalated;closes_only_on_an_explained_cause
- 2026-12-13T09:57:28Z by=adjudication note=kept_escalated_with_Story_33.6_(Planner:_closes_only_on_an_explained_cause);_33.6_added_check_5's_timeline_and_check_2's_approve_slow_timeline_and_the_tier_3_log_artifact;_lead_inference:_Analysis.TriggeredWithin_30s_poll_(Report)_in_the_one-job_OcuDocket_Analysis_item,_after_Epic_17's_60a36e7c_settles_the_tier_3_candidates;_the_hosted_ci-check/epic33-run-1_decides
- 2026-12-14T18:14:18Z occurrence=ci-check/epic33-run-2 by=lead note=run_49329748866:queued_Approve_applied_in_42.84s_(approve_start_34.416s,outcome_42.372s),no_503;second_Approve_applied_10.36s;Planner:noted
- 2026-12-14T16:28:25Z occurrence=ci-check/epic26-run-2(run_49312083056,359a6557):approve_queued_seconds=44.377_answered_503_no-outcome
- 2026-12-15T02:10:40Z occurrence=ci-check/epic21-run-1(run_49426811253,tier3,4105bbc3):approve.test.sh_queued_Approve_answered_503_no-outcome
- 2026-12-15T07:05:10Z occurrence=ci-check/epic33-run-3 by=lead note=queued_Approve_41.70s_applied,no_503
- 2026-12-15T21:03:18Z occurrence=ci-check/epic33-run-4 by=lead note=run_49626004643_tier3_approve.test.sh:queued_Approve_503_no-outcome_at_49.44s;Approve_started_54.19s,applied_57.72s;after_wait_18.12s;minute_task_44.18s;Analysis_error_885_(did_not_read_workflow_action_triggered_within_30s)_in_the_slow_case
- 2026-12-15T21:05:09Z status=routed owner=burndown by=unattended note=U-264: Epic 30 release blocker ahead of 30.5; red-first reproduces the hosted 503 (queued Approve straight after the slow-reconcile case, Analysis error 885; runs 2-4 42.84/41.70/49.44 s)
- 2026-12-15T21:29:56Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=merge_gate note=U-264_release_blocker:Epic_30_inserts_its_own_story_ahead_of_30.5_and_re-owns_this;red_first_reproduces_the_hosted_503(queued_Approve_after_slow-reconcile,Analysis_error_885;runs_2-4_42.84/41.70/49.44s);no_deadline-only_fix;503_screen_must_not_read_failed_and_put_back;no_waiver_at_30.5
- 2026-12-15T21:41:08Z status=routed owner=30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t by=lead note=U-264:the_inserted_release-blocker_story_ahead_of_30.5(re-owned_from_30-5_as_the_merge_gate_directed)
- 2026-12-16T02:49:30Z status=resolved-by:30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t by=adjudication note=build_c1f60305+QA+review:Analysis.Report_ends_its_wait_on_any_non-workflow_status(no_30s_hold_of_the_one_analysis_job);red_first_503_no-outcome_50.19s(hosted_49.44s)->200_applied_41.07s;approve.test.sh_check3_at_:58.5,check5_no_reply_waiting;three_fresh-stack_runs_green;no_product_number_moved;the_release_run_confirms_on_hosted
### DW-668: flake: web/browser/pack-list.spec.ts:175 (light mode, print to PDF) failed in the install-probes screen case with 'Error: unexpected end of file' at pdfPages(page.pdf(...)) (pack-list.spec.ts:274) on a hosted runner
- source: ci:49059595246 | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: hosted run 49059595246 install-probes on 53c0b4be: test 2 red, dark-mode tests not run; same spec passed in hosted run 49042311376 (a5545520) with no web/ or ci/install-tier/ change between the two heads
- 2026-12-13T04:11:56Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=ci note=flake: the PDF read back truncated; settle or retry the page.pdf buffer read, or measure, before the release run (U-173 standard: fixed, not waived)
- 2026-12-13T15:36:19Z status=resolved-by:33-3-close-the-install-and-python-unit-flakes by=adjudication note=cause:_web/browser/pdf-text.ts_trimmed_a_trailing_CR_before_endstream,_dropping_the_last_byte_of_a_compressed_stream_ending_in_0x0D_(about_1_in_238,_measured);_fix:_read_exactly_/Length_bytes_(direct_or_indirect);_gallery_pdf-text.spec.ts_15/15,_old_endOfData_turns_the_0x0d_cases_red;_--log_passed_on_a_real_Chromium_PDF;_hosted_proof_at_ci-check/epic33-run-1

### DW-676: Action.OutsideWait 4 (U-227) leaves the queued Approve's not-cut promise about 0.15 s of worst-case margin (was 1.15 s): tier 3 approve.test.sh check 5 and ReconcileRulesTest (a)
- source: spec-33-1-take-the-wall-clock-fragility-out-of-the-timed-tests.md | severity: med | fix-risk: high | footprint: out-of-footprint
- evidence: Probe on stack ocd-epic-33-e33r: the status left 40.042 s (uncapped) and 40.059 s (0.4 CPU) after the press write; the cut now fires from 40.0 s after it (was 41.0); check 5 not cut in 4 of 4 runs
- 2026-12-13T06:52:16Z status=escalated owner=burndown by=cr note=product call: count the cut and deadline from the write instant (spine: whole seconds); watch check 5 in epic33-run-1
- 2026-12-13T07:09:53Z status=routed owner=33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=orchestrator_answer note=Planner_ruling_2026-12-13:Story_33.6_owns_DW-676_and_DW-682;diagnose_first,never_loosen_check_5;Press.Deadline_size_to_the_Planner_with_the_diagnosis
- 2026-12-13T09:57:28Z status=resolved-by:33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=adjudication note=Press.Deadline_50_(Planner_ruling_answers-2026-12-13b):_the_cut_at_46-phi_s_vs_the_status_leaving_at_40.04-40.06s_(about_5s_of_margin,_was_0.15s);_ReconcileRulesTest_pins_the_earliest_cut_(Deadline-OutsideWait-1=45)_later_than_the_worst-case_status_leave_(35+5),_mutations_Deadline=45_and_OutsideWait=9_red;_approve.test.sh_on_50:_41.022,40.991,40.988s_not_cut;_hosted_proof_at_ci-check/epic33-run-1

### DW-677: Names and log text still call Action.OutsideWait the time outside the wait (now the reserve after it): ApproveTest outside-wait method name, AwaitAction warning and doc comment, ReconcileRulesTest (a)
- source: spec-33-1-take-the-wall-clock-fragility-out-of-the-timed-tests.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ApproveTest method ...SpendsLessThanOutsideWaitSecondsOutsideItsWait now asserts seconds < room (5 s); Action.AwaitAction warns 'less N seconds outside the wait'; both outside the story's grant
- 2026-12-13T06:52:16Z status=wontfix-accepted owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=cr note=reopen_if=after Epic 32 merges, grep 'outside the wait' in Action.cls or the ApproveTest method name still finds it

### DW-678: ci/tier.sh RES timing lines print out of run order: ORDER BY ta.ID sorts the composite child ids of %UnitTest_Result.TestAssert as text
- source: spec-33-1-take-the-wall-clock-fragility-out-of-the-timed-tests.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Stack e33r: approve_after_wait_seconds printed before approve_outside_seconds of the same method, and the fifth Test172 run before the first four
- 2026-12-13T06:52:16Z status=by-design owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=cr note=spec Task 5 prescribes ORDER BY ta.ID; no reader depends on the order; Story 33.4 extends this query (DW-636)

### DW-679: AwaitAction counts the cut from PressedAt's whole second while Press.Await counts the deadline from Open's earlier started second: a second boundary between them leaves OutsideWait - 1.2 s after the cut
- source: spec-33-1-take-the-wall-clock-fragility-out-of-the-timed-tests.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: Press.Open reads started = Seconds() before Store.Press.Begin sets PressedAt = Now(); Action.PressedSeconds reads PressedAt; the gap is a few statements
- 2026-12-13T06:52:16Z status=wontfix-theoretical owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=cr note=real if a press logs the cut-wait warning and answers no-outcome (needs a 36 s queue, an unmoved status and a boundary)

### DW-680: ApproveTest outside-wait method reads ticks before Amount() and Stated() (a decision read), so approve_outside_seconds counts the test's own pre-write work
- source: spec-33-1-take-the-wall-clock-fragility-out-of-the-timed-tests.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ApproveTest.cls: ticks is read before ..Press(cancel, ..Amount()), and Press() calls ..Stated() (Lists.Decision) before Store.Press.Begin; 0.4 CPU: 3.780 to 4.335 s of 5
- 2026-12-13T06:52:16Z status=wontfix-accepted owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=cr note=reopen_if=the method goes red on the whole-outside assert while approve_after_wait_seconds is under 3.8

### DW-681: Nothing pins where AwaitAction's cut fires: the SlowestReconcile sibling passes uncapped with OutsideWait 1; only ReconcileRulesTest (c) pins the value
- source: spec-33-1-take-the-wall-clock-fragility-out-of-the-timed-tests.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: Stack e33r with OutsideWait 1 loaded: the sibling passed uncapped (44.720 s, 0.720 s after the cut) and failed at 0.4 CPU (no outcome by 44.388 s)
- 2026-12-13T06:52:16Z status=wontfix-accepted owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=cr note=reopen_if=a change to Action.AwaitAction's cut condition or Action.PressedSeconds lands
### DW-670: Served public text that still words a part its own way: Lots.cls lots.task.request and lots.task.checked must say 'Candy Canes (12 ct)'; docs/readme/39-order-short-parts.md line 25 names parts by dataset name; docs/readme/38-short-today.md line 3 reads '70 units can ship'
- source: U-223 (Story 32.3 list) | severity: low | fix-risk: low | footprint: in-epic
- evidence: Planner U-223 at 2026-12-13T04:34:16Z#683: RULED; 32.3 already committed, so to the 33.x polish; contract examples and screen-test fixtures change only where a changed text or test needs it
- 2026-12-13T04:35:01Z status=routed owner=33-5-measure-the-pack-list-in-the-real-log by=orchestrator note=owner_U-223_ruled
- 2026-12-13T23:34:01Z status=resolved-by:33-5-measure-the-pack-list-in-the-real-log by=adjudication note=Lots.cls_request_and_checked_say_Candy_Canes_(12_ct)(test_readme_lots_red_on_revert);README_38_line3_'70_units_can_ship'(test_the_shippable_figure_is_stated_in_units);README_39_line25_dataset_names(test_readme_order_short_parts);epics.md_UX-DR97_and_Story_6.2_amended;EXPERIENCE.md:745_and_mockup_held_by_epic34_go_to_burndown_33.8

### DW-688: ApproveTest outside-the-wait doc comment still says the deadline sum's room 'is 5 s' beside the changed 50 - 5 - 30 - 5 = 10
- source: spec-33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: src/OcuDocket/Test/Flow/ApproveTest.cls:525; held by Epic 32 (DW-632), grant covered one comment line
- 2026-12-13T09:19:26Z status=wontfix-accepted owner=33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=harvest note=reopen_if=Epic 32 merged and ApproveTest.cls still says 'is 5 s' at the lead's final integrate-forward (then a one-line comment fix)
- 2026-12-13T11:09:19Z status=routed owner=33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=orchestrator_answer note=Planner_audit_2026-12-13:_33.6_follow-up_after_Epic_32_merges_(ApproveTest_held),_with_the_E-146_sentence_and_Epic_12_retro_A-1's_measurement
- 2026-12-14T05:00:28Z status=routed owner=33-9-epic-33-burn-down by=burndown note=chartered_into_the_Epic_33_burn-down
- 2026-12-14T06:58:28Z status=resolved-by:33-9-epic-33-burn-down by=adjudication note=see_spec-33-9_Verification(DW-688)

### DW-689: The 50 in ci/tier3/approve.test.sh (30 to 50 bound) and ci/tier2/settings.test.sh (deadline=50) is a literal tied to Press.Deadline by no check
- source: spec-33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d.md | severity: low | fix-risk: low | footprint: in-story
- evidence: both scripts compare to a literal 50; Press.cls Deadline is 50
- 2026-12-13T09:19:26Z status=open owner=33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=harvest note=two-way door: code review patches it (read the parameter, or a static pin)
- 2026-12-13T09:57:28Z status=resolved-by:33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=adjudication note=QA's_ci/tests/press-deadline-pins.test.sh_pins_the_five_literal_deadlines_to_Press.Deadline_(12_mutations_red;_tier_1_static_job)

### DW-690: Story 33.6's instruments stop at Watch 75 s and Timeline zero + 60 s and print no event log: a check 5 failure whose Approve ends after 75 s, or the Analysis error that would confirm the DW-682 lead, is not in the hosted log
- source: spec-33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d.md | severity: low | fix-risk: low | footprint: in-story
- evidence: ApproveFlowTest.Watch seconds=75 and Timeline end zero+60 (headers and task runs only) are fixed by spec Tasks (b),(c); run 49071062353's decision 15 settled about 86 s after its press
- 2026-12-13T09:39:59Z status=by-design owner=33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=cr note=spec-bound (Tasks b,c); reopen via spec amendment: wider Watch/Timeline window, Ens_Util.Log lines in the window
### DW-691: MinimumDays drops RecomputeAfter's status (src/OcuDocket/Flow/MinimumDays.cls:87): if the recompute fails, a minimum-days change says applied and quotes stale shippable figures; demo visitors can reach it
- source: Epic 16 retro item 1 (Planner audit 2026-12-13) | severity: med | fix-risk: low | footprint: in-epic
- evidence: Flow/MinimumDays.cls:87 Do ..RecomputeAfter(context): status dropped
- 2026-12-13T10:53:40Z status=routed owner=34-1-check-the-recompute-s-status-before-a-minimum-days-change-st by=orchestrator note=Planner_approved_Epic_34
- 2026-12-13T12:50:55Z status=resolved-by:34-1-check-the-recompute-s-status-before-a-minimum-days-change-st by=adjudication note=MinimumDays.Run_keeps_RecomputeAfter_status_and_skips_the_after-read;pinned_by_MinimumDaysTest_TestAChangeWhoseRecomputeFails*_(red-first_observed)

### DW-692: Approve and Confirm drop RecomputeAfter's status (Flow/Approve.cls:104, Flow/Confirm.cls:86): after a failed recompute their moved figures (Changed marks) come from a cube that was not rebuilt
- source: spec-34-1-check-the-recompute-s-status-before-a-minimum-days-change-st.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: seen at Story 34.1 plan: same pattern as DW-691; sentences do not quote the after-read
- 2026-12-13T11:03:12Z status=escalated owner=burndown by=harvest note=outside Epic 34 scope (Planner: nothing joins without the Planner's answer); recommended: route to a release-readiness story, same fix as 34.1 (skip the after-read on a failed recompute)
- 2026-12-13T12:49:30Z occurrence=34-1-check-the-recompute-s-status-before-a-minimum-days-change-st
- 2026-12-13T17:44:38Z status=routed owner=34-4-handle-a-failed-recompute-after-approve-and-confirm-and-guar by=orchestrator note=Planner_ruling_2026-12-13:Epic_34_final_shape;34.4_on_the_core_press_path
- 2026-12-13T19:29:57Z status=resolved-by:34-4-handle-a-failed-recompute-after-approve-and-confirm-and-guar by=adjudication note=Approve.Run+Confirm.Run_keep_RecomputeAfter_status_and_skip_the_after-read(7646a36d);pinned_by_PressRecomputeFailTest_4_tests_red-first;no_public_text_change

### DW-693: After a failed minimum-days recompute the shippable-stock tile serves the cube's last build while its line names the new minimum days, until the next recompute
- source: spec-34-1-check-the-recompute-s-status-before-a-minimum-days-change-st.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: seen at Story 34.1 plan: ShippableStockKpi reads its line from the settings, its figure from the cube
- 2026-12-13T11:03:12Z status=wontfix-accepted owner=34-1-check-the-recompute-s-status-before-a-minimum-days-change-st by=harvest note=reopen_if=a recompute failure is seen on the demo (event log 'The recompute after the command failed') and the tile then shows a figure for the old days

### DW-696: The banners in root.component.html:4-14 stand in no live region, so a banner that appears is not announced
- source: spec-34-2-list-the-notices-inserted-with-their-text-already-in-their-l.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: seen at Story 34.2 plan 1 (listing notices); outside the AC's list (not inserted with text in a role=status host)
- 2026-12-13T13:11:38Z status=escalated owner=burndown by=harvest note=outside Epic 34 scope (Planner: nothing joins); recommended: route to a release-readiness or Epic 30 accessibility pass
- 2026-12-13T17:44:38Z status=routed owner=34-2-list-the-notices-inserted-with-their-text-already-in-their-l by=orchestrator note=Planner_ruling_2026-12-13:root_banners_join_34.2_list;cheap_fixes_only_after_32.6_quiet_input
- 2026-12-13T23:55:12Z status=resolved-by:34-2-list-the-notices-inserted-with-their-text-already-in-their-l by=adjudication note=rows_19-21_root_banners_speak_through_the_frame_region;browser/frame.spec.ts_DW-696_red_on_baseline,10/10_on_steps-on_and_no-steps_stacks

### DW-697: approve-press.ts:166 adds the pack-list link inside a standing live region, so the link's text may be announced with the result
- source: spec-34-2-list-the-notices-inserted-with-their-text-already-in-their-l.md | severity: low | fix-risk: med | footprint: out-of-footprint
- evidence: seen at Story 34.2 plan 1
- 2026-12-13T13:11:38Z status=wontfix-accepted owner=34-2-list-the-notices-inserted-with-their-text-already-in-their-l by=harvest note=reopen_if=a screen-reader check (owner or Epic 30 rehearsal) hears the pack-list link read as part of the Approve result

### DW-698: settings-press.ts:73 reads run.value.data unguarded for a minimum-days change, as DW-683 found for Approve and Confirm: an empty 2xx answer raises a TypeError
- source: spec-34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: seen at Story 34.3 plan 1; the pressAnswer helper 34.3 adds would cover it in two lines
- 2026-12-13T13:18:23Z status=escalated owner=burndown by=harvest note=outside Epic 34 scope (Planner: nothing joins without the Planner's answer); recommended: let the Planner add it to 34.3 or a release-readiness story (two lines, same helper)
- 2026-12-13T14:16:49Z occurrence=34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the
- 2026-12-13T17:44:38Z status=routed owner=34-4-handle-a-failed-recompute-after-approve-and-confirm-and-guar by=orchestrator note=Planner_ruling_2026-12-13:34.4_uses_the_34.3_guard_helper
- 2026-12-13T19:29:58Z status=resolved-by:34-4-handle-a-failed-recompute-after-approve-and-confirm-and-guar by=adjudication note=settings-press.ts_reads_through_pressAnswer(34.3_helper,imported);no-answer_view;settings-panel.spec.ts_4_rows_red-first+gallery_settings.spec.ts_empty_200

### DW-699: Below 600 px the app header is 671 px tall at 320 px (227 at 375): .group does not wrap and body's overflow-wrap: anywhere squeezes the as-of readout to about one character per line
- source: spec-34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the.md | severity: med | fix-risk: med | footprint: in-story
- evidence: A replica of the header (repo tokens, CSS, fonts; headless Chromium) gives 659/215/105/105/65 px plus the 12 px wrapped padding = the 671/227/117/117/65 px measured on the stack at 320/375/600/768/1024; flex-wrap on .group gives about 163 px at 320 and 375 (inference until measured on a stack)
- 2026-12-13T14:16:54Z status=escalated owner=burndown by=cr note=outside 34.3 ACs (height not in scope); Planner call: flex-wrap on .group inside the 37.5rem query, phone widths only
- 2026-12-13T14:18:38Z status=open owner=34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=adjudication note=lead_ruling:taken_into_34.3_rework_1_(the_AC_says_it_wraps)
- 2026-12-13T15:03:41Z status=resolved-by:34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=adjudication note=rework_1:.group_flex-wrap_below_37.5rem;183px_at_320/375;words_check_and_gallery_breakpoint_table

### DW-700: Below 600 px the decision log's scroll-margin-top and two comments still assume a sticky header, leaving a header-height gap above a scrolled-to entry
- source: spec-34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: log-entry.component.css:9-10 and decision-log.component.ts:29 say the entry stands below the sticky header; below 37.5rem the header is static (Story 34.3, U-236)
- 2026-12-13T14:17:02Z status=wontfix-accepted owner=34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=cr note=reopen_if=a pack-list scroll on the decision log is tested or reported below 600 px wide

### DW-701: DESIGN.md L885 (app-header row) says the header stays in place while the page scrolls, with no U-236 exception below about 600 px
- source: spec-34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: Story 34.3 makes the header static below 37.5rem (U-236); EXPERIENCE.md L102 and L361 carry the amendment, DESIGN.md L885 does not; the spec's planning note named L775
- 2026-12-13T14:17:02Z status=routed owner=34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=cr note=lead: planning change (Rule 5 apply-and-report): add the U-236 clause to DESIGN.md L885
- 2026-12-13T14:18:38Z status=resolved-by:34-3-keep-the-header-from-covering-a-phone-s-screen-and-guard-the by=adjudication note=DESIGN.md_L885_amended_with_the_U-236_clause_(lead,Rule_5_apply-and-report)

### DW-704: Second dataset: baskets PROD001-008 and suppliers SUP-0001-0006 carry generated names while the order-short-parts and move-suppliers catalogs word them by id with the supplied dataset's names, so those decisions would name the wrong basket or supplier on the second dataset
- source: spec-21-2-commit-one-generated-dataset-with-its-manifest.md | severity: med | fix-risk: low | footprint: in-footprint
- evidence: ci/catalogs.py dump: order-short-parts.prod001.one, order-short-parts.sup-0001.name (22 keys), move-suppliers supplier keys (6); data/second/products.csv and suppliers.csv name them differently
- 2026-12-13T16:17:58Z status=open owner=21-2-commit-one-generated-dataset-with-its-manifest by=harvest note=same class as U-242 (parts); fix in this story's rework iteration 2
- 2026-12-13T16:49:54Z status=resolved-by:21-2-commit-one-generated-dataset-with-its-manifest by=adjudication note=d1c65278:generator_fixed_supplier_and_basket_names;test_second_dataset.PartNames_dump_test

### DW-705: Second dataset: the supplied part, basket and supplier names sit on seed-chosen basket contents, basket families and part suppliers, so a name and its relations can disagree
- source: spec-21-2-commit-one-generated-dataset-with-its-manifest.md | severity: med | fix-risk: med | footprint: in-story
- evidence: data/second: PROD005 Nutcracker Nut Sampler holds Hot Cocoa Mix, Butter Sugar Cookies and the wrap set; PROD004 Gingerbread House Kit Basket lacks PART005; the cashews (PART011, short today) come from Golden Oven Bakery
- 2026-12-13T17:07:38Z status=by-design owner=21-2-commit-one-generated-dataset-with-its-manifest by=cr note=rulings U-242/U-243: ids and names fixed, every other row generated; reopen only by a ruling on relations
- 2026-12-13T17:47:04Z status=open owner=21-3-install-with-the-second-dataset-by-one-setting by=spec_gate note=reopened_by_Planner_ruling_2026-12-13(answers-2026-12-13b;extends_U-243):keep_supplied_basket_recipes_and_each_parts_suppliers;quantities_within_supplied_range;fix_in_21.3
- 2026-12-13T19:22:32Z status=resolved-by:21-3-install-with-the-second-dataset-by-one-setting by=adjudication note=delivered_in_a15acb98_and_review_patches;pinned_by_story_tests(spec_Verification)

### DW-706: NoClaim (python/tests/test_second_dataset.py) also fails a truthful negated line, for example that the second dataset has no reviewed expected answers
- source: spec-21-2-commit-one-generated-dataset-with-its-manifest.md | severity: low | fix-risk: low | footprint: in-story
- evidence: CLAIM matches the dataset words and checked/reviewed on one line in either order, as the spec's git grep does; a negation matches too
- 2026-12-13T17:07:42Z status=wontfix-accepted owner=21-2-commit-one-generated-dataset-with-its-manifest by=cr note=reopen_if=a true negated line in 21.3's README part or the Bonus Table turns NoClaim red
### DW-695: MoveSuppliersListTest, OrderShortPartsListTest and ShortTodayListTest: AwaitTask still waits on the product's minute task (40 polls 3 s apart, no status check)
- source: spec-33-2-close-the-unfinished-analysis-and-reconcile-flakes-in-tier-2.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: MoveSuppliersListTest.AwaitTask (:205) polls Waits every 3 s, at most TaskPolls=40, and never runs ProductTasks.CheckAnalysis: the DW-600 pattern; no occurrence yet
- 2026-12-13T12:52:29Z status=wontfix-accepted owner=33-2-close-the-unfinished-analysis-and-reconcile-flakes-in-tier-2 by=cr note=reopen_if=a tier 2 RES assert 'does not wait on its workflow task after 40 checks' in one of the three list tests

### DW-702: lu_control judges the positive control against the settled baseline units, not lu_baseline's larger value (the sampler's own session could skew the control's rise test)
- source: spec-33-3-close-the-install-and-python-unit-flakes.md | severity: med | fix-risk: low | footprint: in-story
- evidence: maybe-false, unverified: the control passed every local run (screen 5, dashboards 3); ci/install-tier/license.sh lu_control
- 2026-12-13T14:52:52Z status=open owner=33-3-close-the-install-and-python-unit-flakes by=harvest note=in-story MED (unverified): code review confirms or patches it
- 2026-12-13T15:32:39Z status=wontfix-accepted owner=33-3-close-the-install-and-python-unit-flakes by=cr note=refuted: a larger before only adds false fails; reopen_if=a control FAIL with a new CSP ocdcontrol@ and read=baseline

### DW-703: DataApiTest.TestThreeCallersTakeNoMoreLicenseUnits judges its control by LUConsumed() = before + 1 exactly, a total that holds Grace units expiring on their own clock (DW-170's cause, in the tier 2 sampler)
- source: spec-33-3-close-the-install-and-python-unit-flakes.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: code: DataApiTest.cls:173 exact equality on the total; DW-25 records DataApiTest tier 2 flakes after its control (2.5 review, hosted run 47256506112), method not captured: unverified link
- 2026-12-13T15:32:43Z status=routed owner=burndown by=cr note=tier 2 sampler: judge active units (UserList Type not Grace) and attribute rises to holders, as license.sh now does
- 2026-12-14T05:00:28Z status=routed owner=33-9-epic-33-burn-down by=burndown note=chartered_into_the_Epic_33_burn-down
- 2026-12-14T06:58:28Z status=resolved-by:33-9-epic-33-burn-down by=adjudication note=see_spec-33-9_Verification(DW-703)

### DW-711: CandidateKpiFixture.Unplant / RecomputeTest.Unplant status dropped by callers that use Do, so a failed web-job recycle during an unplant shows only as later 500s
- source: spec-33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s.md | severity: med | fix-risk: low | footprint: in-story
- evidence: deferred by the implement stage; some callers held by Epic 32
- 2026-12-13T18:42:41Z status=open owner=33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=harvest note=in-story MED: code review patches it (callers not held) or routes the held part
- 2026-12-13T19:30:45Z status=routed owner=burndown by=cr note=non-held callers patched in the 33.7 review; held ApproveFlowTest and ApproveTest callers wait for Epic 32's merge
- 2026-12-14T05:00:28Z status=routed owner=33-9-epic-33-burn-down by=burndown note=chartered_into_the_Epic_33_burn-down
- 2026-12-14T06:58:28Z status=resolved-by:33-9-epic-33-burn-down by=adjudication note=see_spec-33-9_Verification(DW-711)

### DW-712: BridgeTest.RecycleWebJobs returns OK when any one registry entry closes, hiding a failure on the active gateway entry
- source: spec-33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s.md | severity: med | fix-risk: low | footprint: in-story
- evidence: unverified; deferred by the implement stage
- 2026-12-13T18:42:41Z status=open owner=33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=harvest note=in-story MED (unverified): code review confirms and patches or refutes
- 2026-12-13T19:30:45Z status=wontfix-theoretical owner=33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=cr note=stack reloaded twice: 3 entries, all 127.0.0.1:52773 (one gateway), each closed ok; real only with a 2nd web gateway

### DW-722: Two ci/dataset.py fetch runs into one host cache at the same moment can remove each other's in-flight load/ .part file (DW-578's mechanism between two fetches), so a python-unit run fails at the dataset fetch
- source: spec-33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: dataset_fetch.fetch rewrites and cleans the shared load/ on every fetch; python-unit.test.sh:23 and held dataset.test.sh:28 both fetch; not observed (300-fetch overlap passed, 33.7 review)
- 2026-12-13T19:30:53Z status=routed owner=burndown by=cr note=needs the ci/dataset.py flock grant (Epic 21 holds it); the exact edit is in the 33.7 spec's Design Notes
- 2026-12-14T05:00:28Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=burndown note=overflow:ci/dataset.py_is_held_by_Epic_21(no_grant);not_observed(300-fetch_overlap_passed);fix_after_Epic_21_merges_or_watch_on_the_release_run
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=flake_watch_closed:release_run_50167149289_green_13/13,first_attempt,no_rerun,no_attempt=2;reopen_if=the_same_test_red_or_attempt=2_on_a_hosted_run

### DW-723: Consumers of Plant and Stage not re-run after WriteFile began recycling web jobs: web/browser/decision-log.spec.ts (install tier --log, stageAgain with a page open) and ci/install-tier/decisions.sh
- source: spec-33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s.md | severity: low | fix-risk: low | footprint: in-story
- evidence: WriteFile and RemoveFile now close every gateway connection; no run of the install tier's --log case or decisions.sh is recorded in 33.7
- 2026-12-13T19:30:53Z status=wontfix-accepted owner=33-7-close-the-python-unit-dataset-cache-flake-and-the-web-job-s by=cr note=reopen_if=the install tier --log case or decisions.sh fails with a 500 or a dropped connection right after a Stage or Plant
### DW-707: Epic 19's guide-route specs (guide-route-clean, -reset, -demo .spec.ts) fail on a hosted runner at guide-route.ts:415: the Approve result notice for stop-buying__all does not appear within the 10 s bound (install-probes job)
- source: hosted run 49128825016 (ci-check/epic32-run-1, f897bd1e) | severity: med | fix-risk: med | footprint: in-epic
- evidence: Epic 19 merged on local gates, so these specs never ran hosted before; approve_press_ms 8323 on this run vs 6852-8302 on Epics 18/27/25/24 runs; install-probes 85.6 min
- 2026-12-13T17:13:10Z status=routed owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=orchestrator note=wall-clock family (a fixed 10 s bound on a hosted Approve); on the feature head since Epic 19's merge; the release run needs install-probes green
- 2026-12-13T17:15:00Z status=routed owner=35-2-find-why-the-guide-route-specs-miss-the-approve-notice-on-a by=owner note=Planner_2026-12-13:moved_from_33.1_to_new_Epic_35(parallel;lane_E);cause_first
- 2026-12-14T00:09:38Z occurrence=26-3-test-the-full-five-decision-list-and-the-monday-journey
- 2026-12-13T19:57:52Z note=measured miss (U-245): stop-buying__all 172-line Approve agree-to-notice at 0.33 CPU, 10 runs on c9b14232: 12460-15436 ms, median 13700.5 (hosted red 6 of 6 at 10 s; 6.9 s at full CPU); owner set a 20 s bound for this Approve (NFR-8 amended), no product speed work
- 2026-12-13T23:58:54Z status=resolved-by:35-2-find-why-the-guide-route-specs-miss-the-approve-notice-on-a by=adjudication note=ecc4907a+review_patches:guide-route.ts approve() asserts approveNoticeMs(uid)=20s for stop-buying__all from agree (U-245),prints guide_route_approve_seconds on red;local 0.33CPU clean 14.0/13.5 reset 14.5/13.5 demo 13.9/13.4 all pass;mutation 20s->10s red at notice;hosted confirmation in Epic 33's hosted run

### DW-708: Epic 19's web/components/guide-part1.spec.ts lines 121, 184, 200 each hit Playwright's 30 s timeout on Linux in static's web.test.sh gallery (522 others passed); static is then cancelled at its 45-minute limit; macOS passes 9/9 in 3.1 s
- source: hosted run 49128825016 (ci-check/epic32-run-1, f897bd1e) | severity: high | fix-risk: med | footprint: in-epic
- evidence: static cancelled at 45.2 min; Linux-only; on the feature head since Epic 19's merge
- 2026-12-13T17:13:10Z status=routed owner=33-3-close-the-install-and-python-unit-flakes by=orchestrator note=fix at its cause (Linux); static's limit stays 45 (Planner 2026-12-13); the release run needs static green
- 2026-12-13T17:15:00Z status=routed owner=35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse by=owner note=Planner_2026-12-13:moved_from_33.3_to_new_Epic_35(parallel;lane_E);cause_first
- 2026-12-15T02:42:05Z status=resolved-by:35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse by=orchestrator note=re-filed:the_12:51:53Z_closure_landed_under_DW-764_after_Epic_26's_union_merge;root-cause_fix_b9e87e5e(merged_b850a1a5);guide_Part_1_specs_green_on_Linux_in_33_run-1_and_run-2

### DW-713: asOf invalid-date message and contract/lots.json text do not name the 1841-01-01 lower bound (a caller sending 1800-06-01 is told 'That is not a date')
- source: spec-21-3-install-with-the-second-dataset-by-one-setting.md | severity: low | fix-risk: low | footprint: in-footprint
- evidence: contract/lots.json and common.error.invalid-date describe only the format
- 2026-12-13T18:43:32Z status=open owner=21-3-install-with-the-second-dataset-by-one-setting by=harvest note=in-story LOW: fix in review if a two-way door, else wontfix-accepted with reopen_if
- 2026-12-13T19:08:17Z occurrence=21-3-install-with-the-second-dataset-by-one-setting
- 2026-12-13T19:08:17Z status=wontfix-accepted owner=21-3-install-with-the-second-dataset-by-one-setting by=cr note=reopen_if=a client reports an unexplained invalid-date for a pre-1841 asOf, or a story edits lots.json/tools.ts/the message

### DW-714: Lots.Answer's 'the call gave no answer' event-log branch has no test (only the bridge-error branch is pinned)
- source: spec-21-3-install-with-the-second-dataset-by-one-setting.md | severity: low | fix-risk: low | footprint: in-footprint
- evidence: LotsTest fraction case pins the bridge-error branch; the no-object branch needs a bridge stub
- 2026-12-13T18:43:32Z status=open owner=21-3-install-with-the-second-dataset-by-one-setting by=harvest note=in-story LOW
- 2026-12-13T19:08:17Z status=wontfix-theoretical owner=21-3-install-with-the-second-dataset-by-one-setting by=cr note=real if Bridge.Call answers OK with no object (instance_answer returning a non-dict); a test needs a bridge stub

### DW-715: ci/install-tier/second.sh carries a local copy of lib.sh's row-count helper (lib.sh is held by Epic 33 and hard-codes data/supplied); unify them once lib.sh is free
- source: spec-21-3-install-with-the-second-dataset-by-one-setting.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Rule 2 copy forced by the hold on ci/install-tier/lib.sh; orchestrator routing 2026-12-13
- 2026-12-13T18:43:32Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=harvest note=routed by the orchestrator to 33.4 to unify with lib.sh
- 2026-12-14T03:10:25Z occurrence=21-5-restore-the-second-dataset-s-reviewed-expected-answers-and-i

### DW-718: README part 12-second-dataset.md does not say OCUDOCKET_DATASET is read at the first install only, or how an installed instance changes to the second dataset
- source: spec-21-3-install-with-the-second-dataset-by-one-setting.md | severity: med | fix-risk: low | footprint: in-story
- evidence: after-start.sh only marks a volume that holds a saved copy ready and Config.Dataset() prefers the recorded value: a reader who installed supplied, then sets .env and reruns ./install.sh, keeps supplied with no message
- 2026-12-13T19:08:07Z status=decision-pending owner=burndown by=cr note=public text (veto): propose 'An installed instance keeps its dataset: docker compose down -v (data lost), then ./install.sh'
- 2026-12-16T03:56:29Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=merge_gate note=veto_U-267:part_12_says_the_dataset_is_read_at_the_first_install_only:'An_installed_instance_keeps_its_dataset:_docker_compose_down_-v_(data_lost),_then_./install.sh'
- 2026-12-16T06:15:46Z status=resolved-by:30-1-write-the-readme-s-whole-entry-parts by=adjudication note=build_2d6473e6+QA+review_(see_spec_30-1);README_gates_pass

### DW-719: The second dataset is installed and checked only with steps 1 2a second-dataset 3 and no Superset: the health view, soft goods and back-test plug-ins never run on data/second
- source: spec-21-3-install-with-the-second-dataset-by-one-setting.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: ci/install-tier/second.sh writes OCUDOCKET_STEPS=1 2a second-dataset 3 and COMPOSE_PROFILES= ; no test runs a plug-in step or Superset over data/second (unverified: a plug-in that assumes the supplied data could answer 5xx there)
- 2026-12-13T19:08:12Z status=escalated owner=burndown by=cr note=settle: install second with the release's step list and Superset on, no call 5xx; the plug-ins are other epics' code
- 2026-12-16T03:56:29Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=merge_gate note=install_the_second_dataset_with_the_release's_step_list_and_Superset_on_in_the_rehearsal;no_call_answers_5xx
- 2026-12-17T00:44:46Z status=wontfix-accepted by=adjudication note=the_demo_and_the_release_run_install_the_supplied_dataset;the_second_dataset_is_installed_and_checked_by_install-probes_--second;reopen_if=a_second-dataset_install_with_the_release_steps_fails

### DW-720: ci/tests/install-tier-cli.test.sh says 'the twenty case files'; its cases list holds 21 (the old 'nineteen' was already one short)
- source: spec-21-3-install-with-the-second-dataset-by-one-setting.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: cases= lists default and 20 case flags; the check itself compares with that list, so only the header comment and the PASS text are wrong; the file is held by Epic 33 beyond the 21.3 grant
- 2026-12-13T19:08:12Z status=wontfix-accepted owner=21-3-install-with-the-second-dataset-by-one-setting by=cr note=reopen_if=Epic 33 releases ci/tests/install-tier-cli.test.sh (then make the count word match its cases list)

### DW-724: The demo host accepts OCUDOCKET_DATASET=second (demo/deploy.sh) but demo/dataset.py refuses a generated manifest ('it has no source') and reads upstream/, so a demo set to the second dataset would fail its daily install
- source: epic-21-retro-2026-12-13.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: demo/dataset.py:109,114; retro R-4
- 2026-12-13T19:36:42Z status=escalated owner=burndown by=retro note=demo files are Epic 18's area: refuse the id in deploy.sh, or branch on dataset_fetch.generated(); for the decision sheet
- 2026-12-14T00:18:33Z occurrence=21-4-epic-21-retro-fixes
- 2026-12-16T03:56:29Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=merge_gate note=refuse_OCUDOCKET_DATASET=second_in_demo/deploy.sh(smallest_change;demo/dataset.py_refuses_a_generated_manifest);before_the_candidate_deploy
- 2026-12-16T06:18:42Z status=routed owner=30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc by=lead note=wanted_before_the_candidate's_demo_deploy;30.13_runs_before_the_candidate
- 2026-12-16T07:25:34Z status=resolved-by:30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc by=adjudication note=build_15dfc175+QA+review(see_spec_30-13)

### DW-725: ci/dataset.py check_generated checks shape and row counts only; the byte pin is test_second_dataset's, hard-coded to data/second
- source: epic-21-retro-2026-12-13.md | severity: med | fix-risk: med | footprint: in-footprint
- evidence: ci/dataset.py:181-199; test_second_dataset.py:25-27; retro R-9
- 2026-12-13T19:36:42Z status=wontfix-accepted owner=21-4-epic-21-retro-fixes by=retro note=reopen_if=a second generated dataset is committed under data/

### DW-726: next_expiring.py reads row['ProductId'] for DW-166's part filter instead of going through stock.py's inventory column owner
- source: epic-21-retro-2026-12-13.md | severity: low | fix-risk: low | footprint: in-footprint
- evidence: python/ocudocket_io/next_expiring.py:77 vs python/ocudocket/engine/stock.py:59; retro R-18
- 2026-12-13T19:36:42Z status=wontfix-accepted owner=21-4-epic-21-retro-fixes by=retro note=reopen_if=the inventory part column changes or a second reader of it appears

### DW-735: README part 12-second-dataset.md writes generated-1 and ../generated-2 into the checkout root, which .gitignore does not list, so a contributor's git add -A would take them
- source: spec-21-4-epic-21-retro-fixes.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: docs/readme/12-second-dataset.md:36,46 write generated-2 and generated-1 at the repository root; .gitignore (held) lists neither
- 2026-12-14T00:18:33Z status=wontfix-accepted owner=21-4-epic-21-retro-fixes by=cr note=reopen_if=a generated-1 or generated-2 folder appears in a commit or a release tree, or .gitignore is edited by an Epic 21 story

### DW-740: After the Epic 26 merge the second dataset's review sheet needs a GROUPS entry for chase-overdue-shipments (7 figures, all 0 or empty on data/second) before second_expected sheet runs, plus PINS and FigureSkipTest's file names
- source: spec-21-5-restore-the-second-dataset-s-reviewed-expected-answers-and-its-figure-comparison.md | severity: med | fix-risk: low | footprint: in-story
- evidence: trial merge tree (git merge-tree HEAD origin/OCD-epic26): files adds chase-overdue-shipments.json, the 10 files stay byte-identical, compare 205/205; sheet raises 'no rule group takes chase-overdue-shipments/listed.shipments'
- 2026-12-14T03:10:25Z status=routed owner=burndown by=cr note=lead's regeneration after Epic 26: GROUPS entry with spot rows for an all-zero owner, PINS, FigureSkipTest names, sheet
- 2026-12-14T03:23:29Z owner=21-6-epic-21-burn-down-the-second-dataset-s-expected-answers-afte by=burndown note=chartered_into_Story_21.6(waits_for_epic-26_merge;orchestrator_option_A)
- 2026-12-14T20:33:27Z status=resolved-by:21-6-epic-21-burn-down-the-second-dataset-s-expected-answers-afte by=adjudication note=a97294a7+review_patches: chase-overdue-shipments.json (7 figures), PINS line, FigureSkipTest 11 names, DELTA_GROUPS entry and the delta sheet; compare 205/205; --second case rc=0 (205 lines, agree PASS)
### DW-727: web/src/app/log/pack-list.component.css comment says the seven columns need 47 rem; measured about 97 rem (Story 33.5)
- source: spec-33-5-measure-the-pack-list-in-the-real-log.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: comment only; web/src is product code outside Story 33.5's brief
- 2026-12-13T20:34:38Z status=wontfix-accepted owner=33-5-measure-the-pack-list-in-the-real-log by=harvest note=reopen_if=web/src/app/log/pack-list.component.css is next edited and still says 47 rem (one-line comment fix then)

### DW-728: ci/install-tier/log.sh: Story 33.5's header clause (1c246b98) and Story 26.3's header rewrite (OCD-epic26 8cefd29b) change the same comment lines; the file is now held by epic26
- source: spec-33-5-measure-the-pack-list-in-the-real-log.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: git merge-file of log.sh (base 45e97c26, ours f577d40d, theirs OCD-epic26): 1 conflict, header comment lines 22-30, PASS-line hunk clean; held-files.txt lists it for epic26 since 15:06, after the 12:34 commit
- 2026-12-13T23:21:00Z status=escalated owner=burndown by=cr note=merge: keep 26.3's header, insert 33.5's clause after 'no control, link or other entry;'
- 2026-12-15T21:29:56Z status=resolved-by:33-5-measure-the-pack-list-in-the-real-log by=merge_gate note=closed:Epic_26_merge_kept_both_header_sentences(26.3's_and_33.5's_clause)

### DW-729: ci/install-tier/log.sh pack-list wording: 'the served heading before each value' (the first cell's label is hidden), light mode unstated, the run comment at line 101 names only 1024
- source: spec-33-5-measure-the-pack-list-in-the-real-log.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: log.sh:25 says 'the served heading before each value'; the 1280/1440 test is light only; log.sh:101-102 says the list is opened at 1024 x 768 in light and dark, with no print or 1280/1440 check
- 2026-12-13T23:21:05Z status=wontfix-accepted owner=33-5-measure-the-pack-list-in-the-real-log by=cr note=reopen_if=log.sh is next edited (the DW-728 merge) and still says 'the served heading before each value'

### DW-736: ci.yml tier2 matrix reports its check as tier2 (1) and tier2 (2); a required status check named tier2 would never be reported
- source: spec-33-4-split-tier-2-and-re-base-the-ci-time-limits.md | severity: med | fix-risk: low | footprint: in-footprint
- evidence: implement stage deferred item; read-only GET repos/.../branches/main/protection answers 403 'Upgrade to GitHub Pro or make this repository public to enable this feature' (private repo on a free plan: no branch protection, so no required check exists)
- 2026-12-14T01:24:26Z status=wontfix-theoretical owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=harvest note=reopen_if=the repository gains branch protection with a required check named tier2 (after it goes public)

### DW-737: ci.yml static job: the 31.6-minute basis without the moved static-checks.test.sh rests on an estimated 1.3-1.8 min tail (run 49128825016 was cancelled 627 s into web.test.sh)
- source: spec-33-4-split-tier-2-and-re-base-the-ci-time-limits.md | severity: med | fix-risk: low | footprint: in-footprint
- evidence: hosted time of the rest of web.test.sh, the MCP tests and the YAML parse never observed; settle on ci-check/epic33-run-1: static must stay under 40.5 min
- 2026-12-14T02:33:53Z status=routed owner=burndown by=harvest note=settle_at=epic33_hosted_run(ci-check/epic33-run-1)
- 2026-12-14T05:00:28Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=burndown note=overflow:settle_on_the_first_hosted_run_of_the_split(ci-check/epic33-run-1;Epic_33_appends_its_static_minutes);the_release_run_confirms_static_under_40.5_min
- 2026-12-14T09:36:29Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=owner note=Planner_ruling_2026-12-14:hosted_run_49233777049_static_job_23.9_min_against_the_31.6_min_basis_(under_40.5)

### DW-738: ci/linux-static.sh header still says only the demo files run outside its default tier1 step; ci/tests/static-checks.test.sh (moved to the static-checks job by Story 33.4) now runs there only with --tests
- source: spec-33-4-split-tier-2-and-re-base-the-ci-time-limits.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci/linux-static.sh:21-23 names the demo files only; its default tier1 step follows ci/tier1-files.sh static, which no longer lists static-checks.test.sh; the file is held by Epic 35
- 2026-12-14T03:09:50Z status=wontfix-accepted owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=cr note=reopen_if=a local Linux run of the static job is taken as proof that static-checks.test.sh passed, or Epic 35 next edits ci/linux-static.sh's header

### DW-739: ShippingRuleTest.TestClearDecisionGoesQuietWithTheMinuteTaskHeld repeats about 25 lines of TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis's set-up (hold the minute task, recompute, reconcile until the issue, wait until analyzed)
- source: spec-33-4-split-tier-2-and-re-base-the-ci-time-limits.md | severity: low | fix-risk: med | footprint: in-story
- evidence: src/OcuDocket/Test/Api/ShippingRuleTest.cls:319-345 against :277-301; the spec's 'built like :277' is the stated reason (Rule 2: weak reason, LOW); extracting a helper changes both tests (over 15 lines, a stack run)
- 2026-12-14T03:09:50Z status=wontfix-accepted owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=cr note=reopen_if=a third test in ShippingRuleTest or a sibling repeats the hold-recompute-reconcile-wait sequence

### DW-749: Planning text for Story 33.5's measured pack-list layout and the Lots dataset name still to apply in files held by Epic 34: DESIGN.md lines 836 and 1047 (pack-list rows), EXPERIENCE.md:745 and mockup key-task-checks.html lines 247, 307, 317 (Candy Canes (12 ct))
- source: spec-33-5-measure-the-pack-list-in-the-real-log.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: spec-33-5 Design Notes 'Needs planning change' (DESIGN.md, EXPERIENCE.md, mockup held by epic34 at 33.5's plan); epics.md items already applied in ddbd46f2
- 2026-12-14T05:00:29Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=burndown note=apply_after_Epic_34_merges;text_in_spec-33-5_Design_Notes
- 2026-12-18T01:35:52Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=lead_applied_spec-33-5_planning_text:DESIGN.md_pack-list_row+measured_row,EXPERIENCE.md_Task_2_request,mockup_key-task-checks.html(2_requests,row_name)_Candy_Canes_(12_ct)
### DW-731: Story 26.3 and Epic 33 both edit ci/install-tier/log.sh: the doc header sentence ending log_seconds= conflicts as text at the second merge; the file is now held
- source: spec-26-3-test-the-full-five-decision-list-and-the-monday-journey.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: 26.3 commit 8cefd29b (2026-12-13 12:29) adds the full-plan block and rewrites header lines 24-26; OCD-epic33 1c246b98 (Story 33.5, 12:34) rewrites the same sentence; held-files.txt (15:05) lists log.sh
- 2026-12-14T00:09:38Z status=escalated owner=burndown by=cr note=orchestrator: grant the 26.3 edit already made; keep both header sentences at the second merge
- 2026-12-14T19:02:35Z status=by-design by=merge_gate note=Planner(delegate)_2026-12-14:GRANT_26.3's_committed_log.sh_edit;keep_both_header_sentences_at_the_second_merge(Epic_33)

### DW-732: ci/install-tier/log.sh starts the full-plan stack without checking that the decision log stack is gone; a failed down leaves two stacks and the trap names only the second
- source: spec-26-3-test-the-full-five-decision-list-and-the-monday-journey.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: log_cleanup discards the down status (log.sh:47) and the block runs up at once (log.sh:121-125); the sibling settings.sh:92-94 counts the projects left with ci/stack.sh ls and prints PASS or FAIL for the removal
- 2026-12-14T00:09:38Z status=escalated owner=burndown by=cr note=held file: add the settings.sh-style removal check after log_cleanup, and skip the block unless 0 projects are left
- 2026-12-14T19:02:35Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=merge_gate note=Planner:no_remaining_Epic_33_story_edits_log.sh(33.11_is_MinimumDaysTest)->30.3
- 2026-12-17T03:56:11Z status=routed owner=30-20-give-the-install-s-waits-a-measured-basis-before-the-release by=adjudication note=orchestrator_ruling_2026-12-17:group_A_split_into_Story_30.20;DW-n_bullet_in_its_block
- 2026-12-17T05:45:42Z status=resolved-by:30-20-give-the-install-s-waits-a-measured-basis-before-the-release by=adjudication note=log.sh_counts_the_log_stack's_projects_after_cleanup_and_starts_full-plan_only_at_zero;tested_with_a_stub_ci/stack.sh_(red_on_the_old_log.sh)

### DW-733: web/browser/decision-log.spec.ts:306,344 pin the by-line "Channel: Sam's screen." word for word, which is not Fixed wording (AD-22)
- source: spec-26-3-test-the-full-five-decision-list-and-the-monday-journey.md | severity: high | fix-risk: low | footprint: out-of-footprint
- evidence: Not in UX-DR154 and not marked Fixed in EXPERIENCE.md:575; AD-22 allows a word-for-word pin only for Fixed wording; Story 26.3 review fixed the same pin in full-plan.spec.ts by rendering log.by.screen from the catalog
- 2026-12-14T00:09:38Z status=routed owner=burndown by=cr note=compare with the catalog log.by.screen filled with the full name, as full-plan.spec.ts now does
- 2026-12-14T08:42:45Z owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=burndown note=overflow:one_story-closable_entry(below_cap,no_repeat_occurrences);the_browser_specs'_next_owner_in_the_release_epic;fix=compare_the_by-line_with_the_catalog_log.by.screen_filled_with_the_full_name_as_full-plan.spec.ts_does
- 2026-12-17T00:45:05Z status=wontfix-accepted by=adjudication note=test-only:the_spec_pins_the_by-line_word_for_word;a_by-line_change_turns_it_red_loudly;reopen_if=the_by-line_text_changes

### DW-734: full-plan.spec.ts confirmJob near-copies guide-route-used.spec.ts confirm (Rule 2); the stated reason is weak
- source: spec-26-3-test-the-full-five-decision-list-and-the-monday-journey.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: confirmJob repeats about 20 of the 35 lines of confirm (guide-route-used.spec.ts:73-108); spec Decided in-stage 6 names the held settings.sh, which runs that spec, as the reason not to move it
- 2026-12-14T00:09:39Z status=wontfix-accepted owner=26-3-test-the-full-five-decision-list-and-the-monday-journey by=cr note=reopen_if=a third Confirm-from-the-strip helper is written, or guide-route-used.spec.ts is next edited

### DW-741: MoveSuppliersPlanTest.TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier fails at the cube assert (line 731) on a fresh stack at the base revision; inherited from the feature head since about 2026-12-14T00:00Z, date dependence suspected
- source: spec-26-4-test-the-step-3-decisions-across-each-other-s-approvals.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: 26.4 implement: fresh stack s264 at reload --ref HEAD, 15 of 16 pass; orchestrator veto U-249 names the same red on the feature head
- 2026-12-14T03:46:35Z status=routed owner=33-1-take-the-wall-clock-fragility-out-of-the-timed-tests by=harvest note=inherited; routed to Epic 33 by the orchestrator (U-249); Epic 26 does not diagnose or patch it
- 2026-12-14T13:00:38Z occurrence=ci-check/epic26-run-1(run_49276244093,2f926855):hosted_tier2_same_assert
- 2026-12-14T16:28:25Z occurrence=ci-check/epic26-run-2(run_49312083056,359a6557):hosted_tier2_same_assert
- 2026-12-15T19:23:52Z status=resolved-by:33-8-fix-the-delivered-shipment-cube-check-that-turned-red-with-t by=adjudication note=Story_33.8(e06338d4)_reads_only_wall-clock-free_cube_cells;MoveSuppliersPlanTest_green_in_hosted_tier2_runs_49329748866,49472103351_on_Epic_33's_head

### DW-748: ReraiseRace met no close in Story 26.4's A-9 run (300 records, closes_met 0, reraised 0) against Story 32.1's 9 and 9: the race no longer exercises the re-raise, so that measurement says nothing of the recovery
- source: spec-26-4-test-the-step-3-decisions-across-each-other-s-approvals.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: 26.4 stack rr264 (steps 1 2a 3) Run(3,10) x10 = 300 records, every counter 0; 32.1 v321b Run(6,10) x5 = 9 met, 9 raised; same 10 records a round, so 0 in 300 at 32.1's rate is about 1e-4; ReraiseRace doc: closes_met 0 says nothing of the re-raise
- 2026-12-14T04:26:45Z status=escalated owner=burndown by=cr note=decide if A-9 is shown; 32.1's rule for closes_met 0 (run 300 more once) not run; ReraiseTest 17/17 on cr264; home Epic 34
- 2026-12-14T19:02:35Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=merge_gate note=Planner:one_ReraiseRace_measurement_on_30.3's_rehearsal_stack,result_recorded,no_fix_in_this_run;0_closes_again->post-contest_list_with_evidence
- 2026-12-17T00:44:46Z status=wontfix-accepted by=adjudication note=to_the_post-contest_list:ReraiseRace_meets_no_close_(0_closes);the_re-raise_recovery_is_covered_by_ReraiseTest(30.17_#84_read:earlier_analysis_terminated);reopen_if=a_re-raise_leaves_a_decision_unlisted

### DW-763: No tier 2 check catches a class that leaves the change item's job holding Python files no longer on disk (a planted probe removed without a restart); the leak shows only in a hand-picked class order
- source: spec-26-4-test-the-step-3-decisions-across-each-other-s-approvals.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: 26.4 smoke: OrderAndMoveTest without the restart turned ChaseOverdueShipmentsPlanTest red only in the lead's order; ShortTodayChaseTest had the same gap (forced on cr264a); ci/tier.sh order hides it
- 2026-12-14T08:02:45Z status=escalated owner=burndown by=cr note=guard belongs in held ci/tier.sh (per-class change-item bridge call, as DW-510's count) or a shared plant helper
- 2026-12-14T19:02:35Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=merge_gate note=Planner:30.5_edits_ci/tier.sh_under_Epic_33_A-2;if_it_does_not_fit->post-contest_list
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=guard_needs_ci/tier.sh_per-class_bridge_call;not_in_the_release;reopen_if=a_tier2_red_that_depends_on_class_order_after_a_planted_probe

### DW-764: A short today Approve after the chase job's Confirm re-marks already chased shipments: it overwrites the chased instant and its option and result count them as newly chased (Epic 23 retro A-4, second half, never decided)
- source: epic-26-retro-2026-12-14.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: short_today.py:240-243,249,360-362 (_overdue has no chased check; plan sets ocuChasedTime=@now on each); every test runs only the short-today-first order (full-plan.spec.ts:486-490; chase-overdue-shipments.test.sh:255,313)
- 2026-12-14T08:55:04Z status=decision-pending owner=burndown by=retro note=product call: keep the first instant and leave chased shipments out of short today's plan and count, or rule re-marking intended and pin it; then a tier 1 test on marked tables and one tier 3 step in the chase-first order
- 2026-12-14T12:51:53Z status=resolved-by:35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse by=orchestrator note=root-cause_fix_root_text-rendering(b9e87e5e,merged_b850a1a5);hosted_proof:Epic_33_run_49233777049_static_gallery_incl_guide_Part_1_specs_green_on_Linux
- 2026-12-14T22:45:43Z status=routed owner=30-9-keep-the-first-chased-instant-and-leave-chased-shipments-out by=merge_gate note=Planner_U-254_2026-12-14:keep_the_first_chased_instant,leave_chased_shipments_out_of_short_today's_plan_and_count,never_re-mark(tier_1_on_marked_tables,one_tier_3_step_chase-first)+F-8_casing;supersedes_the_misaddressed_12:51:53Z_resolved-by:35-1_trailer(its_text_is_DW-708's_closure)
- 2026-12-14T23:52:35Z status=resolved-by:30-9-keep-the-first-chased-instant-and-leave-chased-shipments-out by=adjudication note=build_dbbd12b8+review_patches:short_today._to_chase_leaves_chased_out_of_plan,count,chased.*;test_short_today_chased_first(red_first_12);tier3_chase-first_check(red_then_green);expected_unchanged;README_38:22_is_DW-778(30-1)

### DW-721: The held ApproveTest and ConfirmTest TestARecomputeOrAKpiReadThatFailsAfterTheApplyLeavesTheOutcomeApplied still set figuresFail with recomputeFail and label moved [] as 'because a KPI read failed'; since Story 34.4 that second read is skipped, so their figuresFail is dead
- source: spec-34-4-handle-a-failed-recompute-after-approve-and-confirm-and-guar.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ApproveTest.cls:956 and ConfirmTest.cls:582 set both seams; figuresFail fails only the 2nd KPI read, which Approve.Run and Confirm.Run now skip when RecomputeAfter errs; PressRecomputeFailTest's two KpiRead tests pin that branch
- 2026-12-13T19:24:24Z status=wontfix-accepted owner=34-4-handle-a-failed-recompute-after-approve-and-confirm-and-guar by=cr note=reopen_if=a story edits ApproveTest.cls or ConfirmTest.cls while the label 'because a KPI read failed' stands (held by Epic 33)

### DW-742: Story 34.5: closeissue of a waiting analysis answers after about 5 s, so the re-raise recovery's close phase is not charged to the 5 s run budget; worst case with a recovery about 80 s, not 35 s
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: med | fix-risk: med | footprint: in-story
- evidence: EndLeft measured 5.07 s on stack e345; charging it failed all 17 old ReraiseTest tests; spine row Reconcile bounds: re-raise recovery states 80 s
- 2026-12-14T04:13:41Z status=by-design owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=harvest note=unattended_ruling_veto_U-250(reversal=fix_story_with_a_bounded_close_allowance)

### DW-743: Story 34.5: R-3 reads a re-raise warning (Raised>0), not TriesOf>0, because Tier3 FailTest pins a listed record with a later product-run analysis as open at 300 s
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Tier3.Flow.FailTest TestAListedWarningNeverFailsForItsAge
- 2026-12-14T04:13:41Z status=by-design owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=harvest note=lead_accepts:TriesOf_counts_any_later_analysis;the_reconcile's_own_warning_is_the_re-raise_signal(AD-7_A-6_bullet)

### DW-744: Story 34.5: ReraiseRace.Run(2,10) and Run(6,10) met no close (closes_met=0), so the race line shows nothing of a re-raise race
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: low | fix-risk: low | footprint: in-story
- evidence: records=20/60 closes_met=0 failed_product=0 two_open_issues=0
- 2026-12-14T04:13:41Z status=wontfix-accepted owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=harvest note=reopen_if=a_ReraiseRace_run_with_closes_met>0_reports_failed_product>0_or_two_open_issues>0

### DW-745: Story 34.5: a recovery that starts late in a run fails with the cause product when its later calls outlast the budget left
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: low | fix-risk: low | footprint: in-story
- evidence: spec Design Notes accepted it as rare
- 2026-12-14T04:13:41Z status=by-design owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=harvest note=U-240:no_resumable_recovery;stopped=failed

### DW-746: Story 34.5 review: FailDue stays 1 for a listed raised-again record that a fresh press holds back (IsFailing says 0), so the timer queues a reconcile every tick for up to PressHold
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Reconcile.FailDue checks Raised(issue)>0 only, IsFailing also checks Pressed
- 2026-12-14T04:13:41Z status=open owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=harvest note=two-way_door:add_not_Pressed_to_FailDue_with_a_test(code_review)
- 2026-12-14T05:40:07Z status=resolved-by:34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=adjudication note=FailDue_applies_the_Pressed_guard;ReraiseTest_(b)_FailDue_assert_red_first(code_review)

### DW-747: Story 34.5 review: no direct test for FailDue=0 on a listed record no re-raise warning names, NamedPress latest over two presses, Store.Press.Pending pressedAt, or the Reraise read-back gate
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: low | fix-risk: low | footprint: in-story
- evidence: mutations (latest as earliest, FailDue Raised made 1, read-back gate removed) leave the added tests green
- 2026-12-14T04:13:41Z status=open owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=harvest note=two-way_door_tests(code_review)
- 2026-12-14T05:40:07Z status=resolved-by:34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=adjudication note=QA_tests:FailDue=0(ReraiseTest),NamedPress_latest(AnalysisTest,reordered_by_review),Pending_pressedAt(PressTest),Reraise_read-back_gate(ReraiseTest+ReraiseIssuesProbe);each_red_under_its_mutation

### DW-750: Story 34.5 review: the spine row Reconcile bounds: re-raise recovery (and DW-742) sums the worst case as 5 + 5 + 35 + 5 + 30 = 80 s, counting the run's 5 s budget three times; the code bounds it at about 5 + 35 + 30 = 70 s plus step 7's close
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: EndLeft gets Left(started) and Reraise gets Left(started) + waited (Reconcile.Recover), so the time before the recovery and both status writes share one budget; the Reconcile class doc already says Budget + one call + the close and its wait + step 7. 80 s is a safe upper bound.
- 2026-12-14T05:13:50Z status=wontfix-accepted owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=cr note=reopen_if=the spine row is next edited or a gate relies on the 80 s figure; needs planning change (lead): restate the sum as about 70 s
- 2026-12-14T05:40:07Z status=resolved-by:34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=adjudication note=lead_restated_the_spine_row_sum:5+35+30=70s_basis_written,stated_as_at_most_80s(U-250_condition_1)

### DW-757: No test shows that a press reaching its deadline while queued behind a long change-item run (a reconcile with a recovery, up to 80 s under a product hang) answers no-outcome and changes nothing; ChangesTest TestAPressWithNoOutcomeByItsDeadlineAnswersNoOutcomeAndMayStillApply shows a queued command may still apply after its no-outcome answer
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: U-250 condition 2 (owner's delegate, 2026-12-14); Flow/Action.cls, Flow/Press.cls and ApproveTest are held by Epic 33 (Story 33.6 handles the queued Approve's late answer)
- 2026-12-14T05:39:46Z status=routed owner=33-6-find-the-queued-approve-s-late-answer-and-make-room-in-the-d by=harvest note=U-250_condition_2:for_Epic_33's_burn-down(or_33.6);pin_with_a_demonstrated_mutation(Rule_19)
- 2026-12-15T19:23:52Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=burndown note=Epic_33_burn-down_overflow:new_test_work,no_new_scope_in_fix-forward_33.13(Planner);Action.cls/Press.cls/ApproveTest_free_after_Epic_33_merges
- 2026-12-15T21:41:08Z status=routed owner=30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t by=lead note=same_mechanism_as_DW-682(queued_press_at_its_deadline);moved_from_30-5
- 2026-12-16T02:49:30Z status=routed owner=30-14-show-a-press-with-no-known-outcome-as-not-known-yet-then-its by=adjudication note=server_half_resolved_by_30.12_check_6(503_no-outcome_then_late_apply,press_record_applied);residual:the_screen_shows_the_late_apply_as_applied,never_failed
- 2026-12-16T04:59:18Z status=resolved-by:30-14-show-a-press-with-no-known-outcome-as-not-known-yet-then-its by=adjudication note=build_cdfa7a37+review:a_503_no-outcome_shows_Not_known_yet,then_the_true_result_after_the_settle;browser_no-outcome.spec.ts_on_a_real_late_apply(no_outcome_50.1s,late_apply_71.7s);server_half_by_30.12_check_6

### DW-758: After the contest: give the re-raise recovery's close phase (closeissue plus its EndedWithin wait) a measured budget of its own, so a product hang keeps a run with a recovery under the 80 s worst case (veto U-250)
- source: spec-34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re.md | severity: low | fix-risk: med | footprint: in-story
- evidence: closeissue of a waiting analysis measured 5.07 s (E-46); the close phase is outside the 5 s run budget by veto U-250; worst case 70 s, stated as at most 80 s
- 2026-12-14T05:39:46Z status=decision-pending owner=burndown by=harvest note=U-250_condition_3:after_the_contest,not_now;owner_decides_whether_to_schedule_it
- 2026-12-14T07:14:14Z status=wontfix-accepted by=owner note=post-contest_list(U-251;U-250_condition_3);reopen_if=the_owner_takes_it_up_after_the_contest

### DW-759: Epic 32 retro A-10 R-6: DecisionPlanCase.EndAnalysis can race the reconciler's timer (a re-raise between its ClosedUnderAnalysis check and EndLeft fails the teardown's ended wait)
- source: epic-32-retro-2026-12-13.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: retro R-6 (src/OcuDocket/Test/Flow/DecisionPlanCase.cls EndAnalysis); test-only flake source, not a product defect; outside Story 34.5's ACs (R-1..R-4)
- 2026-12-14T05:56:37Z status=wontfix-accepted owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=burndown note=reopen_if=a_tier2_teardown_fails_in_DecisionPlanCase.EndAnalysis's_ended_wait_after_a_timer_re-raise

### DW-760: Epic 32 retro A-10 R-7: ^OcuDocket.Test("gone") is set and killed only inside DecisionPlanCase.ApproveGone; a test job halted between the two leaves later test-only Approves rechecking zz-gone
- source: epic-32-retro-2026-12-13.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: retro R-7 (src/OcuDocket/Test/Flow/DecisionPlanCase.cls ApproveGone); test-only; outside Story 34.5's ACs (R-1..R-4)
- 2026-12-14T05:56:37Z status=wontfix-accepted owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=burndown note=reopen_if=a_test-only_Approve_on_a_stack_rechecks_zz-gone_outside_ApproveGone
- 2026-12-13T18:49:08Z status=resolved-by:35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse by=adjudication note=root text-rendering:geometricPrecision in web/src/styles/base.css (cause: Linux Chromium whole-pixel glyph widths); guide-part1.spec.ts 9/9+guard on Linux container 5/5 and macOS 5/5; whole gallery 525/525 Linux 5.3 min; build d7a500e1 + review patches
- 2026-12-14T13:02:24Z status=routed owner=burndown by=owner note=decided(U-254,Contest_Planner):keep_the_first_chased_instant_and_leave_already-chased_shipments_out_of_short_today's_plan_and_count;work_goes_to_a_30.x_story_after_Epic_26_merges(orchestrator_routes),not_a_new_26_story;F-8_casing_to_the_same_30.x_wording_story
- 2026-12-15T19:23:52Z status=wontfix-accepted owner=34-5-bound-the-re-raise-recovery-and-its-pending-press-epic-32-re by=burndown note=re-asserts_34.5's_2026-12-14T05:56:37Z_wontfix-accepted;the_2026-12-14T13:02:24Z_trailer_(U-254_chased_instant)_reads_as_misapplied_to_this_entry;flagged_in_Epic_33's_contract
- 2026-12-15T21:29:56Z status=wontfix-accepted owner=burndown by=merge_gate note=confirms_the_runner's_re-record_of_34.5's_wontfix-accepted;the_2026-12-14T13:02:24Z_U-254_chase_trailer_was_misaddressed(it_belongs_to_DW-764)

### DW-709: The root text-rendering: geometricPrecision changes how every text is drawn, not only its width: macOS Chromium draws it lighter, Linux loses hinting
- source: spec-35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse.md | severity: med | fix-risk: med | footprint: in-story
- evidence: macOS headless shell 159 arm64, bundled Inter 12-18 px at 1x and 2x: widths equal with and without the rule, ink 0.866-0.896 of auto (10-13% lighter); Chromium turns hinting off with geometricPrecision; Linux desktop and Windows not measured; Firefox treats it as optimizeLegibility
- 2026-12-13T18:36:11Z status=decision-pending owner=burndown by=cr note=recommend keep (the look of -webkit-font-smoothing: antialiased); the other way is a Linux-only class set by script
- 2026-12-14T05:15:20Z status=by-design by=merge_gate note=Planner(delegate)_2026-12-14:keep_the_root_rule(measured_fix_for_DW-708);condition:Epic_33's_hosted_run_reports_each_Linux_screen_spec_Epic_35_touched_pass/fail;a_text-rendering_fail_reopens_DW-709_as_a_release_blocker

### DW-710: run_gallery in ci/linux-static.sh repeats run_spec's repeat loop, run lines and exit check instead of sharing them
- source: spec-35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse.md | severity: low | fix-risk: med | footprint: in-story
- evidence: ci/linux-static.sh run_spec and run_gallery: the locals, the seq loop, run i PASS/FAIL, runs=N passed=P and the exit test exist twice (a second exits-0 mutant was needed)
- 2026-12-13T18:36:11Z status=wontfix-accepted owner=35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse by=cr note=reopen_if=a third repeat mode is added to ci/linux-static.sh, or one mode's run report changes without the other

### DW-716: Native form controls keep Chromium's own text-rendering: auto, so their text keeps Linux's hinted metrics; giving them the root's rule moves the decision rows on Linux away from macOS
- source: spec-35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse.md | severity: med | fix-risk: high | footprint: in-story
- evidence: Chromium 159's own sheet sets text-rendering:auto on input, textarea, select and button (computed auto under the root rule); with :where(button, input, select, textarea) { text-rendering: inherit } the Linux container's gallery has 8 decision-list.spec.ts reds (row heights 92/121, fullPlan first row ends at 614 against 561-612) while macOS passes 54/54
- 2026-12-13T18:46:46Z status=escalated owner=burndown by=cr note=no AC breaks today; measure the Linux vertical metrics in controls before any rule; decision rows are Epic 11/12's
- 2026-12-14T05:15:20Z status=wontfix-accepted by=merge_gate note=Planner(delegate)_2026-12-14:reopen_if=a_form-control_label_is_clipped_or_wraps_on_Linux_in_a_hosted_screen_spec

### DW-717: static job: with DW-708's three reds fixed, run 49128825016's static would still have ended near 46.5-47 min against its 45-minute limit (inference from the hosted step timestamps); static-checks.test.sh 15.4 min (12.1, 14.1 before), python-unit 7.6 min
- source: spec-35-1-find-why-the-guide-s-part-1-specs-time-out-in-a-linux-browse.md | severity: high | fix-risk: med | footprint: out-of-footprint
- evidence: run 49128825016: static cancelled at 45.2 min inside web.test.sh with ~2.7 min of steps left; the three DW-708 reds cost ~60 s; earlier green static jobs 36.9, 37.9, 44.3 min; ci.yml held by Epic 33, ci/static-checks.sh by Epic 21
- 2026-12-13T18:50:50Z status=routed owner=33-4-split-tier-2-and-re-base-the-ci-time-limits by=harvest note=cross-epic: for Epic 33's CI time-limit re-base (static limit stays 45 by the Planner; a job split or a cause in static-checks.test.sh's growth); Epic 35 changes nothing in ci.yml; reported in Epic 35's contract
- 2026-12-14T10:53:46Z occurrence=epic-34(ci-check/epic34-run-1_run_49254690690_static_cancelled_at_45_min_inside_web.test.sh;no_FAIL_line;every_earlier_step_passed)
- 2026-12-15T19:23:52Z status=resolved-by:33-4-split-tier-2-and-re-base-the-ci-time-limits by=adjudication note=static-checks_moved_to_its_own_job(33.4);hosted_static_23.9(run-1),31.9(run-2),24.5(run-3)_min_against_45

### DW-730: guide-route-bound.spec.ts test 2 pins approve()'s notice wait (AC 3, AC 4) by its source text, not by running it
- source: spec-35-2-find-why-the-guide-route-specs-miss-the-approve-notice-on-a.md | severity: low | fix-risk: med | footprint: in-story
- evidence: exact strings and a whitespace-sensitive regex on approve()'s source (guide-route-bound.spec.ts:24-37): red on a harmless rename or rewrap; a looser wait added before the try passes it
- 2026-12-13T23:56:27Z status=wontfix-accepted owner=35-2-find-why-the-guide-route-specs-miss-the-approve-notice-on-a by=cr note=reopen_if=a behavior-preserving edit of approve() turns guide-route-bound red; fix=exported wait helper+setContent test

### DW-751: Before the IPM after-install step passes, Approve answers a generic failure and Confirm/settings answer not-open, whose text (Something changed before your press arrived) gives the wrong reason
- source: spec-30-6-make-the-wording-corrections-in-the-install-superset-mcp-and.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: spec-30-6 Design Notes F1: Flow/Changes.cls:51-52 refuses not-open before SavedCopy.IsReady; the README now says presses wait for the step
- 2026-12-14T05:35:41Z status=escalated owner=burndown by=spec_gate note=product text: for the Epic 30 decision sheet
- 2026-12-14T11:23:01Z status=routed owner=30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=owner note=Contest_Planner(owner's_delegate)_redispatch_2026-12-14:fix_in_Story_30.8(waits_for_Epic_33);distinct_refusal_code_and_text
- 2026-12-15T23:41:54Z status=resolved-by:30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=adjudication note=build_6a04134e+QA+review:not-ready_409_before_record_on_Approve,Confirm,minimum_days(Area.NotReady);change_item_refusal_not-ready;screen_text;MCP_pass-through;NotReadyTest,area_tests_red_first;IPM_end-to-end_check_stays_with_30.2/30.5

### DW-752: On the IPM path a failed put-back stops changes for good, but the banner says A reset starts changes again, and the IPM install has no reset
- source: spec-30-6-make-the-wording-corrections-in-the-install-superset-mcp-and.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: spec-30-6 Design Notes F2: State/changes-stopped banner text vs IPM path (no reset.sh)
- 2026-12-14T05:35:41Z status=escalated owner=burndown by=spec_gate note=product text: for the Epic 30 decision sheet
- 2026-12-14T11:23:01Z status=routed owner=30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true by=owner note=Contest_Planner(owner's_delegate)_redispatch_2026-12-14:fix_in_Story_30.7;IPM_banner_says_what_to_do_instead(install_again_on_a_clean_instance);Docker_keeps_reset_sentence
- 2026-12-14T12:46:26Z status=resolved-by:30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true by=adjudication note=MessageKey(changes-stopped)+no_saved_copy->common.stopped.no-reset;root_banner_picks_shell.banner.stopped-no-reset_when_!savedCopy;Docker_text_unchanged;StoppedTextTest(5)+frame/status-regions_specs+gallery;red-first_observed;IPM-install_check_held_for_30.2/30.5(U-252)

### DW-753: With the weather source set empty (the README's off switch), the live weather tile reads The weather source has not answered yet, for good
- source: spec-30-6-make-the-wording-corrections-in-the-install-superset-mcp-and.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: spec-30-6 Design Notes F4: Weather.cls:29 makes no call with an empty source; the tile text assumes a source that will answer
- 2026-12-14T05:35:41Z status=escalated owner=burndown by=spec_gate note=product text: the README (Story 30.6) now tells jurors how to turn the feed off; for the Epic 30 decision sheet
- 2026-12-14T11:23:01Z status=routed owner=30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true by=owner note=Contest_Planner(owner's_delegate)_redispatch_2026-12-14:fix_in_Story_30.7;empty_source_tile_says_feed_switched_off
- 2026-12-14T12:46:26Z status=resolved-by:30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true by=adjudication note=GET_/v1/humidity_liveOff(optional;contract/humidity.json);tile+task_check_show_-off_keys;HumidityOffTest(2)+tier2_humidity-live-off(6)+unit+gallery;red-first_observed

### DW-754: docs/architecture.md:40 says the demo proxy passes only Sam's screen, the API and the BI dashboards, leaving out the Superset report (AD-24)
- source: spec-30-6-make-the-wording-corrections-in-the-install-superset-mcp-and.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: spec-30-6 Design Notes F5; not one of Story 30.6's eight items (Planner condition 2: wording only, exactly eight items)
- 2026-12-14T05:35:41Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=spec_gate note=docs wording fix in the whole-entry pass
- 2026-12-15T15:31:24Z owner=30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic by=split note=split_ruling_2026-12-15(piece_4):moved_from_30-1;file_clear_of_epics_33_and_21
- 2026-12-15T16:38:34Z status=resolved-by:30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic by=adjudication note=docs/architecture.md:40_adds_'and_the_Superset_report'(demo/caddy/Caddyfile:10-15,AD-24);pinned_by_test_readme_whole_entry_check_(k)

### DW-755: The what-the-data-supports part (Story 30.6) leaves out PRD 1.1's forecast-to-open-sales-orders ratio and the candy-canes-this-week clause: each is an engine figure or date-derived, which Story 33.8 could change
- source: spec-30-6-make-the-wording-corrections-in-the-install-superset-mcp-and.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: spec-30-6 Design Notes Moves to Story 30.1; step-2a-engine need.forecast.baskets / need.open-orders.baskets
- 2026-12-14T05:35:41Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=spec_gate note=split ruling (Planner condition 2): add them behind expected markers in docs/readme/50-what-the-data-supports.md once 33.8 has merged, or leave them out
- 2026-12-15T21:41:08Z status=routed owner=30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc by=lead note=split_ruling_2026-12-15:33.8_merged;add_behind_expected_markers_or_leave_out
- 2026-12-16T07:25:34Z status=wontfix-accepted by=adjudication note=left_out:no_expected_key_carries_the_ratio_or_the_candy-canes_clause;a_hand-worked_figure_breaks_DW-446's_rule;reopen_if=an_expected_key_for_either_is_added

### DW-756: .env.example names no OCUDOCKET_WEATHER_MINUTES line, so the weather interval setting is undocumented
- source: spec-30-6-make-the-wording-corrections-in-the-install-superset-mcp-and.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: spec-30-6 Design Notes F7: Config.cls:20-21 reads it; no .env.example line
- 2026-12-14T05:35:41Z status=wontfix-accepted owner=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=spec_gate note=reopen_if=a README part or the release notes tell a reader to change the weather interval

### DW-761: The Superset dashboard's own text box states the late rule without the no-requested-date case that the README part 15-superset.md now states
- source: spec-30-6-make-the-wording-corrections-in-the-install-superset-mcp-and.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: superset/report/dashboards/Late_supplier_shipments_1.yaml:51 vs the dataset SQL (late_supplier_shipments_1.yaml:17-19) and BI/OnTime.cls:45
- 2026-12-14T06:25:51Z status=wontfix-accepted owner=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=harvest note=reopen_if=a story edits the Superset dashboard files, or the 30.3 rehearsal reads the text box and the README part as disagreeing

### DW-762: The online demo part says a local install has all of the switched-off controls, but an IPM install and a Docker install with COMPOSE_PROFILES= have no Superset
- source: spec-30-6-make-the-wording-corrections-in-the-install-superset-mcp-and.md | severity: low | fix-risk: low | footprint: in-story
- evidence: docs/readme/09-online-demo.md:3 says A local install has all of them; Superset is the compose profile bi (docker-compose.yml, install.sh), and the IPM package installs no Superset
- 2026-12-14T06:52:19Z status=by-design owner=30-6-make-the-wording-corrections-in-the-install-superset-mcp-and by=cr note=owner-fixed U-235 wording (a local install has all of it); the default Docker install has Superset

### DW-765: Other catalog sentences still name a reset on an install with no saved copy (IPM): items.failed.decision-action, items.failed.decision-product, items.failed.job-action, items.failed.job-product (Items.cls, before the next reset) and checks.mark.changed (Checks.cls, since the last reset)
- source: spec-30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 30.7 implement review (blind hunter); predates 30.7; whether each sentence shows on an IPM install is unverified; the same saved-copy signal (SavedCopy.CapturedAt / status capturedAt) would pick an IPM form
- 2026-12-14T12:09:23Z status=escalated owner=burndown by=harvest note=product text beyond the Planner's 30.7 scope (DW-752 named the banner and the refusal only); for the Epic 30 decision sheet; recommended: route to Story 30.8 (IPM text, verified on the same clean IPM install) after checking which sentences an IPM install can show
- 2026-12-14T12:34:13Z occurrence=30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true note=cr: also decision-list.none-left.local, guide-part-one.nothing.local (README says how to reset) on non-demo IPM
- 2026-12-14T22:45:43Z status=routed owner=30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=merge_gate note=Planner_early_ruling_2026-12-14:remaining_IPM_reset_mentions_say_install_again_on_a_clean_instance,or_nothing_about_a_reset
- 2026-12-14T22:45:43Z status=routed owner=30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=split note=split_ruling_2026-12-14(re-dispatch_piece_3):DW-751's_files(contract/codes.json,Ops/AfterInstall.cls)_overlap_OCD-epic33;DW-765,766,767_moved_from_30.8_to_30.10(runs_now)
- 2026-12-15T01:57:44Z status=resolved-by:30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=adjudication note=build_3f73a403+review_patches;red_first;NoResetTextTest,NoResetListTest,NoResetPressTest,StoppedTextTest,FeedsTest(routed_GET),web_unit+gallery(banner_one_line_51px);IPM_end_to_end_check_with_30.5

### DW-766: The IPM changes-stopped banner (shell.banner.stopped-no-reset, Story 30.7 Golden text) wraps to two lines at 1024 px, against the one-line banner rule
- source: spec-30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Measured in the gallery build at 1024x768 (Chromium): Docker banner 51 px (one line), IPM banner 77 px (two); EXPERIENCE.md:636 and DESIGN.md:889 say every banner is one line at 1024 (Contest Planner). Sentences of up to 80 characters measured one line, e.g. An action could not be completed or put back. Install again on a clean instance. (51 px)
- 2026-12-14T12:34:17Z status=decision-pending owner=burndown by=cr note=public-text call (veto window): keep two lines on IPM, or shorten to the measured one-line option; recommended: shorten
- 2026-12-14T22:45:43Z status=routed owner=30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=merge_gate note=Planner_early_ruling_2026-12-14:IPM_banner_one-liner_'An_action_could_not_be_completed_or_put_back._Install_again_on_a_clean_instance.'(refusal_text_may_stay_longer)
- 2026-12-14T22:45:43Z status=routed owner=30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=split note=split_ruling_2026-12-14(re-dispatch_piece_3):DW-751's_files(contract/codes.json,Ops/AfterInstall.cls)_overlap_OCD-epic33;DW-765,766,767_moved_from_30.8_to_30.10(runs_now)
- 2026-12-15T01:57:44Z status=resolved-by:30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=adjudication note=build_3f73a403+review_patches;red_first;NoResetTextTest,NoResetListTest,NoResetPressTest,StoppedTextTest,FeedsTest(routed_GET),web_unit+gallery(banner_one_line_51px);IPM_end_to_end_check_with_30.5

### DW-767: With the weather source set empty, the feed health view's empty line reads No attempt has been made yet. (feeds.line.no-attempt) for good, though the feed makes no call
- source: spec-30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Api/Feeds.cls:85 renders feeds.line.no-attempt while attempts=0; Flow/Weather.cls Due makes no attempt with an empty source; health-view is off in release/steps (0), so the line shows only if the release turns that step on (unverified)
- 2026-12-14T12:34:20Z status=escalated owner=burndown by=cr note=public text beyond the Planner's 30.7 ruling (DW-753 named the tile and task check 3); for the decision sheet
- 2026-12-14T22:45:43Z status=routed owner=30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=merge_gate note=Planner_early_ruling_2026-12-14:empty_weather_source->feed_health_view_says_'The_live_weather_feed_is_switched_off.'(same_words_as_the_tile)
- 2026-12-14T22:45:43Z status=routed owner=30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=split note=split_ruling_2026-12-14(re-dispatch_piece_3):DW-751's_files(contract/codes.json,Ops/AfterInstall.cls)_overlap_OCD-epic33;DW-765,766,767_moved_from_30.8_to_30.10(runs_now)
- 2026-12-15T01:57:44Z status=resolved-by:30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=adjudication note=build_3f73a403+review_patches;red_first;NoResetTextTest,NoResetListTest,NoResetPressTest,StoppedTextTest,FeedsTest(routed_GET),web_unit+gallery(banner_one_line_51px);IPM_end_to_end_check_with_30.5

### DW-768: Planning artifacts describe only the old texts after Story 30.7: EXPERIENCE.md:642 (banner 1 with the reset sentence on every install), EXPERIENCE.md:70 and DESIGN.md:1143 (only the has-not-answered weather line), prd.md:575
- source: spec-30-7-make-the-ipm-banner-and-the-weather-tile-say-what-is-true.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 30.7 ships shell.banner.stopped-no-reset, common.stopped.no-reset and humidity.tile/task.no-live-off; EXPERIENCE.md and prd.md are held for Epic 30 (held-files.txt); web/tools/frame-words.test.mjs reads EXPERIENCE quotes; the spec's Design Notes name only the EXPERIENCE quote
- 2026-12-14T12:34:24Z status=escalated owner=burndown by=cr note=planning amendment for the lead once EXPERIENCE.md and prd.md are no longer held; not a story's code work
- 2026-12-14T22:45:43Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=merge_gate note=Planner_early_ruling_2026-12-14:planning_amendment_of_EXPERIENCE.md,DESIGN.md,PRD_to_the_shipped_texts_after_Epic_33_merges,before_30.5's_release_run;not_done_now
- 2026-12-15T00:18:00Z occurrence=30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v note=also_EXPERIENCE.md:214,642,663,682,702,734,776,1015,1082;DESIGN.md:1031,1081(spec-30-10_Design_Notes)
- 2026-12-15T21:57:48Z occurrence=30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=spec_gate note=also_EXPERIENCE.md:462(the_one_refusal_message)_and_:475-478(the_two_messages_that_serve_every_case)_omit_the_new_not-ready_message(Story_30.8)
- 2026-12-16T03:16:19Z occurrence=30-14-show-a-press-with-no-known-outcome-as-not-known-yet-then-its by=spec_gate note=also_EXPERIENCE.md:683('No_answer'_row_prescribes_the_failure_notice_for_a_503),:269,:479_omit_the_new_'Not_known_yet'_notice(Story_30.14)
- 2026-12-16T05:20:59Z status=resolved-by:30-1-write-the-readme-s-whole-entry-parts by=lead note=planning_amendment_2026-12-16:EXPERIENCE.md(the_switched-off_weather_line,the_not-ready_message,the_not-known-yet_notice,the_IPM_banner_sentence,the_No_answer_row,the_failure-notice_rule),DESIGN.md(task-check_weather_line),prd.md(task_check_3_switched_off);[AMENDED_2026-12-16]_markers;frame-words,contrast,brand,checks,sign-in-words,tier-checks_pass
### DW-770: The spine's Stacks and Test tiers rows do not name ci/stack.sh disk and prune, or ci/tier.sh's removal of a script's leftover stacks and its hosted prune
- source: spec-33-10-fix-the-first-attempt-install-failures-the-epic-s-hosted-run.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Stacks row (ARCHITECTURE-SPINE.md L559) lists up..cut and cut took its own amendment (DW-276); Story 33.10 added disk and prune (ci/seams.txt) and the sweep in ci/tier.sh; no Needs planning change was recorded
- 2026-12-14T15:39:36Z status=routed owner=burndown by=cr note=a planning change for the lead; the replacement text is in the 33.10 code review's closing summary
- 2026-12-14T15:59:31Z status=resolved-by:33-10-fix-the-first-attempt-install-failures-the-epic-s-hosted-run by=adjudication note=spine_rows_Stacks(disk,prune)_and_Test_tiers_and_seams(disk_line,own-stack_cleanup,prune)_amended_by_the_lead_2026-12-14

### DW-771: ci/tests/stack-sh.test.sh is at exactly the 1000-line cap of ci/static-checks.sh, so its next case (the untested prune=failed branch first) needs the file split
- source: spec-33-10-fix-the-first-attempt-install-failures-the-epic-s-hosted-run.md | severity: low | fix-risk: med | footprint: in-story
- evidence: wc -l ci/tests/stack-sh.test.sh = 1000 at 379834dc (925 at the story base); static-checks fails a ci/ script over 1000 lines; the fake docker is inline, so a split shares or copies it
- 2026-12-14T15:39:36Z status=wontfix-accepted owner=33-10-fix-the-first-attempt-install-failures-the-epic-s-hosted-run by=cr note=reopen_if=a change to ci/tests/stack-sh.test.sh takes it past 1000 lines (static-checks red) or ci/stack.sh prune changes

### DW-772: A fresh item start's worst case is about 141 s under director lock contention, above install.sh's 120 s per start (AfterInstall.StartItem: 60 s ChangesWait + one update in flight + the director's 30 s needed-update lock and 10 s active-production lock)
- source: cr:33-10-fix-the-first-attempt-install-failures-the-epic-s-hosted-run | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Story 33.10's code review (inference from the code; the pre-story code had the same exposure); without contention the bound is about 71 s, with it about 141 s; install.sh counts 120 s per start
- 2026-12-14T18:14:17Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=orchestrator note=Planner_ruling_2026-12-14_on_run-2:30.3_measures_fresh_item_starts_under_lock_contention_(worst_of_N)_on_the_rehearsal_and_the_demo_host,_then_fixes_it_or_brings_a_data-based_budget_with_its_basis_before_release;any_start_over_120s_goes_to_the_Planner;does_not_block_33
- 2026-12-17T03:56:11Z status=routed owner=30-20-give-the-install-s-waits-a-measured-basis-before-the-release by=adjudication note=orchestrator_ruling_2026-12-17:group_A_split_into_Story_30.20;DW-n_bullet_in_its_block
- 2026-12-17T05:45:42Z status=resolved-by:30-20-give-the-install-s-waits-a-measured-basis-before-the-release by=adjudication note=per-start_bound_120->280s=2x(ChangesWait_60+UpdateWait_80),sum_3860s,tied_by_install-sh.test.sh;zero-margin_residual_is_DW-835(escalated)

### DW-773: Timing data: stop-buying's time outside the press wait on hosted runners (Epic 33 retro A-1; E-146): 11.164 s on run 2 against 5.760 s on run 1 and about 3.7 s locally
- source: ci:49329748866 | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci-check/epic33-run-2 tier3 stop-buying.test.sh: stop_buying_outside_wait_seconds=11.164, stop_buying_after_wait_seconds=4.133 (PASS); run 1 (49233777049): 5.760 s and 1.810 s; local (Story 33.9): 3.706 s and 1.440 s
- 2026-12-14T18:14:17Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=orchestrator note=Planner_ruling_2026-12-14:watch_item;timing_data_only;if_it_fails_its_limit_on_run-3_it_goes_to_the_Planner_with_no_rerun
- 2026-12-15T07:05:10Z occurrence=ci-check/epic33-run-3 by=lead note=stop_buying_outside_wait_seconds=7.677(run-2_11.164,run-1_5.760);passed
- 2026-12-15T21:03:18Z occurrence=ci-check/epic33-run-4 by=lead note=stop_buying_outside_wait_seconds=17.284,after_wait=7.755(passed)
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=timing_data_kept_in_the_ledger;release_run_2_tier3_green;reopen_if=stop-buying_time_outside_the_press_wait_over_25_s_on_a_hosted_run

### DW-774: flake (hosted only): MinimumDaysTest's cleanup gave up after 40 checks with an OcuShippingRule issue still being analyzed (ShippingRuleCase.ClearKpi), and the tier's DW-510 check found 1 uncompleted analysis (shipping-rule__all) on ci-check/epic33-run-2
- source: ci:49329748866 | severity: med | fix-risk: med | footprint: in-epic
- evidence: hosted run 49329748866 tier2 (2) at bd9d69e9; local part 2 on the same head PASS; Story 33.11 plan: 9/9 local samples pass (0.6 and 0.3 CPU, part-2 order); locally one product status check ends a close-under-running analysis, 40 did not on hosted; state unknown (give-up carried none)
- 2026-12-14T19:18:31Z status=open owner=33-11-fix-the-minimum-days-cleanup-that-left-an-analysis-on-the-ho by=orchestrator note=Planner_ruling_2026-12-14_on_33.11:stays_OPEN_if_run-3_is_green;reopen_if=any_recurrence,including_in_30.5's_release_run(a_red_with_no_waiver);33.11_adds_the_give-up_state(still_analyzing|stuck,master_task_state,issue_status,age,last_change,product-check_error)
- 2026-12-14T19:18:36Z status=open owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=lead note=Planner_condition_4:held_open_past_Epic_33(33.11_adds_diagnostics_only);reopen_if/recurrence_check_in_30.5's_release_run
- 2026-12-17T04:54:12Z occurrence=ci:49971485792(ci-check/epic30-candidate-3,2f5e8f59,tier2_part_2,2026-12-17T04:08:51Z;same_signature:MinimumDaysTest_left_1_uncompleted_analysis_shipping-rule__all)
- 2026-12-17T04:55:13Z status=routed owner=30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead by=adjudication note=orchestrator_ruling_2026-12-17(option_B,no_job_rerun):fix_story_30.21;hosted_proof=the_release_run
- 2026-12-17T11:59:22Z status=resolved-by:30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead by=adjudication note=the_hosted_state(analysis_at_its_task_under_an_issue_the_product_closed)_is_now_ended_by_ClearKpi_before_clearing;red_first_reproduced_the_give-up_signature_locally;a_real_hang_leaves_the_issues_and_names_itself;reopen_if=the_release_run's_tier_2_part_2_shows_an_uncompleted_analysis_or_the_hang_message
### DW-769: approve-press.ts: when the status answers again after a failed press of an option the item no longer offers, the screen reloads the decision and the pressed block leaves, but the failed press is not dropped: no notice, no Try again and no Approve in any block until another action or a page reload
- source: spec-26-3-test-the-full-five-decision-list-and-the-monday-journey.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: 26.3 rework re-review: status released before Try again -> reload within 85 ms, after 10 s no Approve in any block; only Try again clears the press (approve-press.ts, held by Epic 33/34)
- 2026-12-14T14:32:02Z status=wontfix-theoretical owner=26-3-test-the-full-five-decision-list-and-the-monday-journey by=cr note=unreachable on the supplied data: no product action removes an open decision's option and the as-of is set at install only; becomes real if any action or a second dataset can remove an open decision's option; bears on U-256 (a release-first test would meet it)

### DW-778: docs/readme/38-short-today.md:22 says each overdue shipment is marked at the approval's time; after Story 30.9 an already-chased shipment keeps its first instant and is not counted: the README sentence gains that clause (exact words in spec-30-9 Design Notes)
- source: spec-30-9-keep-the-first-chased-instant-and-leave-chased-shipments-out.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: 38-short-today.md is held by OCD-epic33 (Epic 33 changed it); spec-30-9 Design Notes 'Needs README change' holds the new words; expected markers and figures unchanged
- 2026-12-14T22:56:07Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=spec_gate note=lead_ruling:held_file_so_30.9_does_not_edit_it;30.1_writes_it_after_33_merges;keep_test_readme_short_today.py_pinned_phrases
- 2026-12-15T21:41:08Z status=routed owner=30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc by=lead note=split_ruling_2026-12-15:38-short-today.md_free_after_33's_merge
- 2026-12-16T07:25:34Z status=resolved-by:30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc by=adjudication note=build_15dfc175+QA+review(see_spec_30-13)

### DW-780: Short today's Approve answer states the stored record's chased count; after a Confirm whose recompute failed it can count a shipment the live plan no longer marks
- source: spec-30-9-keep-the-first-chased-instant-and-leave-chased-shipments-out.md | severity: low | fix-risk: med | footprint: in-story
- evidence: Approve.cls:84 sentence is Shape.ResultSentence over the stored record while the plan is live (Recheck); short_today.py _option chased is now mark-dependent; Confirm.cls:88, Approve.cls:106 and Feed.cls:79 recompute
- 2026-12-14T23:48:56Z status=wontfix-theoretical owner=30-9-keep-the-first-chased-instant-and-leave-chased-shipments-out by=cr note=reopen_if=a recompute-failed log follows a chase Confirm on a live instance; AD-4: answer is the candidate's stated effect

### DW-783: A failed Approve or Confirm press on an install with no saved copy is not pinned to write the -no-reset failure sentence into the press record (Approve.cls:127, Confirm.cls:111 call Shape.FailureKey; only FailureKey's branch is pinned)
- source: spec-30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-view-say-what-is-true.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: reverting the call to the literal key leaves every test green; ApproveTest/ConfirmTest are held and Docker-only; spec Decided 8
- 2026-12-15T01:01:35Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=harvest note=verify_on_the_IPM_install_check(30.5,or_30.2_if_it_runs_it)_with_DW-751,752,753,765,766,767:a_failed_press_shows_the_no-reset_sentence
- 2026-12-15T01:51:41Z status=resolved-by:30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=cr note=cr patch: ShapeClass seam on Approve/Confirm + NoResetPressTest, red before, green after, mutation red (e3010r)

### DW-785: HumidityOffTest creates no stored storm warning row of its own, so its step switch is seen red only when HumidityTest ran first on the stack; run first on a fresh stack it passes with or without the switch (Rule 19 hermeticity)
- source: spec-30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-view-say-what-is-true.md | severity: med | fix-risk: low | footprint: in-story
- evidence: rework 1 (01ee6aae): red only after HumidityTest left a storm row; pre-existing in Story 30.7's class
- 2026-12-15T02:17:29Z status=open owner=30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=harvest note=for_the_rework_re-review:make_the_class_create_and_remove_the_row_it_needs,or_rule_it
- 2026-12-15T02:37:15Z status=resolved-by:30-10-make-the-remaining-ipm-reset-sentences-and-the-feed-health-v by=cr note=cr2_patch:StepOne/Restore_seeds_the_listed_warning;Steps=0_red_run_first_on_fresh_e3010s(0/2),green_before;both_orders_2/2

### DW-788: Release step: place the IPM Package Deployment and Online Demo Bonus Table rows word for word from the owner-approved snapshot (between Docker Container Usage and Implement an InterSystems Community Idea), resolve their AFTER-release markers, remove both titles from NOT_YET_PLACED in python/tests/test_readme_whole_entry.py, and re-check the TL;DR's demo sentence, the gate (Enter the demo at https://demo.ocudocket.com/ocudocket/) and the tour's demo links that day
- source: spec-30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Snapshot (sha256 dcec1603260e3bcc) section 2 rows IPM Package Deployment and Online Demo, word for word in spec-30-11 frontmatter deferred[0]; docs/readme/05-bonus-table.md
- 2026-12-15T16:12:18Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=harvest note=Story 30.11 AC 1 (owner completed-only rule)
- 2026-12-15T16:32:49Z occurrence=30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic by=cr note=also add both rows to PLACED_ROWS (check b fails otherwise); check the demo serves the release steps (5 kinds)
- 2026-12-18T01:26:57Z occurrence=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=after the orphan release the two rows reach main with NOT_YET_PLACED in one commit; README-only route says so
- 2026-12-20T07:00:12Z note=30.27_placed_both_rows(IPM_Package_Deployment,Online_Demo_from_v1.0.1)+survey+first_article;NOT_YET_PLACED_machinery_removed;release-day_demo-link_recheck_remains_with_30.5 by=adjudication

### DW-789: Tour steps 2-3 and Five minutes as Sam assume stop-buying__all is still open: on the shared demo another visitor may have approved it before the reset, and a second local tour needs ./reset.sh; the rehearsal decides whether a one-line note is wanted (new public text, veto)
- source: spec-30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: docs/readme/02-tour.md steps 2-3; docs/readme/03-five-minutes-as-sam.md; blind-hunter and edge-case-hunter (implement self-review), unverified
- 2026-12-15T16:12:18Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=harvest note=rehearse each tour step on the release candidate
- 2026-12-15T16:32:49Z occurrence=30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic by=cr note=also tour step 4 (newest entry) and Sam step 5 on the shared demo; a clean rehearsal sees neither
- 2026-12-17T00:44:46Z status=routed owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=folded_into_Story_30.19(README/text-only);DW-n_bullet_in_its_block
- 2026-12-17T09:00:54Z status=resolved-by:30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=trimmed_tour_step_2_says_on_the_demo_an_already-approved_decision_is_back_once_the_list_starts_fresh(U-280_approved)

### DW-790: At Epic 21's merge, place the Build Your Own Dataset and Embedded Python Bonus Table rows word for word from the owner-approved snapshot (template order, before Business Intelligence Visualization and after it respectively) and remove both titles from NOT_YET_PLACED in python/tests/test_readme_whole_entry.py
- source: spec-30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Planner ruling 2026-12-15 (N3, N4): both rows wait for 30.1 at Epic 21's merge; docs/readme/05-bonus-table.md; test NOT_YET_PLACED list
- 2026-12-15T16:12:18Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=harvest note=lead handoff from Story 30.11
- 2026-12-15T16:32:49Z occurrence=30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic by=cr note=also add both rows' words to PLACED_ROWS in the test; check (b) fails until it holds them
- 2026-12-16T06:15:46Z status=resolved-by:30-1-write-the-readme-s-whole-entry-parts by=adjudication note=build_2d6473e6+QA+review_(see_spec_30-1);README_gates_pass

### DW-794: Approve's limit sentence says a late-committed write can leave one order or line changed (36-no-undo.md:9, the tour's first lead bullet), but two kinds write other rows
- source: spec-30-11-write-the-readme-s-whole-entry-parts-that-need-neither-epic.md | severity: med | fix-risk: low | footprint: in-story
- evidence: short_today.py:370 sets SupplyShipment rows and shipping_rule.py:229 one OcuSetting row through the same executor; docs/architecture.md:82 says one row. The words are the listing's, kept by the Planner (N2 (a), U-262)
- 2026-12-15T16:32:43Z status=decision-pending owner=burndown by=cr note=Needs Planner decision (U-262 veto item): keep 'one order or line' or say 'one row' in No Undo, the tour and the listing
- 2026-12-15T21:41:08Z status=routed owner=30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc by=owner note=Contest_Planner_ruling_2026-12-15(delegation,epic-30-dw794-u262-u263):option_a_'one_row'_in_36-no-undo.md,the_tour_and_the_listing;39-move-suppliers.md_keeps_'one_order_or_line';close_when_applied
- 2026-12-16T07:25:34Z status=resolved-by:30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc by=adjudication note=build_15dfc175+QA+review(see_spec_30-13)
### DW-775: flake: web/browser/second-dataset.spec.ts:105 (install-tier --second, browser test 2) saw one 500 status in the task checks view; the identical rerun on the same release tree passed; the request that answered 500 is not recorded
- source: spec-21-6-epic-21-burn-down-the-second-dataset-s-expected-answers-after-epic-26.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: Story 21.6 implement: first --second run FAIL browser second-dataset.spec.ts (statuses held one 500), 126 s; rerun rc=0, 205 figure lines, agree PASS, browser PASS, 143 s; candidate root causes DW-598 (GET /v1/kpis 500 on a throwaway stack) and DW-503
- 2026-12-14T20:03:43Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=harvest note=unverified; record which request answers 500 when the browser rehearsal runs the --second case
- 2026-12-17T00:44:47Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=flake_watch:30.5's_release_run_install-probes_--second;one_rerun_rule
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=flake_watch_closed:release_run_50167149289_green_13/13,first_attempt,no_rerun,no_attempt=2;reopen_if=the_same_test_red_or_attempt=2_on_a_hosted_run

### DW-777: order-short-parts text shows the not-built baskets rounded (395 and 350) while the revenue at risk comes from the exact fractional count (394.82 x 69.99 = 27633.55); a reader multiplying 395 x 69.99 gets 27646.05, a 12.50 gap: say about 395 baskets, or show the exact figure (display only; the figures stand)
- source: S-7 review (Contest Planner, 2026-12-14) | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: second dataset order-short-parts: not-built 394.82 shown as 395 at 69.99 = 27633.55; 395 x 69.99 = 27646.05
- 2026-12-14T22:08:40Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=s7_review note=S-7 condition 2 (orchestrator relay 2026-12-14); wording story 30.1 or the later 30.x wording story
- 2026-12-16T06:15:46Z status=resolved-by:30-1-write-the-readme-s-whole-entry-parts by=adjudication note=build_2d6473e6+QA+review_(see_spec_30-1);README_gates_pass

### DW-779: Both approved review sheets tell the reader to regenerate them with their command; under the 21.8 guard a changed sheet is regenerated only after git rm
- source: spec-21-8-keep-both-approved-review-sheets-as-the-owner-approved-them.md | severity: low | fix-risk: high | footprint: in-story
- evidence: review-sheet-second-dataset.md:7 and review-sheet-second-dataset-delta-chase.md:3 say 'regenerate it with that command and never edit it'; write_sheet now raises ValueError for an existing sheet whose bytes differ
- 2026-12-14T23:39:53Z status=by-design owner=21-8-keep-both-approved-review-sheets-as-the-owner-approved-them by=cr note=spec Never: approved sheet bytes are fixed (as E21R-10); the recipe and the refusal message give git rm then rerun

### DW-784: install tier (hosted, default.sh custom stack): the install re-run after the deliberate product-account failure stopped at the load with SC_Data.Carrier (carriers.csv) holding 0 rows against the manifest's 3, so the capture-failure probe saw a load failure instead of a capture failure; the restart then completed
- source: ci-check/epic21-run-1 (run 49426811253, job install) | severity: med | fix-risk: med | footprint: in-epic
- evidence: hosted install job: FAIL capture failure x2 at 00:25:11Z; never seen on 11 earlier hosted runs; local default install tier on the same tree 103/103 PASS twice (the probe passes in 5 s and 2 s); the load path changed in Epic 21: Story 21.4's _publish removes every regular file in load/ that no entry names, including another process's *.part temporary file (hypothesis, unverified)
- 2026-12-15T02:10:41Z status=escalated owner=burndown by=harvest note=for the orchestrator: one rerun of the failed install job to classify flake vs story, or Epic 21 narrows the stale removal to skip *.part files
- 2026-12-15T13:57:13Z note=overlap_check(2026-12-15,lead):not_possible.Installer.cls:95(EnsureUser,fails_for_SuperUser)_before_:99(Dataset.Load)->first_install(default.sh:590)_never_fetches;after-start.sh:70_one_install_session_per_container_start(flag_present->nothing_done,header:3-5);re-run(default.sh:603)=install.sh:361_docker_compose_up_-d_iris_recreates_one_container(.env_changed);Dataset.cls:343_one_Fetch_per_Load;dataset_fetch.py:146,149_own_.part_replaced_before_the_sweep_at:226.The_*.part_hypothesis_is_ruled_out;cause_unexplained.Ruling_D(Planner,2026-12-15T06:52Z):wait_for_Epic_33_merge,integrate_forward,ONE_run-2;-219_or_%Java_Server_did_not_answer=Epic_33_(DW-781);0-row_load_with_no_server_error=Epic_21's(option_B,red_first)
- 2026-12-16T03:55:05Z by=lead note=not_reproduced_on_run-2:ci-check/epic21-run-2_run_49701124408_sha_082f2913(Epic_33_integrated)_result=success;install_job_green(re-run_after_product-account_failure_passed;no_-219,no_server-stop_text);recommended=wontfix-accepted_reopen_if=a_hosted_install_job_shows_the_0-row_Carrier_load_again
- 2026-12-16T03:56:29Z status=wontfix-accepted owner=burndown by=merge_gate note=not_reproduced_on_run-2_49701124408(all_green;Planner_rule_D);overlap_ruled_out;reopen_if_a_hosted_install_job_shows_the_0-row_Carrier_load_again

### DW-787: The S-7 record and the Epic 21 and 30 planning text still give the retired S-7 wording as the public one after U-257
- source: spec-21-7-say-that-the-second-dataset-s-figures-were-checked-now-that.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: epics.md:6525 (21.7 AC) and epic-21-context.md:24 still give the retired phrase; spec-21-5:165 and spec-21-6:178 S-7 record (Public wording allowed) carry no U-257 line; OCD-epic30 epics.md:7347 and epic-30-context.md:30 prescribe it for the Bonus Table
- 2026-12-15T03:57:27Z status=routed owner=burndown by=cr note=lead: 21.7 AC + dated U-257 line on S-7 records (21.5/21.6) + recompile context; orchestrator: 30.1 AC/context
- 2026-12-15T04:05:41Z status=routed owner=30-1-write-the-readme-s-whole-entry-parts by=adjudication note=Epic_21_part_resolved_by_lead(epics.md_21.7_AC_amended_U-257;dated_U-257_line_in_spec-21-5_and_spec-21-6_S-7_records;spec-21-7_superseded_note);residual=Story_30.1_AC_and_context_on_OCD-epic30_still_give_the_retired_wording(orchestrator)
- 2026-12-16T05:20:59Z occurrence=30-1-write-the-readme-s-whole-entry-parts by=lead note=epics.md_30.1_AC_now_gives_the_U-257_wording(the_retired_S-7_phrase_removed);the_epic_context_recompiles_from_it
- 2026-12-16T06:15:46Z status=routed owner=burndown by=adjudication note=Epic_30's_part_resolved(30.1_AC_and_the_placed_row_give_the_U-257_wording);residual_is_merged_Epic_21's_planning_text(epics.md_21.7_AC,epic-21-context.md:24,spec-21-5:165,spec-21-6:178):the_orchestrator's,for_the_decision_sheet
### DW-776: flake: Epic 19's guide-route-clean.spec.ts whole-route test failed once locally at guide-route.ts:299 ('Cannot read properties of undefined (reading find)'): the task-checks answer had no data
- source: dev:33-11-fix-the-minimum-days-cleanup-that-left-an-analysis-on-the-ho | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Story 33.11 implement: first of two ci/install-tier.sh --settings runs on a release tree of the working tree (Epics 26/34/35 merged); the second run passed all (868 s); 33.11 touches nothing under web/browser
- 2026-12-14T21:05:10Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=lead note=watch_on_run-3(install-probes_--settings);a_red_there_comes_to_the_Planner,no_rerun
- 2026-12-17T00:44:47Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=flake_watch:30.5's_release_run_(guide_route_spec);one_rerun_rule
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=flake_watch_closed:release_run_50167149289_green_13/13,first_attempt,no_rerun,no_attempt=2;reopen_if=the_same_test_red_or_attempt=2_on_a_hosted_run

### DW-781: The cause of the fast LOAD DATA -219 (External Language Server could not be started) in a fresh install is unknown: several -219s inside one 241 s attempt, each fast, while a start that cannot succeed takes about 60 s
- source: plan:33-12-start-the-external-language-server-before-the-install-s-load | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: local tier 3 short-today first install on a3b48f33 (e33-run3l-shorttoday-up.log); Story 33.12's plan could not reproduce the fast failure (CPU load, concurrent starts all loaded cleanly); 33.12 starts and probes the server before the load and names a -219 during it
- 2026-12-15T00:23:35Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=lead note=reopen_if_a_named_-219_stop_appears_on_any_run;the_rehearsal_reads_STEP_language-server_lines
- 2026-12-15T03:01:36Z occurrence=33-12-start-the-external-language-server-before-the-install-s-load by=cr note=probe right after stopServer failed in 0.01s (3/6, port still held); 1 dead-server try of ~25 ended at ~18s, not 60s
- 2026-12-15T07:05:10Z occurrence=ci-check/epic33-run-3 by=lead note=run_49472103351_install-probes_--offline_first_install:Ready_gave_up_after_3_tries_in_35s(Connection_cannot_be_established,fast);second_attempt_passed
- 2026-12-15T16:22:57Z occurrence=33-13-give-the-external-language-server-a-start-and-a-time-budget by=cr note=33.13 state says held or free only, not the TCP state or peer of the holder; /proc/net/tcp for port 53274 would name it
- 2026-12-16T05:05:33Z status=routed owner=30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=lead note=split_ruling_2026-12-16:Story_30.3's_automated_rehearsal_moved_to_30.15
- 2026-12-16T10:42:40Z status=routed owner=30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=adjudication note=the_rehearsal_records_it(30.15);the_reading_and_verdict_come_from_the_hosted_run's_records_in_30.17
- 2026-12-16T18:07:19Z status=wontfix-accepted by=adjudication note=rehearsal_49778391326:minus219_count_0_on_x64,arm64,IPM;Ready_after_1s_each;reopen_if=a_rehearsal_record_with_minus219_count>0_or_a_named_-219_stop

### DW-782: IRIS logs 'Skipped rolling back N update(s)' after the install's rolled-back loads (the rows did roll back)
- source: plan:33-12-start-the-external-language-server-before-the-install-s-load | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: local short-today first attempt: 508 skipped; hosted run 49233777049 stop-buying: 490 skipped; Story 33.12's plan confirmed the rows rolled back
- 2026-12-15T00:23:35Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=lead note=observation_only;no_work_in_33
- 2026-12-17T00:44:46Z status=by-design by=adjudication note=IRIS's_own_log_line_after_a_rolled-back_load;the_rows_did_roll_back

### DW-786: Story 3.5's formula would put the tier 2 job limit above its 72 min once LanguageServerTest (about 3 min) joins the larger part; ci.yml is held by Epic 21
- source: spec-33-12-start-the-external-language-server-before-the-install-s-load.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci.yml tier2 basis E = 42.10 min gives 72; about 3 min more gives about 76 by the same formula; the whole tier on one hosted runner took 63.97 min (+3 = 67, under 72); hosted parts took 24 and 43 min (run 49329748866)
- 2026-12-15T02:49:39Z status=wontfix-accepted owner=33-12-start-the-external-language-server-before-the-install-s-load by=cr note=reopen_if=a hosted tier2 part's job takes over 63.75 min (72 less the 8.25 min slow-download allowance)

### DW-791: A Ready success near the end of its 150 s budget can push a hosted Docker install over the install tier's 300 s limit
- source: spec-33-13-give-the-external-language-server-a-start-and-a-time-budget.md | severity: low | fix-risk: med | footprint: in-story
- evidence: A try may start until just before 150 s and a start can take 24.21 s (about 174 s in Ready); hosted install_seconds reached 163; a measured TIME_WAIT hold adds about 77 s (240 s)
- 2026-12-15T16:22:57Z status=wontfix-accepted owner=33-13-give-the-external-language-server-a-start-and-a-time-budget by=cr note=reopen_if=a STEP language-server line over 100 s on any run (default.sh now prints it); spec Proposed DW (a)

### DW-792: The Docker RESULT line keeps the give-up message's RemainsMessage whole only for a last answer up to about 65 characters at the state's 350 cap; {cause} is uncapped
- source: spec-33-13-give-the-external-language-server-a-start-and-a-time-budget.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: This tree's RemainsMessage is 380 chars (4 Ocu custom objects, run 49472103351): 39+163+54+2+350+1+380 = 989 of 1000; about 125 chars fit at the measured 290-char state
- 2026-12-15T16:22:57Z status=escalated owner=burndown by=cr note=unverified: settle with a give-up whose last answer is over 65 chars; spec deferred[0]; the 1000 cut is after-start.cos
- 2026-12-15T16:32:46Z status=escalated owner=burndown by=cr note=RemainsMessage is 324-394 chars by steps on (1-5 objects); at the 350 cap with 5 named: 1003; measured states fit (985)
- 2026-12-15T21:29:56Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=merge_gate note=decide_the_RESULT_line_cut(340-char_state_cap_or_a_longer_cut_in_after-start.cos)_with_the_install_texts_in_the_rehearsal;measured:989_of_1000_at_4_objects,1003_at_5_named
- 2026-12-16T05:05:33Z status=routed owner=30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=lead note=split_ruling_2026-12-16:Story_30.3's_automated_rehearsal_moved_to_30.15
- 2026-12-16T10:42:40Z status=resolved-by:30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=adjudication note=RESULT_cut_2000(after-start.cos);container-scripts_pin;LanguageServerTest_bound;U-265's_longer_words_re-check_is_Story_30.16's

### DW-793: State's 350-character cut cannot be seen red with the real activity log: records are cut to 80, so the sentence stays at most about 332
- source: spec-33-13-give-the-external-language-server-a-start-and-a-time-budget.md | severity: low | fix-risk: low | footprint: in-story
- evidence: T3 with both cuts removed stayed at 548 chars; the 350 assert restates the cut; T3 now pins the composed RESULT text instead
- 2026-12-15T16:22:57Z status=wontfix-accepted owner=33-13-give-the-external-language-server-a-start-and-a-time-budget by=cr note=reopen_if=State gains a part or a third record, or its 80-char record cut is raised; spec deferred[1]

### DW-795: The not-ready sentence (common.error.not-ready) tells the reader to wait in the not-ready states that waiting never ends: an IPM step after the install that failed, a Docker start that failed
- source: spec-30-8-give-a-press-refused-before-the-install-finishes-its-own-rea.md | severity: med | fix-risk: low | footprint: in-story
- evidence: IsReady() stays 0 once AfterInstall records failed (no retry) or after-start/before-start write failed; Common.cls:17 says Wait, then press again and that the check prints 1 once it has; 40-ipm.md:38 gives the remedy (install again on a clean instance)
- 2026-12-15T23:29:54Z status=decision-pending owner=burndown by=cr note=lead ruling 3 and the epic's 'to wait' condition own the text; options and recommendation in the 30.8 cr Decisions
- 2026-12-15T23:41:54Z status=wontfix-accepted by=unattended note=veto_U-266:keep(option_A);reopen_if=the_Planner_reverses_or_an_install_is_seen_with_IsReady()_0_for_good_while_presses_answer_not-ready
- 2026-12-16T10:42:50Z status=routed owner=30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome by=owner note=U-266_at=2026-12-16T09:18:39Z#819:REWORD_(1)_and_close_(3):sentence_ends_after_'Wait,_then_press_again.';IsReady_check_moves_to_the_README's_install_part
- 2026-12-16T12:27:35Z status=resolved-by:30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome by=adjudication note=build_86a5444c+QA+review(see_spec_30-16)

### DW-796: contract/codes.json's not-ready description says the press is refused before its record is written; a Confirm or minimum-days press the change item meets while not ready has a record, ended refused not-ready
- source: spec-30-8-give-a-press-refused-before-the-install-finishes-its-own-rea.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Changes.cls:51-52 refuses with not-ready after Press.Run wrote the record, and Press.Answer answers 409 not-ready from it; the area path (Area.NotReady) writes none
- 2026-12-15T23:30:01Z status=wontfix-theoretical owner=30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=cr note=real if a repeat IPM install ends while such a press is in flight (Docker cannot: the marker goes only at a start)

### DW-797: An Approve command the change item refuses not-ready after the product call ends its record refused, not failed with a log entry as AD-9 says, and the answer says the press changed nothing
- source: spec-30-8-give-a-press-refused-before-the-install-finishes-its-own-rea.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Changes.Admits refuses the analysis process's Approve (InstallOrder 0) while IsReady is 0; EndPress ends it refused|not-ready though the product's issue is spent; the same with not-open before this story
- 2026-12-15T23:30:01Z status=wontfix-theoretical owner=30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=cr note=real if a repeat IPM install ends between the product call and the analysis process's Approve (seconds)

### DW-798: On a not-ready Approve the screen goes to the home view, so the reader finds the decision again to press again as the sentence asks; Confirm and the minimum days stay in place
- source: spec-30-8-give-a-press-refused-before-the-install-finishes-its-own-rea.md | severity: low | fix-risk: low | footprint: in-story
- evidence: approve-press.ts failed(): notReady takes the refusal path with keeper.toHome(); spec task 6 and decision (6) specify it
- 2026-12-15T23:30:01Z status=by-design owner=30-8-give-a-press-refused-before-the-install-finishes-its-own-rea by=cr note=spec task 6, decision 6 (EXPERIENCE After a refusal); the lead may weigh it with DW-795's text

### DW-800: ci.yml's tier 3 time basis has no term for approve.test.sh's added time in Story 30.12 (the wait for second 58.5 up to 60 s, check 6 about 100 s, one more staged decision: about 3.5 min); ci.yml is held by Epic 21
- source: spec-30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: ci.yml L170-187 says a script merged later brings its own term; run-4 tier3 101.8 min + 3.5 = about 105 of 157 min; Story 3.5's rule on that: ceil((105.3+8.25)x35/24.5)=163
- 2026-12-16T02:34:21Z status=wontfix-accepted owner=30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t by=cr note=reopen_if=hosted_tier3_job_over_140_min_or_ci.yml_tier3_basis_next_edited_without_the_30.12_approve_term
- 2026-12-16T02:49:30Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=lead note=fold_into_the_ci.yml_basis_update_after_Epic_21_merges(tier3_term_for_check_3's_:58.5_wait_and_check_6;tier2_split_basis_63<=72)
- 2026-12-16T04:52:55Z occurrence=30-14-show-a-press-with-no-known-outcome-as-not-known-yet-then-its by=cr note=also_install-probes_--log:30.14's_no-outcome.spec.ts_adds_about_1.5_to_2_min(QA:log_seconds=659_with_it)
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=release_run_2_tier3_took_101_min_against_timeout-minutes_157;reopen_if=a_tier3_job_over_130_min

### DW-801: approve.test.sh's full-wait check (ApproveFlowTest.Reports) classifies a report by its error text, so a regressed Report loop that kept the new texts and waited 30 s on closed reads as ended, not full
- source: spec-30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t.md | severity: med | fix-risk: med | footprint: in-story
- evidence: e30-12-approve-mut1.log: the Outcome sat -0.704 to 30.217 s, error 'it reads closed', approve_lost_reports=1 and the full-wait PASS; check 5's no-Outcome assert went red
- 2026-12-16T02:42:30Z status=by-design owner=30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t by=cr note=plan_Task_defines_full_by_the_within_text,decision_(i);pinned_by_AnalysisTest_Reads(mutations_1,A,B2)_and_check_5's_no-Outcome_assert

### DW-802: approve.test.sh prints approve_lost_reports and never asserts it, so a tier 3 run whose check 3 misses the product's minute task passes without exercising the lost report
- source: spec-30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t.md | severity: med | fix-risk: low | footprint: in-story
- evidence: approve.test.sh: approve_lost_reports is an echo only; hosted runs 2 and 3 read OcuDocket Analysis 0 - with no race
- 2026-12-16T02:42:30Z status=by-design owner=30-12-answer-the-queued-approve-within-its-deadline-and-show-the-t by=cr note=decision_(e):_printed_data,never_a_failure;since_cr-1_the_print_counts_checks_3_to_5_only(was_also_check_6's_own)

### DW-803: After a press answered 503 no-outcome applies late, the guide gets no approve-applied event, so a guide step waiting on that Approve stays open
- source: spec-30-14-show-a-press-with-no-known-outcome-as-not-known-yet-then-its.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: 30.14 plan Design Notes: the late apply is shown by the refetch (versioned-load.ts), which raises no guide event
- 2026-12-16T03:16:19Z status=routed owner=burndown by=spec_gate note=found by the 30.14 plan; outside its ACs; the burn-down gate judges it
- 2026-12-16T04:52:55Z occurrence=30-14-show-a-press-with-no-known-outcome-as-not-known-yet-then-its by=cr note=also_Confirm:a_late-applied_Confirm_never_reports_confirm-applied(guide.ts_waits_on_either_event)
- 2026-12-18T01:36:52Z status=wontfix-accepted by=burndown note=accepted_for_1.0.0(a_fix_needs_a_new_hosted_release_run);veto_U-293;reopen_if=a_guide_step_stays_open_after_a_late-applied_press_on_the_demo_or_a_hosted_run

### DW-804: The screen's no-outcome notice ('may still be applied. Wait before you press again.') also shows for a no-outcome press whose command was never sent (its lookup used up the deadline): that press never applies, and the notice never clears while the item stays open
- source: spec-30-14-show-a-press-with-no-known-outcome-as-not-known-yet-then-its.md | severity: med | fix-risk: low | footprint: in-story
- evidence: Press.FindFullName sends the lookup through the change item with all the time left; Decisions.Pressed sends nothing when call.Left<1 (ChangesTest TestAPressWhoseLookupUsesUpItsDeadlineAnswersNoOutcomeAndSendsNoCommand); the API answers both cases alike; 30.14's Design Notes cite only the queued case
- 2026-12-16T04:52:46Z status=decision-pending owner=burndown by=cr note=for_the_Planner_with_30.14's_veto_item:keep(the_screen_cannot_tell_the_cases_apart)or_reword(browser_spec_reads_the_key)
- 2026-12-16T04:59:18Z status=wontfix-accepted by=unattended note=veto_U-268:keep;reopen_if=the_Planner_reverses

### DW-805: The API and the MCP channel answer a no-outcome press with common.error.no-outcome ('OcuDocket could not load or do that. The decision log shows whether your action was applied.'), whose first sentence reads as failed for a press that may still apply
- source: spec-30-14-show-a-press-with-no-known-outcome-as-not-known-yet-then-its.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Text/Common.cls common.error.no-outcome is unchanged (30.14 Decided in-stage (h): the screen only); the MCP tool passes it through; 30.12 check 6 measured a 503 then an applied press
- 2026-12-16T04:52:50Z status=decision-pending owner=burndown by=cr note=wording_for_the_Planner(veto_window);pairs_with_DW-804;the_screen_no_longer_shows_this_sentence_for_a_503
- 2026-12-16T04:59:18Z status=wontfix-accepted by=unattended note=veto_U-268:keep_for_now;reopen_if=the_Planner_asks_for_the_catalog_fix_before_the_release
- 2026-12-16T10:42:50Z status=routed owner=30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome by=owner note=U-268_at=2026-12-16T09:18:39Z#820:FIX_(4):common.error.no-outcome='Not_known_yet._The_action_has_not_finished,_and_it_may_still_be_applied.'
- 2026-12-16T12:27:35Z status=resolved-by:30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome by=adjudication note=build_86a5444c+QA+review(see_spec_30-16)
### DW-799: flake: BridgeTest.RecycleWebJobs answered 'No web gateway is registered, and web jobs exist' early in a local tier 3 run (MinimumDaysFlowTest, approve.test.sh, confirm.test.sh, minimum-days.test.sh red); the unchanged rerun passed 79/79 and 15/15
- source: epic-21 run-2 local gates (head 4e663cf1) | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: e21-r2-tier3.log: RES assert MinimumDaysFlowTest AssertStatusOK staged => ERROR #5001 No web gateway is registered, and web jobs exist (BridgeTest.RecycleOutcome); later scripts that recycle passed in the same run; rerun e21-r2-tier3b.log all green with registry sampled at 1 active entry for 45 min; MinimumDaysFlowTest alone on a fresh stack passed
- 2026-12-16T02:23:28Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=lead note=flake: watch on hosted runs (Epic 33 retro A-10 owner); cause unknown: the registry listed no gateway while web jobs existed (inference: a registry read that saw no active or historic entry); not Epic 21 code (Story 33.7/33.10 helper)
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=flake_watch_closed:release_run_50167149289_green_13/13,first_attempt,no_rerun,no_attempt=2;reopen_if=the_same_test_red_or_attempt=2_on_a_hosted_run

### DW-806: No test case pins ci/readme.py's NEAR_FLOOR = 100 boundary for the unmarked near-miss figure rule
- source: spec-30-1-write-the-readme-s-whole-entry-parts.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 30.1 implement deferred: a figure of 99 or 100 within 1 of a loaded figure is not pinned either way
- 2026-12-16T05:47:01Z status=open owner=30-1-write-the-readme-s-whole-entry-parts by=harvest note=fix in QA or review (a two-way door)
- 2026-12-16T06:15:46Z status=resolved-by:30-1-write-the-readme-s-whole-entry-parts by=adjudication note=QA:readme.test.sh_100/101_and_99/100_cases,red_under_floor_1000,'>',floor_99

### DW-807: A volume installed at package 0.1.0 is refused by docker/after-start.sh once the package is 1.0.0: every existing local or demo volume must be installed again for the release
- source: spec-30-1-write-the-readme-s-whole-entry-parts.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: after-start.sh version refusal; the demo's update path (update-install) installs on a new volume (demo/deploy-host.sh), so the demo is covered; state it in the release notes and the candidate hand-off
- 2026-12-16T05:47:01Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=harvest note=release step: say it in the release notes; the CANDIDATE report names it
- 2026-12-18T01:35:52Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=Part_A:docs/release/notes.md_states_the_earlier-version_refusal_and_the_new_volume

### DW-808: 38-short-today.md:22: after the new chase-first sentence, 'As of Friday, December 11, 2026, that is 1 shipment' can read as counting the already-chased shipment the approval leaves out, not the shipments it marks
- source: spec-30-13-apply-the-readme-wording-rulings-and-the-short-today-sentenc.md | severity: med | fix-risk: low | footprint: in-story
- evidence: T5 ends 'keeps the time it was first chased, and the approval does not count it.' and the line goes on 'that is 1 shipment, with 440 units'; the chased.* markers count the shipments the approval marks (short_today.py:45-48); spec-30-9 Design Notes and this spec keep the tail from 'As of Friday' unchanged, so the fix is a Planner wording call (two review layers raised it)
- 2026-12-16T07:17:53Z status=decision-pending owner=burndown by=cr note=Planner wording (T5 veto item): keep; or 'that is' -> 'the approval marks' (markers unchanged); rec: the approval marks
- 2026-12-16T07:25:34Z status=routed owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=unattended note=veto:apply_the_reviewer's_words('that_is'->'the_approval_marks'_on_38-short-today.md:22,markers_and_figures_unchanged)_in_30.2's_claims_check
- 2026-12-17T00:42:14Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=38-short-today.md:22_'the_approval_marks_1_shipment'/'it_marks',markers_unchanged,pinned

### DW-809: demo/expected-count.py counts short-today as 0 open decisions (its expected file holds short-today.part001.deadline), so the complete-list rule says 4 where the product lists 5 on a many-step install; the demo's outside check may alert
- source: spec-30-15-rehearse-the-readme-install-on-a-clean-hosted-runner.md | severity: high | fix-risk: low | footprint: in-epic
- evidence: 30.15 local rehearsal: the list wait ended FAIL at its limit; ci/tests/demo-outside-figures.test.sh pins only stop-buying and shipping-rule
- 2026-12-16T09:32:03Z status=open owner=30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=harvest note=fix in this story's QA/review before the hosted rehearsal push (it blocks a usable run)
- 2026-12-16T10:42:40Z status=resolved-by:30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=adjudication note=QA+review:see_spec_30-15_verification_records

### DW-810: ci/install-tier/rehearsal.sh has no tier 1 test host that runs the case against stubs
- source: spec-30-15-rehearse-the-readme-install-on-a-clean-hosted-runner.md | severity: med | fix-risk: low | footprint: in-story
- evidence: 30.15 implement deferred
- 2026-12-16T09:32:03Z status=open owner=30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=harvest note=QA
- 2026-12-16T10:42:40Z status=resolved-by:30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=adjudication note=QA+review:see_spec_30-15_verification_records

### DW-811: The six bare-stack helpers moved from ipm.sh to lib.sh are exercised only by the rehearsal's IPM run, not by the --ipm cases
- source: spec-30-15-rehearse-the-readme-install-on-a-clean-hosted-runner.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 30.15 implement deferred
- 2026-12-16T09:32:03Z status=open owner=30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=harvest note=QA or review
- 2026-12-16T10:42:40Z status=resolved-by:30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=adjudication note=QA+review:see_spec_30-15_verification_records

### DW-812: Story 30.17's block lacks 30.15 pass 2's carry items: the IPM record's features equal the x64 Docker record's (decision (f), the only cover of the IPM guide), committing the records to docs/rehearsal/<run-id>/ before the 30-day artifact expiry, DW-656's capacity verdict, and the rehearsal repeating what a failure affected
- source: spec-30-15-rehearse-the-readme-install-on-a-clean-hosted-runner.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: epics.md Story 30.17 ACs name only the tested-on line, the budget table and defects; 30.15's epic AC 'the IPM install gives the same screen, guide, four tasks and decision list' rests on pass 2's features check (spec decision (f)); rehearsal.yml uploads with retention-days: 30
- 2026-12-16T10:40:20Z status=routed owner=30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=cr note=split 2026-12-16 moved pass 2 here; carry the four items as DW bullets
- 2026-12-16T18:07:19Z status=resolved-by:30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=adjudication note=records_committed_byte_for_byte_under_docs/rehearsal/49778391326/(sha256_pinned);tested-on.test.sh_asserts_IPM_features==x64_Docker_features;DW-656_verdict_written;no_FAIL_row_in_install/IPM_records_so_nothing_to_repeat

### DW-813: ci/tests/addendum.test.sh has no pin for E-131's 2000-character amendment and its header still says the cut is 1000
- source: spec-30-15-rehearse-the-readme-install-on-a-clean-hosted-runner.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: 30.15 review: needs planning change list
- 2026-12-16T10:42:40Z status=open owner=30-15-rehearse-the-readme-install-on-a-clean-hosted-runner by=harvest note=fix with the next story that touches the install texts
- 2026-12-16T10:42:50Z status=routed owner=30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome by=adjudication note=install-text_pins_story
- 2026-12-16T12:27:35Z status=resolved-by:30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome by=adjudication note=build_86a5444c+QA+review(see_spec_30-16)

### DW-814: docs/readme/53-humidity.md names the recorded sample and its recorded time, but not that its humid period (starts Monday, December 7) lies before the data's as-of date (Friday, December 11); a reader of the live demo can take the warning for a storm ahead
- source: Planner's read of the live demo 2026-12-16 09:33Z | severity: med | fix-risk: low | footprint: in-epic
- evidence: demo strip: subject recorded-sample_20261207T0200Z; the screen shows a 'recorded' pill, 'Recorded sample' and the recorded time
- 2026-12-16T10:49:56Z status=routed owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=unattended note=veto: add after the sample's recorded-time sentence: 'Its humid period starts on Monday, December 7, four days before the data's as-of date, so the warning shows how a storm warning reads, not a storm ahead.'
- 2026-12-16T11:06:51Z status=routed owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=lead note=reworded_to_name_UTC(newcomer_A1:the_screen_shows_Sunday_Dec_6_PST)
- 2026-12-17T00:42:14Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=53-humidity.md_carries_U-273's_sentence_word_for_word,pinned_whole(DW-814_truth_pin)

### DW-815: web/browser/full-plan.spec.ts GONE OPTION has eight 30 s waits with no measured basis (Story 3.5's rule: per-wait times at 0.3 CPU locally and on a hosted run); U-256 (2)
- source: spec-30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: 30.16 implement: the repo has only whole-test times from 26.3
- 2026-12-16T11:52:48Z status=routed owner=30-3-rehearse-the-install-on-clean-machines-and-check-the-browser by=owner note=U-256 at=2026-12-14T19:03:36Z#789 condition (2): measure or record in 30.3
- 2026-12-17T00:44:46Z status=wontfix-accepted by=adjudication note=test_waits_only;reopen_if=a_hosted_run_times_out_at_a_GONE_OPTION_wait

### DW-816: LanguageServer's state cap rose 350->370 with no deterministic test (State is private; a revert stays green when log lines are short)
- source: spec-30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 30.16 implement deferred
- 2026-12-16T11:52:48Z status=open owner=30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome by=harvest note=QA
- 2026-12-16T12:27:35Z status=resolved-by:30-16-apply-the-planner-s-answers-on-the-not-ready-and-no-outcome by=adjudication note=build_86a5444c+QA+review(see_spec_30-16)

### DW-817: humidity.task.no-period says 'next 48 hours' as fixed text while the storm look-ahead setting (StormLookAheadSetting, default 48) can change
- source: spec-30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 30.18 implement deferred
- 2026-12-16T13:25:35Z status=open owner=30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled by=harvest note=QA: pass the look-ahead hours as a placeholder
- 2026-12-16T14:09:11Z status=resolved-by:30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled by=adjudication note=QA+review(see_spec_30-18)

### DW-818: The web fixtures' copies of the defer note and agree texts are compared with no catalog; the contract example's option names differ from the catalog
- source: spec-30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled.md | severity: low | fix-risk: low | footprint: in-story
- evidence: 30.18 implement deferred
- 2026-12-16T13:25:35Z status=open owner=30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled by=harvest note=QA
- 2026-12-16T14:09:11Z status=resolved-by:30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled by=adjudication note=QA+review(see_spec_30-18)

### DW-819: Task check 4's dashboard line 'This screen checks them against the README.' also shows on other data, beside 'This screen is on other data, so nothing is compared.'
- source: spec-30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled.md | severity: med | fix-risk: med | footprint: in-story
- evidence: warehouse-check.component.html:7 shows the line whenever the check loads; Marks.cls:25 serves checks.task.other-data on the second dataset (second-dataset.spec.ts:99), where README part 12:19 sends a reader
- 2026-12-16T14:02:02Z status=decision-pending owner=burndown by=cr note=owner wording (AC 2, U-273): 1 second sentence only when compared (rec), 2 no line on other data, 3 keep
- 2026-12-16T14:09:11Z status=routed owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=unattended note=veto:show_the_dashboard_line's_second_sentence_only_when_the_check_compares(no_new_words);fix_in_30.2
- 2026-12-17T00:42:14Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=task_check_4's_second_sentence_only_when_compared(warehouse.task.dashboard-compare),warehouse-check.spec_and_second-dataset.spec_2/2

### DW-820: Planning text after Story 30.18's amendments: EXPERIENCE.md:454 and epics.md:419 say order and move agree labels likewise take the 'N lines worth' form; EXPERIENCE.md:970, 1029 and 1066 time the progress line at about 5 seconds
- source: spec-30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: OrderShortParts.cls:50,57 serve 'Agree to order {cost}' and MoveSuppliers.cls:45,52 'Agree to move {value}'; the newcomers measured 7 to 15 s for an Approve (spec Intent)
- 2026-12-16T14:02:13Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=planning text only, like DW-749; the lead amends it with the release's planning amendments
- 2026-12-16T14:09:11Z status=resolved-by:30-18-make-the-screen-s-words-true-where-the-newcomers-stumbled by=lead note=EXPERIENCE.md:454,epics.md_UX-DR34_and_the_progress-line_timing_amended_by_the_lead

### DW-821: docs/readme/41-tested-on.md:3 says the rehearsal ran this README's install word for word, while the records show the weather source pinned to an unreachable address and the step list set through OCD_REHEARSAL_STEPS
- source: spec-30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge.md | severity: med | fix-risk: low | footprint: in-story
- evidence: docker-ubuntu-24.04.json weather_source https://weather-source.invalid; ci/install-tier/rehearsal.sh sets OCD_REHEARSAL_STEPS and the weather pin through tree_env
- 2026-12-16T16:18:42Z status=open owner=30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=harvest note=fix the sentence to be true in QA/CR (veto-window text)
- 2026-12-16T18:07:19Z status=resolved-by:30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=adjudication note=QA_rewrote_41-tested-on.md:3_(install_commands_as_written;three_differences:compose_project,weather_pin,step_list),pinned_red_first

### DW-822: docs/readme/41-tested-on.md's Tested on heading and its closing Mac contrast read the rehearsal's runners, arm64 included, as tested before Story 30.5's release run; the rehearsed tree (cdfca656) is not the release tree
- source: spec-30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge.md | severity: med | fix-risk: low | footprint: in-story
- evidence: the part names x86_64 and aarch64 under ## Tested on and ends 'it is not listed here as tested'; spec Decided in-stage (a) and its Always rule allow naming both runners as places the rehearsal ran
- 2026-12-16T17:11:43Z status=by-design owner=30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=cr note=spec (a): 30.5's block carries the release-run hook (run id with a records folder)

### DW-823: No committed file names the tree run 49778391326 rehearsed (rehearsal/epic30-1 at cdfca656), and nothing goes red when the README's install blocks or expected/ move away from it while 41-tested-on.md still says this README's install commands
- source: spec-30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge.md | severity: low | fix-risk: med | footprint: in-story
- evidence: the records carry no commit; 41-tested-on.md:3 says 'this README's install commands as written'; install.sh, reset.sh, 10-install.md, 20-reset.md, 40-ipm.md's commands and expected/ are unchanged since cdfca656 (checked 2026-12-16)
- 2026-12-16T17:11:52Z status=wontfix-accepted owner=30-17-write-the-readme-s-tested-on-part-and-the-install-time-budge by=cr note=reopen_if=a ci-run install, reset, ipm or api-next-expiring block or expected/ differs from cdfca656 while 41 names only run 49778391326

### DW-824: web/browser/second-dataset.spec.ts: the new other-data assertion (task check 4's dashboard line without the compare sentence, DW-819) was not run
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: low | fix-risk: low | footprint: in-story
- evidence: needs a stack installed with OCUDOCKET_DATASET=second; the same case runs in warehouse-check.spec.ts
- 2026-12-16T23:49:37Z status=open owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=harvest note=QA: run it once on a second-dataset throwaway stack
- 2026-12-17T00:42:14Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=QA_ran_second-dataset.spec.ts_on_a_second-dataset_stack:2/2_pass

### DW-825: full-plan.spec.ts VALUE ON ORDER (U-275): AC5's mutation changes the test's window height, not the product layout
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: low | fix-risk: low | footprint: in-story
- evidence: no product-side mutation (e.g. padding above the first fact) was applied and observed red
- 2026-12-16T23:49:37Z status=open owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=harvest note=QA: one product-side mutation observed red
- 2026-12-17T00:42:14Z status=resolved-by:30-2-check-that-the-assembled-readme-carries-every-required-part by=adjudication note=QA_product-side_mutation(.fact_padding-top_700px)_turned_VALUE_ON_ORDER_red,reverted

### DW-826: flake: HumidityWarningsTest.TestTheStateRuleServesListedAndFailedRecordsInTheOrderOfStartThenUid failed once ('storm-warning__weather-source_zz72-1 is exactly what the shape builds') and passed on three reruns on the same stack
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Story 30.2 implement stage, stack e302*; served set and order right; probably a time-dependent field of the shape (unverified)
- 2026-12-16T23:49:37Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=harvest note=watch on the release run; one rerun rule
- 2026-12-18T01:35:53Z status=wontfix-accepted by=adjudication note=flake_watch_closed:release_run_50167149289_green_13/13,first_attempt,no_rerun,no_attempt=2;reopen_if=the_same_test_red_or_attempt=2_on_a_hosted_run

### DW-827: .env.example:15 says Tableau reads three SQL views, against the Bonus Table row U-278 corrected (the workbook reads two of the three)
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: bi/tableau/OcuDocket.twb reads only LateShipments and OrdersAtStake; 05-bonus-table.md and 16-tableau.md say two; .env.example is a shared file Story 30.2 may not edit
- 2026-12-17T00:21:24Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=shared file: lead grant; e.g. 'Tableau reads two of OcuDocket's three read-only SQL views over ...'
- 2026-12-17T00:44:46Z status=routed owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=folded_into_Story_30.19(README/text-only);DW-n_bullet_in_its_block
- 2026-12-17T09:00:54Z status=resolved-by:30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=.env.example:15_says_two_of_OcuDocket's_three_read-only_SQL_views(test_readme_layout)

### DW-828: README 10-install.md:23 says .env.example lists every value with its default, but .env.example has no OCUDOCKET_STEPS, OCUDOCKET_WEATHER_MINUTES, OCUDOCKET_DEMO, OCUDOCKET_FRESH_AFTER or OCUDOCKET_FRESH_CAP line
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Config.cls reads all five through Env(); .env.example lines 3-22 list nine others; the README sentence predates Story 30.2 and the fix is a shared-file edit or a new public wording
- 2026-12-17T00:21:27Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=options: add the five lines with defaults to .env.example (lead grant), or reword the README sentence (veto item)
- 2026-12-17T00:44:46Z status=routed owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=folded_into_Story_30.19(README/text-only);DW-n_bullet_in_its_block
- 2026-12-17T09:00:54Z status=resolved-by:30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=10-install.md_now_says_.env.example_lists_these_values_and_more_that_you_can_set(pinned)

### DW-829: docs/handoff/ocudocket-bmad-handoff.md:40,42 compares OcuDocket with other contest entries (most entries will show four charts; do not plan on being the only entry, at least one other entrant), and the public release tree ships the file
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: public-text rule: no other entry or entrant named, no comparison; ci/release-tree.sh carries every tracked file; Story 30.2's only-entry check covers the README only (Planner answer 4)
- 2026-12-17T00:21:31Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=pre-public check: reword or drop the two paragraphs before the repository goes public
- 2026-12-17T00:44:46Z status=routed owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=folded_into_Story_30.19(README/text-only);DW-n_bullet_in_its_block
- 2026-12-17T09:00:54Z status=resolved-by:30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=handoff_doc's_two_lines_reworded_without_comparing_other_entries(pinned)

### DW-830: A failed live storm warning keeps liveWarning true until a reset (candidates.match withdraws only open or confirmed rows), so task check 3's no-period line stays hidden
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Api/Humidity.cls Warnings counts state failed for the weather source; AC4 of Story 30.2 asks that a failed live warning hide the line (DW-381)
- 2026-12-17T00:21:34Z status=by-design owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=cr note=spec-bound: AC4 (failed live warning -> no no-period line); reopens only by a spec amendment

### DW-831: README part 09's demo sentence (10 minutes after the last change) leaves out the 30-minute cap; when changes span over 20 minutes the list starts fresh sooner
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Store/State.cls StartsFreshAt: the earlier of last change + freshAfter and first change + freshCap; the sentence is the block's, placed word for word; the header shows the capped time
- 2026-12-17T00:21:37Z status=by-design owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=cr note=owner words placed word for word (epics block, owner 2026-12-16); for the Planner's veto window, not a fix

### DW-832: Part 39's B3 sentence quotes the option as "Cancel the lines"; the screen's option label on the supplied data reads "Cancel the 172 lines" (stop-buying.option.cancel.name with linesShort)
- source: spec-30-2-check-that-the-assembled-readme-carries-every-required-part.md | severity: low | fix-risk: low | footprint: in-story
- evidence: GET /v1/decisions/stop-buying__all on stack e302r (2026-12-16): option cancel name 'Cancel the 172 lines'; the sentence's effect is true (money at risk 131,166.50 -> 45,359.00 after the approval)
- 2026-12-17T00:31:32Z status=by-design owner=30-2-check-that-the-assembled-readme-carries-every-required-part by=cr note=spec-bound: task 13 gives the words (veto item 4); for the lead's veto report: drop the quotes or name the count

### DW-833: Story 30.4 AC 1's recall clause (the newcomer can say what was recommended, why, and one thing the data could not show) is not in the record of the AI-agent timings
- source: spec-30-4-time-newcomers-on-the-demo-script-and-the-whole-guide.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: cycle log 2026-12-16T11:06:52Z records times, errors and resets only
- 2026-12-17T02:43:21Z status=decision-pending owner=burndown by=cr note=human=the Planner reads it from each agent's report (recommended), or accepts the runs without it
- 2026-12-17T03:58:11Z status=resolved-by:30-4-time-newcomers-on-the-demo-script-and-the-whole-guide by=owner note=Planner(owner_delegation)_option_a:agent_1(clean_route)_gave_all_three_recall_answers;evidence_copied_into_spec-30-4_'Evidence_for_AC_1_and_AC_3'

### DW-834: Story 30.4 AC 3's laptop-height look at an opened decision and a task check, and the per-step times against the route budget, are not in the record of the AI-agent timings
- source: spec-30-4-time-newcomers-on-the-demo-script-and-the-whole-guide.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: only totals were recorded (34 s, 62 s, 44 s); U-275's 768 px check covers the opened decision's on-order label
- 2026-12-17T02:43:21Z status=decision-pending owner=burndown by=cr note=human=the Planner gives the agents' window size and per-step times from their transcripts (recommended), else accept the totals plus U-275's 768 px check
- 2026-12-17T03:58:11Z status=resolved-by:30-4-time-newcomers-on-the-demo-script-and-the-whole-guide by=owner note=Planner(owner_delegation)_option_a:both_agents_at_1366x768,opened_decision_and_task_checks_1-4_looked_at_in_that_window,per-step_times_(AI_times)_in_spec-30-4_evidence_section

### DW-835: install.sh's 3860 s sum equals the code's timed waits with no margin: the weather restart's stop update waits WeatherStopWait twice and AfterInstall.Run's own production update has no term
- source: spec-30-20-give-the-install-s-waits-a-measured-basis-before-the-release.md | severity: med | fix-risk: high | footprint: in-story
- evidence: Ens.Director.UpdateProduction applies its timeout to the active-production lock and to the stop (weather stop up to 30+240+240 s, counted 80+240); AfterInstall.Run's UpdateProduction step (up to 80 s) is in no term; only the other four restarts' unused ~60 s each cover both
- 2026-12-17T05:37:36Z status=escalated owner=burndown by=cr note=keep 3860 s for the release (header now states zero margin), or count 2 x WeatherStopWait and the Run update (~4180 s)
- 2026-12-17T09:04:16Z status=routed owner=30-22-apply-the-planner-s-last-release-rulings-the-log-s-figure-li by=merge_gate note=Planner_ruling_2026-12-17(owner_delegation):ADOPT;Story_30.22
- 2026-12-17T13:40:49Z status=resolved-by:30-22-apply-the-planner-s-last-release-rulings-the-log-s-figure-li by=adjudication note=Planner_ruling_ADOPT_applied;pinned;mutations_recorded
- 2026-12-17T20:37:00Z by=lead note=superseded_figure:the_ceiling_is_4402_s_since_Story_30.23(U-287_KEEP);Run's_update_term_302_s

### DW-836: epic-30-context.md still states install.sh's 3060 s container wait after Story 30.20 raised it to 3860 s
- source: spec-30-20-give-the-install-s-waits-a-measured-basis-before-the-release.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: _bmad-output/implementation-artifacts/epic-30-context.md lines 24 and 34 say 3060 s; install.sh's default and header say 3860 s; the context feeds Story 30.5's plan
- 2026-12-17T05:37:42Z status=wontfix-accepted owner=30-20-give-the-install-s-waits-a-measured-basis-before-the-release by=cr note=reopen_if=Story 30.5's spec or a committed text states 3060 s as install.sh's current wait; regenerate context

### DW-837: The decision log's new figure lines (Planner ruling B) have no browser assertion: no Playwright test checks the figure line and its hidden screen-reader twin on a real entry
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: med | fix-risk: low | footprint: in-story
- evidence: web/browser/decision-log.spec.ts asserts no figure line; the component spec covers the template only
- 2026-12-17T07:38:49Z status=open owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=harvest note=QA: one browser assertion on a throwaway stack after an approve
- 2026-12-17T09:00:55Z status=resolved-by:30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=adjudication note=QA's_browser_test_asserts_the_figure_line,its_twin,place_and_ink_(light+dark);test-order_dependency_is_DW-841(escalated)

### DW-838: docs/details/52-lots.md still says 'Its data gives...' and 'task check 2 shows the whole command' after the command moved to 07-four-tasks.md
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: low | fix-risk: low | footprint: in-story
- evidence: the moved text was kept word for word; its references now point at a command that is elsewhere
- 2026-12-17T07:38:50Z status=open owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=harvest note=QA: the smallest true wording (e.g. name where the command now is); veto text
- 2026-12-17T08:31:33Z occurrence=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked
- 2026-12-17T09:00:55Z status=decision-pending owner=burndown by=adjudication note=human=Planner(owner's_delegate_for_30.19):moved_text_stays_word_for_word(brief);proposal=QA's_wording_kept_in_the_spec's_Review_Findings(a_pointer_to_'The_four_tasks'_and_'The_data_of_its_answer_gives')
- 2026-12-17T09:04:16Z status=routed owner=30-22-apply-the-planner-s-last-release-rulings-the-log-s-figure-li by=merge_gate note=Planner_ruling_2026-12-17(owner_delegation):ADOPT;Story_30.22
- 2026-12-17T13:40:49Z status=resolved-by:30-22-apply-the-planner-s-last-release-rulings-the-log-s-figure-li by=adjudication note=Planner_ruling_ADOPT_applied;pinned;mutations_recorded

### DW-839: The decision log shows a confirmed job's and a minimum-days change's figure twice: their effect sentence is built from the same lines that the new figure lines render
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: med | fix-risk: med | footprint: in-story
- evidence: Flow/Confirm.cls EffectText and Flow/MinimumDays.cls build the effect from the figure lines; log-entry.component.html renders them again under it (QA's browser test reads these two entries)
- 2026-12-17T08:31:19Z status=decision-pending owner=burndown by=cr note=product call: recommend figure lines only for an entry that names its decision; the fix alters ruling B's AC rendering
- 2026-12-17T09:04:16Z status=routed owner=30-22-apply-the-planner-s-last-release-rulings-the-log-s-figure-li by=merge_gate note=Planner_ruling_2026-12-17(owner_delegation):ADOPT;Story_30.22
- 2026-12-17T13:40:49Z status=resolved-by:30-22-apply-the-planner-s-last-release-rulings-the-log-s-figure-li by=adjudication note=Planner_ruling_ADOPT_applied;pinned;mutations_recorded

### DW-840: docs/images/decision-log.png shows no figure line, against its alt text, until the Planner retakes it, and no release check gates the retake
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: the committed 1280x460 image shows the stop-buying entry with no before-and-after line; release-check.sh checks only the PNG signature; Story 30.5's list does not name the retake
- 2026-12-17T08:31:19Z status=decision-pending owner=burndown by=cr note=human=Planner retakes decision-log.png with the figure lines; Story 30.5 confirms it before go-public
- 2026-12-17T12:03:18Z status=resolved-by:30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=owner note=Planner_retook_decision-log.png_from_ba79c424(1280x500;shows_the_figure_line_'Value_on_order_for_covered_parts:_$415,894.50_->_$72,437.00');committed;alt_text_true

### DW-841: The browser figure-line tests read log entries that earlier tests of the serial describe make (Confirm, Settings, the Approve): run alone or reordered they fail
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: med | fix-risk: high | footprint: in-story
- evidence: web/browser/decision-log.spec.ts:390-422 sits in the serial describe; withFigures >= 2 needs the tests at :264 and :282; it fails loudly, never falsely green
- 2026-12-17T08:31:19Z status=escalated owner=burndown by=cr note=the entries are one-shot between resets: a self-contained test needs a reset of its own
- 2026-12-17T09:04:16Z status=wontfix-accepted by=merge_gate note=Planner_ruling_2026-12-17:accepted_as_a_known_test-order_dependence(the_log_entries_it_reads_can_be_made_once_between_resets);no_change_before_the_release;reopen_if=the_figure-line_browser_test_fails_when_run_alone_in_CI

### DW-842: README text calls the task figures the README's after they moved to the task pages in docs/details
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: med | fix-risk: med | footprint: in-story
- evidence: 03-five-minutes-as-sam.md:10 and 10-install.md:44 say this README's figure, tour step 5 the README's figures; the task 1-4 expected markers now sit in docs/details 51, 52, 53 and 58
- 2026-12-17T08:31:32Z status=by-design owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=cr note=owner brief keeps 03 byte-identical; tour step 5 is U-280 text; reopen only by an owner text ruling

### DW-843: The 19 link-back lines open the README at its top, not at More detail
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: low | fix-risk: low | footprint: in-story
- evidence: BACK is [Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md) on line 3 of each moved doc
- 2026-12-17T08:31:33Z status=by-design owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=cr note=the spec fixes BACK's exact text; reopen by spec amendment (README.md#more-detail)

### DW-844: With the Superset part in docs/details, the README no longer says that ./install.sh starts Superset, pins a second port and downloads from Docker Hub and PyPI
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: low | fix-risk: low | footprint: in-story
- evidence: docs/details/15-superset.md:5 holds it; 10-install.md names Docker, one free host port and github.com; 09-online-demo.md:3 names Superset unintroduced
- 2026-12-17T08:31:33Z status=by-design owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=cr note=the owner's brief moves Superset to the detail pages and allows no new README text; More detail links it

### DW-845: The log entry's figure lines repeat the option block's two-span Effect-line markup, a third copy beside approve-notice
- source: spec-30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked.md | severity: low | fix-risk: med | footprint: in-story
- evidence: log-entry.component.html:18-22 against option-block.component.html:18-19; a shared component would touch both decision templates
- 2026-12-17T08:31:33Z status=wontfix-accepted owner=30-19-make-the-readme-a-two-minute-read-with-the-detail-in-linked by=cr note=reopen_if=a fourth template renders an Effect line with the shown and spoken spans

### DW-846: ShippingRuleCase.ClearKpi: the branch that leaves the KPI's issues in place when EndClosedUnder fails has no test
- source: spec-30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead.md | severity: low | fix-risk: low | footprint: in-story
- evidence: forcing EndClosedUnder to fail on a stack is costly (implement stage)
- 2026-12-17T10:58:10Z status=open owner=30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead by=harvest note=QA: a cheap way (a stubbed failure) or wontfix-accepted with a probe
- 2026-12-17T11:59:23Z status=resolved-by:30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead by=adjudication note=TestClearKpiLeavesTheIssuesInPlaceWhenTheEndOfAnAnalysisFails_via_ShippingRuleEndFails(EndOneClosedUnder_override),both_mutations_red

### DW-847: ShippingRuleCase subclasses: after ClearRaised gives up, ListsCase's Clean still deletes the issues the give-up left in place, under their running analyses
- source: spec-30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: OnAfterAllTests runs ClearRaised, then ListsCase.OnAfterAllTests, whose Clean (ShippingRuleCase.Clean and the subclass's own) runs ClearIssues on its KPIs with no wait; the next class's OnBeforeAllTests does the same
- 2026-12-17T11:58:03Z status=wontfix-accepted owner=30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead by=cr note=reopen_if=a subclass give-up is followed by a later class failing on the deleted analysis (DW-510 line or item restart)

### DW-848: ShippingRuleCase.EndClosedUnder ends the DW-774 state without a trace, so a green release run cannot show that the state recurred and was ended
- source: spec-30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead.md | severity: low | fix-risk: med | footprint: in-story
- evidence: EndClosedUnder drops EndAnalysis's open and reopened; a class method cannot LogMessage and tier.sh collects LogMessage of test methods only, while EndRunning logs the same case per test
- 2026-12-17T11:58:09Z status=wontfix-accepted owner=30-21-make-the-minimum-days-cleanup-wait-for-its-analysis-instead by=cr note=reopen_if=the Planner or 30.5 needs proof that the closed-under state occurred and was ended on the release run

### DW-849: ci/release-check.sh passes a contract bundle whose openapi is a number (3.1), since str() turns it into the text 3.1
- source: spec-30-22-apply-the-planner-s-last-release-rulings-the-log-s-figure-li.md | severity: low | fix-risk: low | footprint: in-story
- evidence: release-check.sh:90 tests str(d.get('openapi','')).startswith('3.1'); the bundle comes only from ci/contract.py bundle, which copies common.json's string openapi '3.1.0' (contract.py:274)
- 2026-12-17T13:31:18Z status=wontfix-theoretical owner=30-22-apply-the-planner-s-last-release-rulings-the-log-s-figure-li by=cr note=real if contract/common.json's openapi were written as a JSON number; contract.py's own check has the same str() form

### DW-850: ci/instance-changed.sh lists release-tree.sh and release-check.sh but not the new public-check.sh (tier-2 gating gap on ci-check pushes)
- source: spec-30-5-release-freeze-publish-the-ipm-package-write-the-release-not.md | severity: low | fix-risk: low | footprint: in-story
- evidence: implement stage review
- 2026-12-17T16:07:07Z status=open owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=harvest note=QA: add it to the list with its pin
- 2026-12-17T17:41:09Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=QA_added_public-check.sh_to_instance-changed.sh_with_its_pin

### DW-851: The --tableau step that Story 30.5 adds to install-probes takes the Linux branch of ci/install-tier/tableau.sh (docker run --network host, JDBC to 127.0.0.1), which has never run: the local 151 s pass was on Docker Desktop (host.docker.internal)
- source: spec-30-5-release-freeze-publish-the-ipm-package-write-the-release-not.md | severity: high | fix-risk: low | footprint: in-story
- evidence: ci/install-tier/tableau.sh:43-48 picks host.docker.internal only under Docker Desktop; hosted ubuntu-24.04 takes the else branch; no hosted or Linux run of --tableau exists (DW-528 added the step); unverified, a red ends the one release run
- 2026-12-17T17:21:22Z status=decision-pending owner=burndown by=cr note=human=lead_before_the_hosted_run:keep_--tableau_(likely_works:docker-proxy_on_127.0.0.1)_or_decision_5_fallback(drop_step+term,timeout_154)
- 2026-12-17T17:41:09Z status=wontfix-accepted by=merge_gate note=lead_ruling_2026-12-17:spec_decision_5_applied_before_the_one_hosted_run(the_Linux_--network_host_branch_never_ran;a_red_ends_the_only_run);--tableau_off_hosted,timeout_back_to_154;DW-528_post-contest reopen_if=a_Tableau_install_defect_is_reported_or_a_later_hosted_run_has_budget

### DW-852: The terms scan of U-283's condition reads the release tree only: the history that stays public (main's 27 commits under release-commit --onto origin/main, and every other remote branch) holds the build's records as written and is scanned for no term
- source: spec-30-5-release-freeze-publish-the-ipm-package-write-the-release-not.md | severity: med | fix-risk: med | footprint: in-story
- evidence: ci/terms-scan.py takes folders of the release tree; ci/public-check.sh history scans blobs for machine paths, secret forms and reference source only; procedure step 12 now states this (code review 2026-12-17)
- 2026-12-17T17:21:22Z status=decision-pending owner=burndown by=cr note=human=Contest_Planner:extend_the_terms_scan_to_the_published_history,or_rely_on_--orphan_and_branch_deletion_at_step_7/12
- 2026-12-18T00:37:02Z occurrence=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=after --orphan and step 13: Actions runs, 52 artifacts (25 pre-redaction trees), commits by id, re-pushed branches
- 2026-12-18T01:36:30Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=owner note=owner_via_Contest_Planner_2026-12-17T18:22Z('Go_ahead_with_your_recommendations.'):step_7_--orphan_only+remote_branches_but_main_deleted_before_the_flip(procedure_steps_7,13);the_review's_occurrence(Actions_runs_and_artifacts,commits_by_id,re-pushed_branches)_goes_to_the_owner's_step_list_as_inbox_item

### DW-853: The release procedure builds main from the head the green release run checked (09336225), but the story's run records, tested-on paragraph and procedure changes are commits after that head
- source: spec-30-5-release-freeze-publish-the-ipm-package-write-the-release-not.md | severity: med | fix-risk: low | footprint: in-story
- evidence: docs/release/procedure.md:5 and steps 2 and 7 name the head a green run checked; git diff --name-only 09336225..HEAD lists docs/, ci/tests/, python/tests/ and _bmad-output/ files only
- 2026-12-18T00:37:02Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=decide before step 7: a later head changing docs, records and tests only (git diff --name-only check) or a run on it
- 2026-12-18T01:35:52Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=rework_1(c7aadd07)+re-review:procedure_names_the_run_head_09336225;a_later_head_only_with_docs/_bmad-output/ci/tests/python/tests_diff,no_README_command_block_change,local_tier1+release-tree+terms_scan;pinned(test_release_docs);veto_U-291

### DW-854: After the --orphan release the procedure gives no route for a later commit to main (README rows after the code freeze, the IPM and demo rows after step 8), and test_release_docs.py refuses --onto anywhere
- source: spec-30-5-release-freeze-publish-the-ipm-package-write-the-release-not.md | severity: med | fix-risk: low | footprint: in-story
- evidence: procedure's code-freeze section promises README commits until December 27 (spine Deferred row 841); check_orphan_release fails on any '--onto'; ci/release-commit.sh --onto origin/main is the tool's route
- 2026-12-18T00:37:02Z status=routed owner=30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=cr note=Part C: write the --onto origin/main route with the terms scan and public check, and narrow the ban to step 7
- 2026-12-18T01:35:52Z status=resolved-by:30-5-release-freeze-publish-the-ipm-package-write-the-release-not by=adjudication note=rework_1+re-review:README-only_route_to_main(checkout-index_tree_outside_the_clone,release-commit_--onto,no_fetch,normal_push)_run_end_to_end_in_scratch;--onto_ban_kept_off_step_7;pinned

### DW-855: Release notes: no test pins the intro version or the published 'What changed in 1.0.1' section; the upgrade bullet names only a 1.0.0 volume though 1.0.2 refuses a 1.0.1 volume too
- source: _bmad-output/implementation-artifacts/spec-30-24-take-in-the-published-1-0-1-changes-and-move-the-version-to.md | severity: low | fix-risk: low | footprint: in-epic
- evidence: docs/release/notes.md opening sentence + upgrade bullet; no pin in python/tests/test_release_docs.py
- 2026-12-19T17:52:05Z status=routed owner=30-27-place-the-owner-approved-readme-pass-of-december-19 by=harvest note=the 1.0.2 notes placement (30.27) closes it
- 2026-12-20T07:00:12Z status=resolved-by:30-27-place-the-owner-approved-readme-pass-of-december-19 by=adjudication note=placed_and_pinned_in_30.27

### DW-856: docs/release/procedure.md still walks the 1.0.0 release (tag, publish, GitHub release and redeploy name v1.0.0/1.0.0) and line 226 calls the IPM and Online Demo rows not yet placed; no 1.0.2 story moves it
- source: spec-30-24-take-in-the-published-1-0-1-changes-and-move-the-version-to.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: procedure.md:88-89,98,106,166,186,191 name v1.0.0 (pinned by test_release_docs.py:49,73,240,258,380); :226 is false since v1.0.1 (NOT_YET_PLACED = []); module.xml is now 1.0.2
- 2026-12-19T18:04:46Z status=escalated owner=burndown by=cr note=owner-only: the 1.0.2 release route (tag, publish, redeploy) is the owner's text; 30.24's spec keeps the file

### DW-857: Tested on says release run 50167149289 installed 'the release tree, with the steps this release switches on'; for 1.0.2 no hosted run is planned, so the sentence would claim a run of a tree it never installed
- source: spec-30-24-take-in-the-published-1-0-1-changes-and-move-the-version-to.md | severity: med | fix-risk: med | footprint: in-epic
- evidence: docs/details/41-tested-on.md:13, pinned word for word by ci/tests/tested-on.test.sh:282; that run installed a pre-1.0.2 tree; 30.25-30.32 change code and this batch runs local gates only
- 2026-12-19T18:04:49Z status=routed owner=30-27-place-the-owner-approved-readme-pass-of-december-19 by=cr note=30.27 places 'How it was tested', which cites this page: a 1.0.2 run's id or Planner-approved wording
- 2026-12-20T07:00:12Z status=resolved-by:30-27-place-the-owner-approved-readme-pass-of-december-19 by=adjudication note=placed_and_pinned_in_30.27

### DW-858: test_readme_whole_entry keeps its not-yet-placed machinery after the last rows are placed: a dead check_bonus branch, a stale comment, and two mutants that no longer pin repeat detection or check_placed's LATER_ROWS loop
- source: spec-30-24-take-in-the-published-1-0-1-changes-and-move-the-version-to.md | severity: low | fix-risk: low | footprint: in-story
- evidence: python/tests/test_readme_whole_entry.py:70-74,335-337,386-387,830 (byte-identical to v1.0.1): weakening '<= last' to '< last' or deleting lines 335-337 leaves test_b and test_c green (verification-gap probe)
- 2026-12-19T18:04:53Z status=wontfix-accepted owner=30-24-take-in-the-published-1-0-1-changes-and-move-the-version-to by=cr note=AC 1 holds the file to v1.0.1's bytes; reopen_if=a story edits this test file or check_bonus/check_placed

### DW-859: EXPERIENCE.md's sign-in, decision-detail and log-entry rows do not list Story 30.26's issue line or the sign-in line under the title
- source: spec-30-26-name-the-product-s-issue-behind-each-decision-and-say-what-o.md | severity: low | fix-risk: low | footprint: out-of-footprint
- evidence: EXPERIENCE.md:116,363,420,568 list each surface's parts without the new lines; 30.26's spec forbids editing EXPERIENCE.md
- 2026-12-19T21:06:22Z status=wontfix-accepted owner=30-26-name-the-product-s-issue-behind-each-decision-and-say-what-o by=cr note=reopen_if=a later plan or picture brief builds against these rows' parts lists; the lead may amend them (Rule 5)

### DW-860: Addendum row E-262 still says proxy.test.sh all 740 after the dashboard states were re-recorded (742); demo-burndown-run.test.sh DW-82 check red
- source: _bmad-output/implementation-artifacts/spec-30-28-make-the-iris-bi-dashboard-s-charts-read-honestly.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: ci/tests/demo-burndown-run.test.sh DW-82; addendum.md:404
- 2026-12-20T02:05:11Z status=open owner=30-28-make-the-iris-bi-dashboard-s-charts-read-honestly by=harvest note=lead fixes the planning row (Rule 5 tier 1)
- 2026-12-20T02:05:11Z status=resolved-by:30-28-make-the-iris-bi-dashboard-s-charts-read-honestly by=adjudication note=lead_amended_addendum_E-262_740->742;demo-burndown-run.test.sh_0_FAIL

### DW-861: Demo proxy: the deselect-refresh broker state is allowed for the on-time widget only (seen in 1 of 15 recorded sessions); a rare deselect click on another dashboard widget could be refused on the demo
- source: _bmad-output/implementation-artifacts/spec-30-28-make-the-iris-bi-dashboard-s-charts-read-honestly.md | severity: med | fix-risk: med | footprint: out-of-footprint
- evidence: demo/broker-states.json refresh-182-deselected; forced-deselect sessions for every widget passed the rule
- 2026-12-20T02:05:12Z status=escalated owner=burndown by=harvest note=for the Contest Planner: the demo suite after the 1.0.2 deploy is the check
- 2026-12-20T02:39:24Z occurrence=30-28-make-the-iris-bi-dashboard-s-charts-read-honestly note=cr: click lists pin supplied figures; after an Approve moves a bar a cold-load click is refused (1.0.1: all refused)
- 2026-12-20T04:00:29Z occurrence=30-28-make-the-iris-bi-dashboard-s-charts-read-honestly note=cr-rr1: grid clicks now start on selected charts; spec evidence on forced deselects conflicts

### DW-862: IRIS BI on-time chart: hovering a bar shows the share to two decimals (59.55) where the tile shows one (59.6%); the viewer's FormatValue drops the column's '#.#' format
- source: spec-30-28-make-the-iris-bi-dashboard-s-charts-read-honestly.md | severity: med | fix-risk: high | footprint: in-story
- evidence: %DeepSee.Component.pivotTable.FormatValue sets the format from the row label after the column, so %ZEN.SVGComponent.chart.getToolTipInfo falls back to two decimals; the recorded refresh states hold 59.55 and 63.70; on the supplied data each rounds half up to the tile's share
- 2026-12-20T02:39:27Z status=escalated owner=burndown by=cr note=for the Contest Planner: U-300 approved one decimal; the fix is ROUND in the MDX plus re-recorded broker states

### DW-863: IRIS BI chart 'Stock expiring within 3 weeks' shows every expiry status under the tile's title, labeled by member keys (Expired, Later, Within21)
- source: spec-30-28-make-the-iris-bi-dashboard-s-charts-read-honestly.md | severity: med | fix-risk: high | footprint: in-story
- evidence: Dashboards.cls: the expiring pivot selects [Expiry].[H1].[Status].Members (Expired 5,091, Later 53,123, Within21 64,569 units); the widget title is the tile's name by the names rule; the captions come from OcuDocket.BI.Inventory, which the story may not change
- 2026-12-20T02:39:30Z status=decision-pending owner=burndown by=cr note=for the Contest Planner: a chart title of its own or readable member captions; either re-records broker states

### DW-864: Story 30.32 (A5: purchase order number column in 'See the lines'; lines still offered on an approved decision) dropped from 1.0.2 by the Contest Planner's Amendment 1 (owner's delegate): no work delivered
- source: epics.md (removed block 30.32) | severity: low | fix-risk: low | footprint: in-epic
- evidence: brief Amendment 1, 2026-12-20 02:55Z; mock judging expert C8
- 2026-12-20T04:02:01Z status=open owner=burndown by=x0 note=dropped scope, for after 1.0.2
- 2026-12-20T04:02:01Z status=dropped by=owner note=Amendment1_owner_delegate;no_delivered_work;for_a_later_release

### DW-865: tableau-late-shipments.png (the Planner's copy) shows Tableau's Abc placeholder column in both text tables, cut-off date cells and half-cut last rows
- source: spec-30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida.md | severity: med | fix-risk: low | footprint: out-of-footprint
- evidence: Seen by three layers and the reviewer: a fifth column of Abc in every row, dates cut (Sunday, November 22, 20..); OcuDocket.twb:348,395 put every field on Rows and none on Text
- 2026-12-20T04:56:07Z status=decision-pending owner=burndown by=cr note=human=Planner: retake in Tableau Desktop without the Abc column and with whole dates, re-pin the sha, or accept
- 2026-12-20T04:59:06Z status=wontfix-accepted by=owner note=Planner(via_orchestrator_2026-12-19):'Abc'_column_is_how_the_shipped_workbook_draws;not_a_defect;bi/tableau_out_of_scope_for_1.0.2;picture_goes_in_as_is;reopen_if=Planner_retakes_in_Tableau_Desktop

### DW-866: feed-health-errors.png shows failed attempts with no word that the install pointed the weather feed at an address that never resolves
- source: spec-30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: Picture: Attempts 2, Errors 2, No answer 2, from the stack default https://weather-source.invalid (spec Boundaries); drafts.md leaves that sentence to the build team
- 2026-12-20T04:56:07Z status=routed owner=30-27-place-the-owner-approved-readme-pass-of-december-19 by=cr note=30.27 places it in 59-feed-health.md: add a sentence on the .invalid source (veto item) or decline with reason
- 2026-12-20T07:00:12Z status=resolved-by:30-27-place-the-owner-approved-readme-pass-of-december-19 by=adjudication note=placed_and_pinned_in_30.27

### DW-867: The five pictures 30.27 links, and the Tableau sha, have no committed signature, size or sha check; check_links tests only that each file exists
- source: spec-30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida.md | severity: med | fix-risk: low | footprint: in-epic
- evidence: check_images and ci/release-check.sh:78-85 loop over the three screenshots only; check_links uses os.path.exists (test_readme_layout.py:170)
- 2026-12-20T04:56:07Z status=routed owner=30-27-place-the-owner-approved-readme-pass-of-december-19 by=cr note=30.27 edits test_readme_layout.py: extend check_images to the linked pictures and pin the Tableau sha (Rule 2)
- 2026-12-20T07:00:13Z status=resolved-by:30-27-place-the-owner-approved-readme-pass-of-december-19 by=adjudication note=placed_and_pinned_in_30.27

### DW-868: sco-production-items.png is 1160 px wide at scale 1, so at the 830 px README column its item names are about 9 px, the smallest text of the nine
- source: spec-30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida.md | severity: low | fix-risk: med | footprint: in-story
- evidence: 830 px downscales viewed by the reviewer, the auditor and verification-gap: every item name legible; QA condition (5) pass, the smallest
- 2026-12-20T04:56:07Z status=wontfix-accepted owner=30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida by=cr note=reopen_if=the Planner or a judge reports the item names unreadable at the README width

### DW-869: sco-issue-options.png: ids 13-15 appear only in the ActionScenario caption, the options show twice, and the picture is about 2,120 px tall at 830 px
- source: spec-30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida.md | severity: low | fix-risk: med | footprint: in-story
- evidence: The GET's scenarios carry no ids; Decided in-stage (1) records why the WHERE lists ids; the task block links by workflowId 33; a fix needs a new read and a caption change
- 2026-12-20T04:56:08Z status=wontfix-accepted owner=30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida by=cr note=reopen_if=the Planner asks for the option rows tied to the analysis in the frame, or for a shorter picture

### DW-870: sco-issue-options.png wraps long JSON string values back to column 0 (2027", on its own line), so those lines read like broken JSON
- source: spec-30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Seen in the rootCauseAnalysis and option 1-2 values: the renderer uses pre-wrap with no hanging indent
- 2026-12-20T04:56:08Z status=wontfix-accepted owner=30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida by=cr note=reopen_if=the picture is retaken for another reason (render with a hanging indent), or a reader reports it

### DW-871: README prose counts (five custom objects, nine issue KPIs, eight production items, 80 readings) are pinned to the words, not to the code or the data file
- source: _bmad-output/implementation-artifacts/spec-30-27-place-the-owner-approved-readme-pass-of-december-19.md | severity: low | fix-risk: med | footprint: in-epic
- evidence: docs/readme/02a-*.md, 05-bonus-table.md; no test derives them from src/ or data/
- 2026-12-20T05:57:21Z status=wontfix-accepted owner=30-27-place-the-owner-approved-readme-pass-of-december-19 by=harvest note=reopen_if=a story changes the custom objects, the issue KPIs, the production items or the weather sample

### DW-872: README 02a table, Task 4 row: the KPIs are 'shown as tiles and on an IRIS BI dashboard'; since Story 30.28 the dashboard charts the counts and amounts behind them
- source: spec-30-27-place-the-owner-approved-readme-pass-of-december-19.md | severity: low | fix-risk: low | footprint: in-story
- evidence: docs/readme/02a-how-it-uses-supply-chain-orchestrator.md:15 (owner-approved B1 text, placed word for word) vs src/OcuDocket/BI/Dashboards.cls:18-32 (the expiring widget charts units by status, not the share) and 58-warehouse-kpis.md:9 (U-300: 'charts the counts and amounts behind these figures'). Looser, not false. Proposed: 'KPIs over OcuDocket's own cubes, shown as tiles; an IRIS BI dashboard charts the counts and amounts behind them'
- 2026-12-20T06:51:37Z status=decision-pending owner=burndown by=cr note=Planner: keep the approved row or place the proposed words (evidence); not false today

### DW-873: The Planner's README-pass ruling 10 asks the build team to confirm that the demo check stays green through the demo's daily install; the repository cannot show it
- source: spec-30-27-place-the-owner-approved-readme-pass-of-december-19.md | severity: low | fix-risk: low | footprint: in-story
- evidence: gh run list (read at code review 2026-12-20): 12 demo-check runs from 2026-12-18T05:23Z to 2026-12-20T06:35Z, all success; whether any fell inside the demo host's daily install is not shown (the install time is on the demo host)
- 2026-12-20T06:51:42Z status=decision-pending owner=burndown by=cr note=human=Planner or owner: set the demo host's daily install time against the run times, then keep the badge in 04b or not

### DW-874: LogAreaTest's null-issueUid method feeds Api.Log.Shown an entry with no issueUid key, not the JSON null Store.DecisionLog.EntryOf gives it
- source: spec-30-26-name-the-product-s-issue-behind-each-decision-and-say-what-o.md | severity: low | fix-risk: low | footprint: in-story
- evidence: Api/Log.cls:62 tests %GetTypeOf("issueUid") = "string"; a check of '= "unassigned" or %IsDefined keeps LogAreaTest.cls:142-145 green while serving "" for a stored null
- 2026-12-20T10:41:19Z status=wontfix-accepted owner=30-26-name-the-product-s-issue-behind-each-decision-and-say-what-o by=cr note=reopen_if=src/OcuDocket/Api/Log.cls tests issueUid with anything but %GetTypeOf("issueUid") = "string"
