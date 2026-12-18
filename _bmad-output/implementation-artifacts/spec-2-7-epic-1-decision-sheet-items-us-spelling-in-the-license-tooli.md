---
title: 'Story 2.7: Epic 1 decision-sheet items: US spelling in the license tooling, the planning records'' wording, and the demo setting''s local name'
type: 'chore'
created: '2026-12-03'
status: 'done'
baseline_revision: '6b65f03289dfa404441031a472fea7fb679fce4c'
baseline_commit: '6b65f03289dfa404441031a472fea7fb679fce4c'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The Story 1.7 spec still states why the demo's settings exist, in the wording of the reason pattern, and is outside the DW-58 file list and the new scan.
    evidence: |-
      `_bmad-output/implementation-artifacts/spec-1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta.md` L199 matches the reason pattern. It is a committed file of a finished story, outside the lines this story may edit, and the repository goes public.
    location: >-
      _bmad-output/implementation-artifacts/spec-1-7-sign-in-with-the-platform-s-tokens-stay-signed-in-for-one-ta.md:199
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Three Epic 1 decision-sheet items that the owner decided in veto U-36: the license tooling's names use the British spelling "licence" against the owner-fixed US spelling (DW-35); older planning records and the handoff still say why the demo's two security settings exist, or call the shipped accounts blocked, beyond AR-106's level (DW-58); and under the demo setting `DemoSetting.Secure` and `Listed` leave out the local account's name, so `OCUDOCKET_USER` naming a shipped account, or a `sam` left by a local install, keeps a known password and stays off the password rule (DW-59).

**Approach:** Rename the files, key, npm script and output prefix to "license", update every caller, and add a static check that keeps the British spelling out of the repository's names and text (outside `_bmad-output/`, `_bmad/` and `.claude/`). Reword the named record lines to AR-106's level and extend the committed-text scan of `ci/tests/tier-checks.test.sh` to those files. Make `Secure` and `Listed` pass an empty local name, pinned on the `--demo` throwaway stack and by `DemoSettingTest`.

## Boundaries & Constraints

**Always:** The decisions of U-36 stand; this story only carries them out. Renames use `git mv`, so history follows. Every new or changed committed text uses US spelling, follows AR-106 (never says why the demo's settings exist, never calls an account blocked, never details a weakness), and contains none of the words `ci/tests/tier-checks.test.sh` keeps out of public text. The new checks hold the British word and the reason phrases only in a form that does not match itself (a split string or a base64-encoded pattern), and no PASS or FAIL line prints a matched word. `DemoSetting.Covered` keeps its pinned signature (`ci/seams.txt` L196); `ci/seams.txt` does not change. Stack, install-tier and tier 2 runs use throwaway stacks from `ci/stack.sh` only, with `TMPDIR` set to the session scratchpad. Rule 22 applies to every removal. `docs/handoff/` stays factual and claims nothing new.

**Never:** No edit under `demo/**` (Epic 18 owns it), `_bmad/**` or `.claude/**` (owner-only). No edit to the spine's AD-16 Prevents line, or to any other spine line (the spine's Stack row L563 is the lead's, see Design Notes). No edit under `_bmad-output/planning-artifacts/` except the DW-58 lines listed below. No change to what `licenses.mjs` checks or to any exception's values. No new dependency. Never run `Install`, `Secure`, `LiftRule` or an install-tier case on slot A. Never commit `web/node_modules` or any build output.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| License check after the rename (DW-35) | `cd web && npm run licenses` on the committed lockfile and `web/license-exceptions.json` | stdout `licenses: <n> lockfile packages hold the license rule, every dependency is pinned`, exit 0 | a finding prints `licenses: <finding>` on stderr, exit 1 |
| British spelling outside the excluded folders (DW-35) | a tracked or untracked, not ignored path, or a line of a text file, holding the British spelling (any case) outside `_bmad-output/`, `_bmad/` and `.claude/` | `ci/static-checks.sh` prints `FAIL <path>: its name uses the British spelling of license` or `FAIL <path>: line <n> uses the British spelling of license`, one line per path or line, and exits 1 | none |
| British spelling inside an excluded folder (DW-35) | the word in a file under `_bmad-output/` (and the real `_bmad/` and `.claude/` files) | no FAIL; `PASS no path or text outside _bmad-output/, _bmad/ and .claude/ uses the British spelling of license` | none |
| A reworded record regresses (DW-58) | one of the DW-58 files holds a kept-out word, or a phrase of the reason pattern | `ci/tests/tier-checks.test.sh` FAILs naming the file only | a DW-58 file that is missing is a FAIL, not a skip |
| A `sam` left by a local install, demo setting on (DW-59) | demo stack; an account named `Config.UserName()` with role `OcuDocket_User` and the README's password, made after the install with the rule lifted; then `DemoSetting.Secure()` | before `Secure` that name and password answer 200 on `/v1/status`; after it they answer 401, `Listed()` holds the name, and a password change of the account is refused with the rule's text | the account is deleted at the end of the step whatever the outcome |
| `OCUDOCKET_USER` naming a shipped account (DW-59) | `Covered(<the image's 9 accounts>, "", ...)`, which is what `Secure` and `Listed` now pass | `Admin` (as every image account but `CSPSystem`) is in `randomize` and in `listed` | none |

</intent-contract>

## Code Map

- `web/licence-exceptions.json` -- 14 package entries, each with the key `"licence"` (L5, L12, ... L108); the description and every value stay.
- `web/tools/licences.mjs` -- the license check: comments L2 and L9 name the file and the tool, L48 reads the exceptions file, L69 compares `entry.license` with `exception.licence` (twice), L82 and L84 print the prefix `licences:`. Exports `checkLicenses`, `allowedExpression`, `ALLOWED` (already US).
- `web/package.json` L17 -- `"licences": "node tools/licences.mjs"`.
- `web/tools/checks.test.mjs` -- L7 import from `./licences.mjs`; the exceptions file name at L277, L294, L342, L347, L370; `entry.licence` at L354, L357 and L359. Runs under `npm test` (`node --test tools/`).
- `ci/tests/web.test.sh` -- L53 step `npm run licences` and its name; `mutant` (L68-L76) runs `node "tools/$tool.mjs"`, called with tool `licences` at L94, L95, L96 and L102; L98 and L100 open the exceptions file by name. Runs `npm ci --ignore-scripts` itself when `web/node_modules` is missing or older than the lockfile (L40); `web/node_modules` exists in this worktree and is ignored.
- Read only: `.github/workflows/ci.yml` (no direct reference: its tier 1 step runs every `ci/tests/*.test.sh`), `web/package-lock.json` (no script names). No other file outside `_bmad-output/`, `_bmad/` and `.claude/` holds the British spelling (`git grep -i` at `79e791934894d2dcba2bf89778e33b03f76b83cc`).
- Not this story's, reported to the lead: `_bmad/custom/unattended.yaml` L29 (key `licences_allowed`; no script reads it), L44, L54, L55; `_bmad/custom/skill-rules.md` L73, L225, L231; `.claude/commands/epic-cycle.md` L151, L495; `.claude/IRIS-MCP-SKILLS.md` L9; spine `ARCHITECTURE-SPINE.md` L563 (Stack row "Third-party licences" names `web/licence-exceptions.json` and `web/tools/licences.mjs`).
- `ci/static-checks.sh` -- numbered checks with `pass`/`fail`, header bullets L4-L33, check 8 (L214-L227) lists files with `git ls-files --cached --others --exclude-standard`; ends `[ "$fails" -eq 0 ]`.
- `ci/tests/static-checks.test.sh` -- the base copy is the tracked and untracked, not ignored files in a temporary git repository (L27-L30); `mutant <name> <FAIL text> <command>` (L45-L58); the header lists every mutant.
- `ci/tests/tier-checks.test.sh` L229-L243 -- the committed-text scan: `$words` decoded from base64 (whole words, any case: the words AR-106 keeps out of public text), scanned over `$story` and the whole addendum; header line L18.
- DW-58 records (paths under `_bmad-output/planning-artifacts/`; `A=architecture/architecture-OcuDocket-2026-11-29`, `P=prds/prd-OcuDocket-2026-11-28`): `$A/addendum.md` L135 (E-64), L136 (E-65), L216 (E-112), L318 (section 5 row "The accounts the image ships"); `$A/reviews/reconcile-prd.md` L225; `$A/reviews/review-update-second-pass.md` L143; `$A/reviews/review-update-verify.md` L44, L45, L94, L130, L224; `$A/upstream-changes.md` L73; `$P/reconcile-handoff.md` L160; `$P/update-notes-2026-11-30.md` L104, L137; and `docs/handoff/ocudocket-bmad-handoff.md` L135. Outside these lines the files hold none of the kept-out words (checked at plan time).
- `ci/tests/addendum.test.sh` L182 -- `has(112, ...)` pins five strings of E-112; none is in the clause this story drops.
- `src/OcuDocket/Ops/DemoSetting.cls` -- class doc L1-L6 (names "the local account" among the accounts left out), `Secure` L78-L91 and `Listed` L94-L99 pass `##class(OcuDocket.Core.Config).UserName()` to `Covered` (L82, L97); `Covered` L101-L119 skips `local` when it is not empty (L115), and its doc L101-L104 names the local account. Callers: `Installer.Install` L93 (`Secure`) and L112 (`SetRule(Listed())`), `ci/install-tier/demo.sh` L696.
- `src/OcuDocket/Test/Ops/DemoSettingTest.cls` -- 8 `Test` methods; `Image()`, `Source(method)`; no security call, safe on slot A. `TestCoveredOnTheImagesAccounts` passes `"sam"` as `local`, which stays valid for `Covered`'s contract.
- `ci/install-tier/demo.sh` (764 lines; limit 1000) -- header L1-L31 lists the steps in order; `demo_sys`/`demo_sc` L80-L81 print the `RES` lines of a session; `http` (lib.sh L64) prints a status code; `$surl` the API base; L158 already signs in as `sam:ocudocket` (expects 401: no such account); `refusal_check "demo install"` ends at L203; the reload (L489 on) measures from its own reference time, and `accounts_check demo` there expects no `sam`.

## Tasks & Acceptance

**Execution:**
- `web/licence-exceptions.json` -> `git mv` to `web/license-exceptions.json`; rename the key `"licence"` to `"license"` in all 14 entries. -- DW-35
- `web/tools/licences.mjs` -> `git mv` to `web/tools/licenses.mjs`; L2 and L9 name `license-exceptions.json` and `tools/licenses.mjs`, L48 reads `license-exceptions.json`, L69 reads `exception.license` (both places), L82 and L84 print the prefix `licenses:`. Nothing else changes. -- DW-35
- `web/package.json` -- the script becomes `"licenses": "node tools/licenses.mjs"`, in the same place. -- DW-35
- `web/tools/checks.test.mjs` -- import from `./licenses.mjs`; the file name `license-exceptions.json` at the five places; `entry.license` at the three places. Test names and counts do not change. -- DW-35
- `ci/tests/web.test.sh` -- L53: `npm run licenses` in the command and the step name; the four `mutant` calls use tool `licenses`; L98 and L100 open `license-exceptions.json`. -- DW-35
- `ci/static-checks.sh` -- add check 9 and a header bullet: list paths with `git ls-files --cached --others --exclude-standard` and text lines with `git grep --untracked -I -n -i -E` (pathspec excluding `_bmad-output`, `_bmad` and `.claude`), with the pattern written as `licen[c]e` so the script does not hold the word; print the FAIL lines of the matrix, one per path and one per line, else the PASS line. -- DW-35
- `ci/tests/static-checks.test.sh` -- build the word from two parts (`w=licen; w=${w}ce`), so the test does not hold it. Add mutants: "a British spelling in a key" (a Python edit puts the word as the key of one entry of `web/license-exceptions.json`; expect `web/license-exceptions.json: line`), and "a British spelling in a path" (an untracked `web/tools/zz-$w.mjs`; expect `its name uses the British spelling of license`). Add one positive row: a copy with the word in `_bmad-output/zz-spelling.md` prints no FAIL of check 9. Update the header. -- DW-35 pin
- The DW-58 records -- reword exactly these lines (everything else in each line stays):
  - addendum L135 (E-64): the text cell's first sentence, with its parenthesis, is replaced, so the cell starts `Tested 2026-11-30. A password rule set in the system's security settings`; the rest stays.
  - addendum L136 (E-65): the text cell becomes `Tested 2026-11-30. With the limit on wrong passwords set to 0, the owner signed in every time in the one run that was tried`.
  - addendum L216 (E-112): the sentence starting `A good sign-in with the same account followed at once` ends there (its trailing clause that cites E-65 is dropped).
  - addendum L318: the "Turned down" cell becomes `Leaving them as shipped on the demo too`.
  - reconcile-prd L225: the quoted line's first sentence becomes `The installer leaves every predefined account as the image ships it.`
  - review-update-second-pass L143 becomes `- **L-21. Section 4.9, description, on the image's accounts.** Public text takes its wording from the PRD (section 6.3). Suggested row: "Section 4.9, description | The image's accounts | The image ships empty. Public text follows the PRD's section 6.3 on the image's accounts | AD-8, AD-16".`
  - review-update-verify L44: the second cell becomes `A password rule that stopped every attempt.`, and the third cell loses its last sentence. L45: the second cell becomes `The limit on wrong passwords set to 0.`, and the third cell loses its last sentence. L94: the second cell becomes `No (E-64).` L130 becomes `- No mechanism of the spine covered the accounts the image ships (E-64).` L224: the last item of the parenthesis (the predefined accounts with a quoted phrase) becomes `the predefined accounts`.
  - upstream-changes L73 becomes `| Section 4.9, description | The image's accounts, as the PRD described them | Public text follows the PRD's section 6.3 on the image's accounts | AD-8, AD-16 |`.
  - reconcile-handoff L160 becomes `- Ships empty, and the image's accounts: captured, PRD 4.9; the installer's duty is pointed to, addendum 5 (third row).`
  - update-notes L104 becomes `- **Row 42.** The clause on the image's accounts was removed. Nothing more about them was written into the PRD, which is public text at the release (section 6.3). Section 6.3 gained the public-text rule on the image's accounts.` L137 becomes `| The clause on the image's accounts | None. Section 6.3 has the rule. |`
  - `docs/handoff/ocudocket-bmad-handoff.md` L135 becomes `- Clear the forced password change on every predefined account (until then every REST call returns 401).` -- DW-58
- `ci/tests/tier-checks.test.sh` -- add `records=` (the seven planning files above and the handoff). Scan each with `$words` as the addendum is scanned; a missing record is a FAIL. Add a second pattern `$reasons`, decoded the same way from `YmxvY2soc3xlZCk/KCBbYS16XSspezAsM30gYWNjb3VudHM/fG5vdCAoaG9sZHxwcm90ZWN0KVthLXonIF17MCwzMH0gaW4gZXZlcnkgY2FzZXxvd25lciBvdXR8aG93IHdlbGwgdGhhdCBibG9ja3xhY2NvdW50IGxvY2s=` (at plan time it matches addendum L135, L136, L216 and L318, review-update-second-pass L143, review-update-verify L94 and L130, upstream-changes L73, update-notes L104 and the handoff's L135, and no other line of these files). Scan the records and the addendum with it (`grep -i -E`, not whole words). Neither the spec nor the test writes the decoded pattern in clear. PASS and FAIL lines name files only. Update the header (L18) and the scan comment (L229-L231). -- DW-58 pin
- `src/OcuDocket/Ops/DemoSetting.cls` -- `Secure` L82 and `Listed` L97 pass `""` as `local`. Class doc: the random password goes to every account but the web gateway's, the shared account and the service account. Under the demo setting no local account is made, so `Secure` and `Listed` leave no local account out. `Covered` doc: `local` is a name to leave out, or empty for none, which is what `Secure` and `Listed` pass. The signature does not change. -- DW-59
- `src/OcuDocket/Test/Ops/DemoSettingTest.cls` -- add `TestSecureAndListedLeaveNoLocalAccountOut`. `Source("Secure")` and `Source("Listed")` each hold `..Covered(accounts, "", .randomize, .listed)` and no `Config).UserName()`. `Covered(..Image() _ $ListBuild("demo", "ocudocket_service", "sam"), "", ...)` gives randomize `Admin,IAM,SuperUser,UnknownUser,_Ensemble,_PUBLIC,_SYSTEM,irisowner,sam`, and `listed` holds `sam` and `Admin`. 9 `Test` methods. -- DW-59 pin (unit)
- `ci/install-tier/demo.sh` -- after `refusal_check "demo install"`, add the step "a local account under the demo setting" from the matrix row:
  1. `demo_sc`: read the name with `##class(OcuDocket.Core.Config).UserName()` (`RES local <name>`), `LiftRule`, then in `%SYS` create that account (`Security.Users.Create`, role `OcuDocket_User`, the README's password `ocudocket`, namespace `SC`, enabled).
  2. Positive control from the host: `http` with `-u "<name>:ocudocket"` on `$surl/v1/status` answers 200.
  3. `demo_sc`: `Secure()` returns OK, and `$ListFind(Listed(), name) > 0`.
  4. The same sign-in now answers 401.
  5. `demo_sys`: a password change of the account is refused with the rule's text. Then delete the account, and print `RES delete 1`. If `Secure` returned an error, the step first sets the rule again with `SetRule(Listed())`, so the later steps find it on.

  The step prints two or three PASS lines (control; covered after `Secure`; deleted). Its FAIL lines say what differs, and no line prints a password. Add the step to the header's "In order:" list. -- DW-59 pin (throwaway stack)

**Acceptance Criteria:**
- Given the repository after the change, when `git ls-files` and `git grep -i` run outside `_bmad-output/`, `_bmad/` and `.claude/`, then no path and no line holds the British spelling. `npm run licenses`, `web.test.sh` and `checks.test.mjs` pass under the new names. (DW-35)
- Given the DW-58 records and the handoff, when `tier-checks.test.sh` runs, then none holds a kept-out word or a phrase of the reason pattern, and the AD-16 Prevents line is byte-identical to the baseline. (DW-58)
- Given a demo stack with a leftover local account, when `Secure` runs, then that account's known password no longer signs in and the rule lists and protects it. Given `DemoSettingTest` on slot A, then 9/9 pass. (DW-59)

### Review Findings

Code review 2026-12-03 (first review; full tier, layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 27 rows, 12 entries: high 0, medium 2, low 10. Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] Three lines of finished stories' specs stay above AR-106's level, and the reason scan does not reach the Story 1.7 spec (DW-104) [spec-1-7-…:199; spec-1-13-…:189, :420; ci/tests/tier-checks.test.sh:241] — medium; fix-risk low (three record lines and one path in a list); in-epic (`_bmad-output/implementation-artifacts/`, the lead directed the DW-104 line into this pass); spec-clear. The Story 1.7 line states why the demo's settings exist; the two Story 1.13 lines quote the addendum's old section 4 wording for the predefined accounts, the same wording this story removed from review-update-verify L224. Reword the three lines without quoting, and add the Story 1.7 spec to `records` (it holds no kept-out word, so both patterns scan it). The Story 1.13 spec is not added: its AR-106 rule statements hold a kept-out word.
- [x] [Review][Patch] The command-line test copies `licenseFixture`'s tree and its lockfile edit (Rule 2) [web/tools/checks.test.mjs:308, :274] — medium; fix-risk low (test-only); in-story; spec-clear. Extend: `licenseTree(t, mutate)` builds the tree and returns its root and web folder; `licenseFixture` and the command-line test both use it.
- [x] [Review][Patch] Check 9's exclusion of the three folders is pinned for text only, never for a path name [ci/tests/static-checks.test.sh:146] — low; fix-risk low; in-story; spec-clear. The excluded-folder row also plants a file whose name holds the word in each folder.
- [x] [Review][Patch] Comments and the header lag the review patches and QA's row [ci/install-tier/demo.sh:210; ci/tests/static-checks.test.sh:13, :143] — low; fix-risk low (comments); in-story; spec-clear. The demo step deletes the account when it made it; the excluded-folder row covers three folders; the header names QA's no-echo row.
- [x] [Review][Patch] The no-echo row's copy is not removed, unlike its sibling rows [ci/tests/static-checks.test.sh:141] — low; fix-risk low; in-story; spec-clear.
- [x] [Review][Patch] Check 9's name loop compares a C-quoted path (non-ASCII name) against the folder exclusion [ci/static-checks.sh:240] — low; fix-risk low (one option); in-story; spec-clear. `git -c core.quotePath=false ls-files`.
- [x] [Review][Patch] The reworded AD-17 line keeps a closing sentence that no longer follows from its first and claims more than the records support [reconcile-prd.md:225] — low; fix-risk low (one sentence dropped); in-story; spec-clear (the Design Notes allow wording changes under "no new claim").
- [x] [Review][Patch] The Verification check of the AD-16 Prevents line diffs the whole spine, so it fails since the lead's sanctioned Stack and Datasets edits [spec `## Verification`] — low; fix-risk low (tracking section); in-story; spec-clear. Scope the check to the Prevents line and record a mutation.
- [x] [Review][Patch] The new unit test's last message names `OCUDOCKET_USER`, though the call passes no local name [src/OcuDocket/Test/Ops/DemoSettingTest.cls:111] — low; fix-risk low (message text); in-story; spec-clear.
- [x] [Review][Defer] A local install after a demo install on the same instance stops at the local account, which the demo now lists [src/OcuDocket/Ops/Installer.cls:88] — low; fix-risk high (a fix lifts the rule on a non-demo install: security posture); out-of-footprint; spec-clear. deferred: `wontfix-accepted` (ledger).
- [x] [Review][Defer] Check 9 has no way to exempt a verbatim third-party text (an upstream license, a lockfile license string) [ci/static-checks.sh:233] — low; fix-risk low; in-story; not spec-clear (no such text exists today). deferred: `wontfix-accepted` (ledger).
- [x] [Review][Defer] The reason scan covers a fixed file list, not every committed file [ci/tests/tier-checks.test.sh:250] — low; fix-risk med (a repository-wide pattern would fail on future planning prose); in-story; spec-bound (the spec fixes the list). deferred: `wontfix-accepted` (ledger).

**Rejected:**
- `low` blind-hunter: the handoff line still lists a duty the architecture went another way on. A note there is new public text, and the spec fixes the line's wording and says the handoff claims nothing new.
- `low` blind-hunter / acceptance-auditor: the Auto Run Result's counts (202 tests, 68 PASS) and residual (2) predate QA and the lead's commit. The section covers its own pass (Rule 14), and the QA section records 203; editing it edits the spec.
- `low` blind-hunter: the demo step's rule restore prints nothing of its own. The restore runs only after `Secure` failed, which already FAILs the step; reporting it adds a branch.
- `low` blind-hunter / acceptance-auditor: the Boundaries say no FAIL line prints a matched word, while a path FAIL prints the path. The matrix requires the path, check 9's header states it, and the fix edits the spec.
- `false` acceptance-auditor: the spine changed beyond the lines the spec allows. Both rows changed in the lead's bookkeeping commit `fdc7a0b` (Rule 5 apply-and-report, Rule 20; `spine_updated`, lint ok), not in the story's diff. The stale check is the Verification entry above.
- `false` acceptance-auditor: the demo step deletes the account only when it made it. That is the first review's deliberate patch (a pre-existing account is never removed); the stale comment is patched above.
- `low` acceptance-auditor: a Rule 22 slip in the implement stage. A process event already in the cycle log; no file is affected.
- `low` edge-case-hunter: an exception entry without a license key passes against a lockfile entry without one. `checks.test.mjs` pins every exception's license value and check 9 rejects the British key; the spec forbids changing what `licenses.mjs` checks.
- `low` verification-gap / blind-hunter: the unit test's behavior half calls `Covered`, not `Secure` or `Listed`. `Secure` cannot run on slot A; the source assertions went red under the recorded mutation, `Covered`'s behavior is pinned, and the `--demo` step pins the runtime path (spec Design Notes).

## Spec Change Log

## Review Triage Log

### 2026-12-03 -- Review pass
- verdicts: 22 findings -- high 0, medium 3, low 17, false 2, maybe-false 0
- findings:
  - `[medium]` `[patch]` blind-hunter 1 / edge-case 2 / verification-gap (delete noise): the demo step deleted the local-name account even when it did not make it, which would remove a pre-existing account -- the delete now runs only when the step made the account (`lacct_made` is 1).
  - `[low]` `[patch]` blind-hunter 2 / edge-case 1: when the name or the rule lift cannot be read, the password rule could stay lifted for the later steps -- that branch now sets the rule again with `SetRule(Listed())`.
  - `[low]` `[patch]` blind-hunter 5 (exclusion part) / verification-gap: only `_bmad-output/` was pinned as excluded by a row the test builds itself -- the row now plants the word under `_bmad/` and `.claude/` too; mutation recorded in `## Verification`.
  - `[low]` `[reject]` blind-hunter 5 (case): both key and path mutants use lowercase -- check 9 uses `grep -i` and `git grep -i`, and the AC's behavior is held by the pattern; not worth more complexity.
  - `[low]` `[reject]` blind-hunter 3 / edge-case 3: the control account's password is the literal `ocudocket` -- the spec fixes it as the README's password; the `--demo` stack sets no `OCUDOCKET_PASSWORD`; guarding other names adds branches for a case the step never meets.
  - `[low]` `[reject]` blind-hunter 4: `Covered`'s `local` parameter is unused in production -- the spec keeps it because its signature is a pinned seam (`ci/seams.txt`), and its tests still pin its contract.
  - `[low]` `[reject]` blind-hunter 6: the reason scan is a keyword list over named files -- the spec fixes the pattern and the file list.
  - `[low]` `[reject]` blind-hunter 7: the reworded records lose detail -- the spec prescribes each wording at AR-106's level; the reconcile-prd line's second sentence was in the baseline.
  - `[low]` `[reject]` blind-hunter 8 / verification-gap 1: the new unit test reads source text -- it follows `TestSecureSetsTheRuleLast`; `Secure` cannot run on slot A; the behavior is pinned on the `--demo` stack with a recorded mutation.
  - `[low]` `[reject]` edge-case 4 / verification-gap 4: check 9 and the reason scan print PASS if git or grep itself fails -- the check's mutants prove the happy path, and every other check of the script reads git the same way.
  - `[low]` `[reject]` edge-case 5: a path with a colon is split wrongly in a FAIL line -- no path of the repository has one, and the FAIL still fires.
  - `[false]` `[reject]` edge-case 6: the key mutant uses sed, the spec says Python -- the edit puts the word as a key in a JSON entry and the test passes only on the expected FAIL text.
  - `[medium]` `[defer]` verification-gap 5: the Story 1.7 spec L199 matches the reason pattern and is outside the scan -- pre-existing, outside the lines this story may edit; recorded in `deferred:`.
  - `[low]` `[reject]` verification-gap 3: the `_bmad-output` row overlaps files the base copy already holds -- the planted untracked file adds the untracked case; harmless.
  - `[low]` `[reject]` verification-gap 6: spelling left in `_bmad/` and `.claude/` -- owner-only, recorded in the spec's Design Notes for the lead.
  - `[false]` `[reject]` verification-gap 8: `rm -rf "$spell"` in the committed test -- Rule 22 allows a committed `ci/` script to clean up its own throwaway folder, and the file already does so for two others.
  - Intent-alignment audit: descriptive, no finding (it notes the stack pin covers the local-install `sam` case and the unit test the shipped-account case, as the spec's Design Notes decide).


## Design Notes

**Decided in-stage:**
- The DW-35 check leaves out `_bmad/` and `.claude/`, as well as `_bmad-output/`, which the AC already names. The unattended policy makes both folders owner-only (agent instruction files), so no story may edit them. This narrows the AC's literal "no committed file outside `_bmad-output/`" to the files a story may change. The residual is in the Code Map: one key (`licences_allowed` in `_bmad/custom/unattended.yaml`, which no script reads) and prose lines. It goes to the lead, who lists it for the owner (`decisions_for_user`).
- The spine's Stack row L563 will name the two old file names after the rename. The prompt keeps planning records in scope for DW-58's rewording only, so the lead corrects the two names in its bookkeeping commit after this story (Rule 5 apply-and-report, a wrong file name; Rule 20 Stack row: memlog and `lint_spine.py`).
- The check scans text as well as names, keys and commands. This is stronger than the AC, and it matches the owner-fixed US spelling for every committed file. Today the scan holds no hit outside the excluded folders apart from the files this story renames.
- DW-58 covers every line of the named records that states the reason or calls the accounts blocked, not only the ledger's evidence lines. The extra lines are review-update-verify L44, L45, L94, L130 and L224, update-notes L104 and L137, and addendum L216. The AC's intent is the records' level, and the pin scans whole files. Rule statements at AR-106's own level stay: `prd.md` L905, `epics.md`, and review-update-check L27. The handoff edit is the one line. AD-16's Prevents line (spine L339) is left for the owner (U-36).
- DW-59 is pinned on the existing `--demo` stack: a direct `Secure()` call, the step the installer runs, after planting the local account. A second stack with `OCUDOCKET_USER` set would cost another install of about 4 minutes. The shipped-account case follows from the same empty argument and is pinned by `DemoSettingTest`. `Covered` keeps its `local` parameter, because its signature is a pinned seam.
- The wording in the I/O matrix and tasks is the proposed text. The implementer may adjust it while keeping the constraints: US spelling, AR-106, no kept-out word, no new claim.

**Rule 2 (extend, don't copy):** check 9 extends `ci/static-checks.sh`'s numbered checks and the `mutant` style of its test. The DW-58 scan extends the committed-text scan of `tier-checks.test.sh`, with the same base64 decode. The demo step reuses `demo_sc`, `demo_sys`, `http` and the rule text of `refusal_check`. The new `DemoSettingTest` method follows `TestSecureSetsTheRuleLast`'s `Source()` pattern. Nothing is copied.

**ADs:** AD-16 (the demo setting gives every account the image ships, apart from the web gateway's, a random password and lists it; the fix aligns the code with that Rule), AD-24 (the online demo), AD-18 and the spine's Stack row "Third-party licences" (the license tooling of `web/`, ruling U-6; values unchanged), AD-22 (tiers), AD-23 (`ci/stack.sh` only; seams unchanged).

**Integration ACs (Rule 1):** no new service or module. The existing consumers exercise the changes: `ci/tests/web.test.sh` (and CI's tier 1 step, which runs it) calls `npm run licenses` and the renamed tool; `Installer.Install` under the demo setting calls `Secure` and `SetRule(Listed())`, run on a real throwaway stack by `--demo`. Consumes: Story 1.4 (license tooling), Story 1.13 (demo setting), Story 2.6 (install-tier files). Consumed-by: none new. Epic 18's demo host and AD-24's release test rely on the demo setting covering every account.

**Ledger inbox:** DW-35 (rename tasks, check 9, AC 1), DW-58 (record rewording, scan, AC 2), DW-59 (`DemoSetting`, `DemoSettingTest`, `demo.sh` step, AC 3). None declined.

**Footprint extensions (Rule 11):** `web/{license-exceptions.json,package.json,tools/licenses.mjs,tools/checks.test.mjs}`, `ci/static-checks.sh`, `ci/tests/{static-checks,tier-checks,web}.test.sh`, `ci/install-tier/demo.sh`, `src/OcuDocket/Ops/DemoSetting.cls`, `src/OcuDocket/Test/Ops/DemoSettingTest.cls`, `docs/handoff/ocudocket-bmad-handoff.md`, and the seven planning records above. No `demo/**`. Epic 18's branch edits the addendum after L245 only (new rows and section 3), so its hunks do not touch L135, L136, L216 or L318. It adds no file with the British spelling.

**For the lead:** the planning-artifact edits make `epic-2-context.md` older than the planning folder, so re-run the pre-warm before Story 2.2's plan. Also see the spine row L563 and the `_bmad/`/`.claude/` residual above.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Run each command in its own foreground call with `timeout: 600000`, one stateful run at a time. A run that the harness moves to the background is waited for, never started again. To build a release tree of the working tree: `git add -A` under a `GIT_INDEX_FILE` in the scratchpad, `git write-tree`, then `bash ci/release-tree.sh "$D" --ref <tree>`. Use a fresh `cp -R` copy of it for each stack run.

**Commands:**
- (loop) `git grep -n -I -i 'licen[c]e' -- . ':(exclude)_bmad-output' ':(exclude)_bmad' ':(exclude).claude'` and `git ls-files --cached --others --exclude-standard | grep -i 'licen[c]e'` -- expected: no output.
- (loop) `(cd web && npm run licenses)` -- expected: exit 0, one line starting `licenses: `. `(cd web && node --test tools/)` -- expected: pass.
- (loop) `bash ci/static-checks.sh` -- expected: no FAIL, with the check 9 PASS line. Then, one call each: `bash ci/tests/static-checks.test.sh`, `bash ci/tests/tier-checks.test.sh`, `bash ci/tests/addendum.test.sh`, `bash ci/tests/signature.test.sh` -- expected: all pass. `python3 -I ci/signature.py print | diff - ci/seams.txt` prints nothing.
- (loop) The AD-16 Prevents line against the baseline (the whole spine differs since the lead's bookkeeping commit `fdc7a0b` changed the Stack and Datasets rows): `S=_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md; p='/^### AD-16/{f=1} f&&/^- \*\*Prevents:/{print; exit}'; git show 79e791934894d2dcba2bf89778e33b03f76b83cc:$S | awk "$p" > "$TMPDIR/ad16.base"; awk "$p" "$S" > "$TMPDIR/ad16.now"; test -s "$TMPDIR/ad16.base" && cmp "$TMPDIR/ad16.base" "$TMPDIR/ad16.now"` -- expected: exit 0 (review 2026-12-03: exit 0, 163 bytes). `bash -n ci/install-tier/demo.sh` -- expected: exit 0.
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of `OcuDocket.Ops.DemoSetting` and `OcuDocket.Test.Ops.DemoSettingTest`, then one `iris_execute_tests` call for `OcuDocket.Test.Ops.DemoSettingTest` -- expected: 9/9.
- (once) `bash ci/tests/web.test.sh` -- expected: pass, with the `npm run licenses` step and the four license mutants green.
- (once) `bash ci/install-tier.sh --tree <fresh copy of the after tree> --demo` -- expected: FAIL 0; the new local-account PASS lines present; the PASS count is the last recorded `--demo` count (48, Story 2.6) plus the new lines; `bash ci/stack.sh ls` lists none of its stacks.
- (once) `bash ci/tier.sh 2 --from <fresh copy of the after tree>` -- expected: `status_fails=0`, 34 classes, and one method more than Story 2.1's run (262 -> 263), no stack left.
- (once) every other `ci/tests/*.test.sh`, one call per file -- expected: pass.

**Shared surfaces:** the npm script name `licenses`, the file `web/license-exceptions.json` and its key, and the output prefix `licenses:` (`web.test.sh`, `checks.test.mjs`, the spine Stack row L563, which the lead updates); `ci/static-checks.sh`'s check list, which every story's run and `static-checks.test.sh`'s unchanged-copy row assert on (a file with the British spelling that a later merge adds, Epic 18's included, now fails it); the file list of `tier-checks.test.sh`'s committed-text scan; `DemoSettingTest`'s method count (8 -> 9) and the tier 2 total (262 -> 263); the `--demo` PASS count; the addendum rows E-64, E-65 and E-112 (the `has(112, ...)` strings stay). Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply each, observe red, revert with `git checkout --` or `cp`, check `git status --short`):**
- AC 1: put the British key back in one entry of `web/license-exceptions.json` -> `ci/static-checks.sh` check 9 FAILs naming the file and line, and `npm run licenses` exits 1. mutation: applied (the British key in the first entry of `web/license-exceptions.json`): `ci/static-checks.sh` printed a FAIL naming `web/license-exceptions.json` and line 5, and `npm run licenses` exited 1; reverted, `cmp` identical.
- AC 1 (excluded folders): drop `:(exclude).claude` from check 9's `git grep` in `ci/static-checks.sh` -> `ci/tests/static-checks.test.sh` goes red on the row "the British spelling under the excluded folders", whose FAIL line names the planted `.claude/zz-spelling.md` line 1. mutation: applied and observed red as stated; restored from a copy, `git diff --stat` for the file unchanged.
- AC 2: restore upstream-changes L73 to its baseline text -> `tier-checks.test.sh` FAILs naming that file; restore the handoff's L135 -> it FAILs naming the handoff (reason pattern). mutation: applied (both files restored to their baseline text from HEAD): `tier-checks.test.sh` exited 1 with a FAIL naming upstream-changes under the kept-out words and a FAIL naming upstream-changes and the handoff under the reason pattern; reverted, `cmp` identical.
- AC 3 (unit): `Secure`'s argument put back to `##class(OcuDocket.Core.Config).UserName()` on slot A -> `TestSecureAndListedLeaveNoLocalAccountOut` red. mutation: applied (Secure's argument back to the local name's lookup, loaded on slot A): the method failed on both source assertions; reverted and reloaded, 9/9 green.
- AC 3 (stack): a `--demo` run on a release tree built from the after index with HEAD's `DemoSetting.cls` (`git update-index --cacheinfo` with the baseline blob) -> the step's "covered after Secure" line FAILs (the README's password still answers 200). mutation: applied (release tree from the after index with HEAD's `DemoSetting.cls`): `--demo` FAILed once, `after Secure reads 'secure=1 listed=0', the sign-in answers 200`, and left no stack; the after tree gives FAIL 0.

**QA additions (QA):**
- `web/tools/checks.test.mjs` (QA): new test "licenses: the command line prints the "licenses:" line on stdout and exits 0, and a finding on stderr with exit 1" (pins the matrix row's stdout line and the `licenses:` stderr prefix; `node --test tools/` 203 pass). mutation: the stderr prefix of `web/tools/licenses.mjs` changed to the singular, and (separately) the stdout prefix changed to drop its colon -> the new test red each time; reverted, `cmp` identical.
- `ci/tests/static-checks.test.sh` (QA): new row "a line holding the British spelling is named by file and line, and no output line prints the word" (pins check 9's rule that a FAIL line never prints the matched line). mutation: check 9's line FAIL changed to append the matched text -> that row red; reverted from a copy, `git status --short` unchanged.
- `ci/tests/tier-checks.test.sh` (existing; missing-record FAIL, DW-58 row): mutation: `upstream-changes.md` moved out of the tree for one run -> FAIL "the record ... upstream-changes.md was not found"; moved back, `git status --short` unchanged.

**Review additions (code review 2026-12-03):**
- `ci/tests/static-checks.test.sh` (excluded-folder row, now also a file name holding the word in each of the three folders; AC 1). mutation: check 9's folder filter on names dropped from `ci/static-checks.sh` -> the row went red with one FAIL per planted name (68 PASS, 3 FAIL); restored from a copy, `cmp` identical.
- `ci/tests/tier-checks.test.sh` (the Story 1.7 spec added to the records; AC 2, DW-104). mutation: that spec put back to its HEAD text -> FAIL naming it under the reason pattern; restored from a copy, `cmp` identical.
- AC 2 (the AD-16 Prevents line, the scoped check under Commands). mutation: one character appended to the Prevents line in a scratch copy of the spine -> the check exits 1; the spine itself was not touched.
- `web/tools/checks.test.mjs` (the command-line test, now built on `licenseTree`). mutation: the stderr prefix of `web/tools/licenses.mjs` changed to the singular -> the test red (1 fail); restored, identical to HEAD.
- Results after the review patches: `ci/static-checks.sh` no FAIL (check 9 PASS); `static-checks.test.sh` 69 PASS 0 FAIL; `tier-checks.test.sh` 45 PASS 0 FAIL; `node --test tools/` 203 pass; slot A `DemoSettingTest` 9/9.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** the license tooling uses the US spelling (files, key, npm script, output prefix) with a new check 9 in `ci/static-checks.sh` that keeps the British spelling out of names and text outside `_bmad-output/`, `_bmad/` and `.claude/`; the named planning-record lines and handoff line are reworded to AR-106's level and pinned by two new scans in `ci/tests/tier-checks.test.sh`; `DemoSetting.Secure` and `Listed` pass an empty local name, pinned by `DemoSettingTest` (9 methods) and a new `--demo` step.

**Files changed:** `web/license-exceptions.json`, `web/tools/licenses.mjs` (renamed), `web/package.json`, `web/tools/checks.test.mjs`, `ci/tests/web.test.sh` (new names); `ci/static-checks.sh`, `ci/tests/static-checks.test.sh` (check 9 and its mutants); `ci/tests/tier-checks.test.sh` (record scans); seven planning records and `docs/handoff/ocudocket-bmad-handoff.md` (reworded lines); `src/OcuDocket/Ops/DemoSetting.cls`, `src/OcuDocket/Test/Ops/DemoSettingTest.cls`; `ci/install-tier/demo.sh` (new step).

**Review:** 22 findings, 0 high. Patched: 3 entries (1 medium, 2 low). Deferred: 1 (Story 1.7 spec text, medium). Rejected with reasons: see the triage log.

**Follow-up review recommended:** false (one medium entry patched, no high).

**Verification:** greps and path listing empty; `npm run licenses` 458 packages, `node --test tools/` 202 pass; `ci/static-checks.sh` no FAIL; `static-checks.test.sh` 68 PASS 0 FAIL after the patches; `tier-checks`, `addendum`, `signature`, `web` and every other `ci/tests/*.test.sh` pass (implement pass); spine diff empty; slot A `DemoSettingTest` 9/9; `--demo` after the patches FAIL 0, 51 PASS (48 plus 3), no stack left; tier 2 `status_fails=0`, 34 classes, 263 methods (implement pass, before the demo.sh and test-file patches, which touch no class).

**Residual risks / for the lead:** (1) the residual British spelling in `_bmad/` and `.claude/` (key `licences_allowed` and prose) is for the owner; (2) correct the spine's Stack row L563 (two old file names) after this story, then Rule 20; (3) re-run the epic-context pre-warm before Story 2.2's plan (planning records changed); (4) the deferred Story 1.7 spec line.
