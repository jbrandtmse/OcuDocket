---
title: "Simplifications to cut build time: OcuDocket"
status: final
created: 2026-11-30
updated: 2026-11-30
---

# Simplifications to cut build time: OcuDocket

A ranked list of requirements whose build and test cost is out of proportion to what they buy, each with a simpler version that still meets the entry's intent and the contest's requirements.

**Ruled on 2026-11-30.** The owner decided D-1 to D-4 and gave the rest to the Contest Planner to decide. The Planner took all 21 items, three of them with changes, and ruled on the six planning defects. The owner can overrule any of it. Section 5 has the rulings. The architecture spine has been updated to match, and `upstream-changes.md` lists what follows for the PRD and the UX documents, which have not been edited.

**Sources.** The architecture session's own review; an independent sweep of the PRD and both UX documents on 2026-11-30; two hands-on tests on the required image (the saved-copy reset and the token sign-in, both of which held); and the Contest Planner's advice.

**What every simpler version must still meet.** The four contest tasks done with the product features the contest names. The README and install rules. The bonuses in PRD section 7. The entry's point: decisions with real numbers that change the data through the product's issue flow and data API, plain statements of what the data cannot show, a decision log, no AI model, and a guide that takes a juror through one decision and the four tasks in about 5 minutes. A production-like feel, including a sign-in.

**Size of a saving.** Large: a story or more, or a multiplier on other stories. Medium: most of a story. Small: hours.

## 1. Already decided on 2026-11-30

The owner decided these. They are listed because several items below rest on them.

| | Decision | What it removes |
| --- | --- | --- |
| D-1 | The reset is a saved copy of the instance, restored. On the online demo it runs 5 minutes after the last change and no later than 30 minutes after the first change; while nothing has changed, nothing is restored. On a local install it is one command. | The rebuild in place, the one direct delete outside documented calls, the reset a visitor can ask for, the five-minute rule, the header's countdown and the 2-minute warning. Tested: the API answers about 7 seconds after the trigger, and a restored decision can be approved at once. |
| D-2 | Sign-in is one mode everywhere, the way OcuPilot does it: the Angular app's own sign-in screen, IRIS checking the password and issuing a token. The demo signs in with a shared account behind one button. | The mode with no sign-in, OcuDocket's own sign-in call and gate on the server, the cookie that told visitors apart, and running every test twice. Tested: it works with web application settings only, and takes no license unit. |
| D-3 | The as-of date is set at install. The default stays Friday, December 11, 2026. | The on-screen switch (FR-2), its view, its API calls and a second saved copy. The setting and the tests on both dates stay. |
| D-4 | Each decision is raised once between resets. | The cautious order's remainder returning as a new decision, a decision replaced when its recommended option changes, and approving again after a failed action. FR-10 has to change in the same edit: a decision whose action failed stays on the list, marked as failed, until the next reset. |

## 2. The ranked list

Ranked by the size of the saving, largest first. "Reverses" says whether the item undoes a decision the owner made.

### Large

**S-1. Test the main consequence of each requirement, not every consequence and every sentence.**
- Now: PRD section 5 asks for an automated test of every consequence a program can check. Section 4 has about 264 consequence bullets and the UX documents about 112 worded states.
- Simpler: each requirement has an automated test of its main consequence. Tested in full: the reference figures, each action with its all-or-nothing rule, the guide's route, and the README's install. A test names a state, not its sentence, except for wording marked Fixed.
- Given up: edge consequences are checked by reading, not by a program.
- Reverses: no single ruling; it rewrites one cross-cutting requirement.
- Recommendation: take it. It is a multiplier on every story.

**S-2. A later build step only adds surfaces. It never changes one that has shipped.**
- Now: shipped surfaces change form when a later step lands. The on-time tile lists six suppliers, then only the unreliable ones. "Humidity alert" becomes "Storm warning" in four places. The guide's finish has three forms. Settings rows vary by step.
- Simpler: a later step adds surfaces and never changes the wording, content or layout of one already shipped. The humid period is called a storm warning from step 1, and its row sits in the strip as soon as the strip exists (step 2a); step 4 adds only the soft goods figure.
- Given up: the on-time tile narrowing to the unreliable suppliers.
- Reverses: half of one owner ruling in the UX work (the tile).
- Recommendation: take it.

**S-3. The guide: eight steps, a "Next" line and its button, and little else.**
- Now: beyond the steps, the guide has a line pinned while scrolling, a "Next step" marker in five placements, eleven other "Next" states, a reroute when a reset is near, a four-case rule for which decision to name, a finish with "More to try" links, two rules for progress across resets, and a folded upright form.
- Simpler: the strip shows the eight steps, the "Next" line and its button. The marker shows on the named decision only. The guide names "stop buying" while it is open, then the first open decision, then the job "Remove expired stock", which also moves a figure. The finish says what was approved and that recommendations come from stated rules. Progress clears at any reset.
- Given up: the always-visible "Next" line and the tour after the finish.
- Reverses: several details the owner ruled on in the UX work. The 5-minute route, the rule that a step is done by what the person did, and the rule that the guide never approves all stay.
- Recommendation: take it. It also answers the Contest Planner's point about a juror who arrives on a used list.

**S-4. One designed width. No second layout for a tablet held upright.**
- Now: from 768 to 1023 pixels wide, twelve components take a second, stacked form, with its own measured first view and its own browser tests.
- Simpler: Sam's screen is designed for 1024 pixels and wider, which is a tablet on its side and a laptop. Narrower, it wraps, and one line says what it is made for.
- Given up: a tablet held upright as a designed layout.
- Reverses: part of "tablet first, as written", which names both orientations.
- Recommendation: take it.

**S-5. Cut Undo now, and keep a plain change of the minimum days in Settings.**
- Now: Undo (FR-45, build step 2b) replays an action backwards, marks the log, brings the decision back, asks again at a large amount, and needs a before-and-after test of every changed row for every action. It is the last thing that raises a decision twice, so it is the last reason for the "getting ready" state.
- Simpler: no Undo. A settled decision stays settled until a reset. Sam can still change the minimum days in Settings, which is the way back from a relaxed shipping rule; that change is logged and asks no question.
- Given up: taking back one approval without a reset. On the demo the list starts fresh 5 minutes after the last change.
- Reverses: yes. The owner chose Undo in the PRD (it is already in the part that is cut if time runs out).
- Recommendation: take it. With D-4 it removes the "getting ready" state from the product, which touches about 45 places in the UX documents, and it removes generations of a decision from the architecture.

### Medium to large

**S-6. A sentence is one plain string.**
- Now: the server returns each sentence as typed parts so the screen can bold figures inside it, underline the words a note affects, and fill clock times. Cents and the year show or hide by context, and lengths of time count from now.
- Simpler: a sentence is one string. A figure that must stand out is its own field. Dollars always show cents and dates always show the year. A clock time is its own field, shown as an absolute time.
- Given up: bold figures inside sentences and the dotted underline. An assumption note still sits beside the line it affects, so FR-6 holds.
- Reverses: no ruling. It changes one architecture decision and some DESIGN details.
- Recommendation: take it.

**S-7. A smaller second dataset.**
- Now: a generator inside the instance, a dataset that raises one decision of each of the five kinds, and expected values worked by a separate calculation.
- Simpler: a generator writes a dataset in the supplied layout from a seed and a snapshot date. One generated dataset is in the repository, installs with one setting, passes the row-count checks and shows a decision list. Tests compare its figures with a saved copy that is reviewed once.
- Given up: proof that every kind of decision arises on other data.
- Reverses: no. Bonus at stake: Build Your Own Dataset, 3 points, definition not yet published.
- Recommendation: take it, and re-read it when the bonus is defined.

**S-8. No assistant demonstration on the online demo.**
- Now: a separate service on the demo host with a model, a daily spending cap, a limit per visitor and an off switch (FR-46). It earns no bonus points.
- Simpler: the MCP server and its canned request stay as planned. A model appears in the video only.
- Given up: a visitor asking an assistant about the list on the demo.
- Reverses: yes. The owner chose to show a model on the demo as well as in the video.
- Recommendation: take it. It is in the step that is cut first in any case, and it is the only part with a running cost.

### Medium

**S-9. Task checks compare with the README's expected answer only.**
- Now: a task check shows the README's answer, the figure at the last reset, the figure now, and the action that changed it. That needs figures recorded at every reset and a stamp on each figure after every change.
- Simpler: a task check compares the figure now with the README's answer. Where an action has changed it, one sentence says the figure has changed since the list was last fresh.
- Given up: naming the action behind each change.
- Reverses: no.
- Recommendation: take it.

**S-10. One answer to a conflict, and a plain refresh.**
- Now: six worded states for things changed elsewhere (refused, settled elsewhere while open, no longer needed, a job conflict, an Undo conflict, a row changed or gone), a highlight on figures someone else changed, and banners.
- Simpler: a press on something already settled is refused with one message, and the home view shows, refreshed. The 5-second check reloads the open view when anything has changed.
- Given up: sentences saying who, when and which option, for two visitors who collide.
- Reverses: no.
- Recommendation: take it.

**S-11. One notice for a failure.**
- Now: a "no answer" state with later resolution for five actions, progress wording at 10 and at 30 seconds, each button replaced by a line when the server is unreachable, per-tile read failures, and first-load wording by kind of install.
- Simpler: one notice for anything that could not be loaded or done, with "Try again". After a press with no answer, it points to the decision log. One progress line, reworded once after 10 seconds.
- Given up: exact statements in rare failures. "Never a raw error" still holds.
- Reverses: no.
- Recommendation: take it.

**S-12. One list behind each decision.**
- Now: a link on every count, sum, share and forecast figure, three kinds of block, rows 25 at a time, and a week-by-week table for each part (FR-7).
- Simpler: each decision and job has one list: the rows its action changes, total first, all shown. A share shows its two counts beside it. The week-by-week table shows for "order short parts" only.
- Given up: opening the rows behind secondary figures.
- Reverses: no. The main number of every decision stays checkable.
- Recommendation: take it.

**S-13. A job is confirmed whole.**
- Now: a job's rows have checkboxes, its figures follow the selection, and a job with rows left stays open. The pack-first list has a Confirm that changes nothing.
- Simpler: Confirm applies to the whole list. The packaging lot stays excluded by rule, with its note. The pack-first list is a list with no Confirm.
- Given up: choosing individual lots or shipments.
- Reverses: no.
- Recommendation: take it.

**S-14. Native controls for keyboard and screen-reader use.**
- Now: twelve rules for where focus goes, composed accessible names, and five kinds of announcement.
- Simpler: every control is a native control with a visible focus ring. The large-amount step is a native dialog. A view takes focus on its title. Result notices are announced.
- Given up: focus returning to the control that opened a view. The size and contrast targets stay.
- Reverses: no.
- Recommendation: take it.

**S-15. Task checks belong to the guide.**
- Now: with the guide hidden, each task check becomes a plain view for Sam with other titles and no contest wording.
- Simpler: the four task entries and their checks are hidden with the guide. The dashboard gets an entry under Other views.
- Given up: Sam's four plain views. The KPI tiles and their definitions remain.
- Reverses: yes. The owner chose the two forms on 2026-11-29 and turned this alternative down.
- Recommendation: the owner's call. It is listed because the saving is real.

### Small to medium

**S-16. The screen follows the device's light or dark setting, with no control.**
- Given up: choosing against the device. Reverses part of an owner ruling.

**S-17. A settled decision opens read-only from one stored copy, without the rows behind its figures.**
- Given up: opening rows inside a past decision.

**S-18. "Value on order for covered parts" is read from the "stop buying" decision, not defined as a product KPI.**
- Given up: one KPI over a cube. SM-8's wording changes to name the task KPIs.

**S-19. A pack list is kept with its decision log entry, not as product records.**
- Given up: seeing the pack list through the product's data API. The chased mark stays that decision's change to product data. It bends the wording of PRD section 6.1.

**S-20. Only the color, type, spacing and radius tokens are generated from DESIGN. Its component entries are reference.**
- Given up: an automatic drift check on components.

### Small rules that add up (one ruling for the group)

**S-21.** Show all rows and all log entries, with no paging. Absolute times, not "3 hours ago". Drop the extra states of task checks 2 and 3. The health view covers the weather feed only. Working examples for the main API calls, with the contract published for the rest. No optional container for the MCP server. No pre-check of whether a dashboard can be opened; the busy page answers. Automated browser tests in Chromium, with Safari on an iPad and Firefox checked by hand at the rehearsal. Sizes built in rem, with text at 200% checked on one view by hand.

## 3. Planning defects the sweep found

These are not cuts. They need a fix whatever is decided above.

| | Defect | Fix |
| --- | --- | --- |
| P-1 | Nine of the 29 bonus points sit outside the must-ship steps. The health view (4 points) needs only step 1's feed records, yet it is behind step 3. The IPM package (2 points) is built in step 0, and only its publication is in step 3. | Move the health view up beside step 2a, and the publication of the package up as soon as the install is stable. |
| P-2 | The must-ship list has two decisions, and only "stop buying" moves a figure. After one visitor approves it, the guide sends the next to "keep the 3-week rule", whose result changes nothing. | The guide's fallback of S-3. |
| P-3 | With a two-line banner showing, the first view at 1024 by 768 overruns by 5 pixels, so FR-3 fails as written. | Keep banners to one line, or exempt them from the rule. |
| P-4 | FR-32 claims Windows through WSL 2, and no machine exists to rehearse it. | Say in the README that Windows through WSL 2 is untested, or find a machine. |
| P-5 | Two seams land later than their first user: the storm warning's 48-hour look-ahead (used by task 3, a setting only with step 4), and "longest delivery on record" (needed by a step 1 KPI, assigned to step 3). | Move both into the step 1 contract story. |
| P-6 | PRD open question 3 says the organizers were asked which date is "today". Another entrant asked, on November 27. | Correct the sentence. |

## 4. What the sweep said to keep

- The packaging lot's exclusion and its note: it is one of the statements of doubt.
- A way back from a relaxed shipping rule: the plain Settings change of S-5.
- A new reset number after every restore, so an open screen can tell that the list has started fresh.
- The install setting for the as-of date and the figures for both dates.
- The license check for the shared demo account, which the sign-in test is making.

## 5. The rulings

By the Contest Planner on 2026-11-30, under the owner's delegation.

**Taken as written:** S-2, S-4 to S-20. Conditions attached:

| | Condition |
| --- | --- |
| S-2 | The storm warning's line and the product issue's title contain the word "humidity", so a juror finds task 3 under the contest's name. |
| S-5 | The large-amount question on Approve stays. With no Undo it is the only guard against a wrong press. The README says plainly that there is no Undo. |
| S-7 | A whole dataset in the supplied layout, the generator in the repository, and one line in the README to make another from a different seed. No story starts before the bonus is defined. |
| S-9 | The sentence for a figure an action has changed must not read as a mismatch. |
| S-10 | The refresh must not move the reader, and does not reload while the large-amount question is open. |
| S-12 | Public wording becomes "the main number of every decision opens the rows behind it". |
| S-15 | FR-3 becomes "with the guide on". |
| S-18 | SM-8 and the README must not say "every KPI". |

**Taken with changes:**

- **S-1.** The set tested in full also holds the guide's route when it starts on a used list, and the guide's route across a restore with a browser open.
- **S-3.** Three changes.
  - The guide names the first open item in one fixed order: `stop-buying`, then `short-today`, `order-short-parts` and `move-suppliers` as they ship, then `remove-expired-stock`, then `chase-overdue-shipments`, and `shipping-rule` last, because its recommended option changes nothing. With nothing open, one line gives the time the list starts fresh, and the guide goes on to the four tasks.
  - Progress is kept in the browser and survives a restore.
  - One fixed sentence at the finish points to "Other views", where the dashboards and the health view are.
- **S-21.** The health view on the weather service only must meet idea DPI-I-772 in the idea's own words: errors by type against total errors and total attempts, as a cube, a KPI and a place on Sam's screen, with the idea quoted in the README. The hand checks at the rehearsal add Safari on a Mac.

**The planning defects:**

- **P-1.** The package's build and install test are in step 0 and must ship; its publication moves to the release procedure. By the end of step 2a, the IPM install from a local artifact on a clean container passes on every merge. The health view is its own lane, opening when task 3 has merged, and first among the planned lanes. Planned work survives a cut in this order: the health view, the second dataset, step 3, the storm warning's soft goods figure, the back-test, the MCP server.
- **P-2.** Fixed by the guide's fixed order.
- **P-3.** Banners are one line at 1024 pixels wide, and the first-view rule is measured with a one-line banner. The failure notice is exempt.
- **P-4.** The README says what the install was tested on, says Windows through WSL 2 is not tested, and gives `docker compose up -d` for a machine with no bash.
- **P-5, P-6.** Yes.

**On the demo's sign-in:** the brake on wrong passwords is turned off on the online demo only, and on the demo no account the image ships may sign in. The demo's release test tries each one from outside.

**The Planner's review of the spine, 2026-11-30.** The record is in the contest folder, `reviews/architecture-review-2026-11-30.md`.

- **The three changes marked "(new)" in `upstream-changes.md`:** yes to all three. The sign-in for one tab has two conditions: a reload of the tab and the return from the "starting fresh" page keep the visitor signed in and on their view, and a new tab opens the address it was asked for after its sign-in. Sharing a sign-in between tabs is not built.
- **The saved copy's age over voting week:** the architect chose a fresh install of the demo once a day on a new volume (AD-24), over proving a 10-day-old copy before the release.
- **The scheduled check of the demo** compares the task checks and the number of open decisions with the expected answers (AD-24).
- **The IPM install job** ends with the same check as the Docker install job (AD-17).
- **The health view** reads right with one attempt, and the weather service fetches every 10 minutes (AD-20).
- **Dashboards through the proxy:** the test of 10 and 30 sessions records whether they share one license unit.

**Given up while the PRD and the UX documents were updated, 2026-11-30.** Each is listed for the Contest Planner's review of those updates.

- **The note on an install set to a later date.** The PRD had Sam's screen say that the dataset cannot know what arrived after the snapshot date. It went with the switch of the date (D-3). The README now says it, where it describes an install on a later date.
- **A storm warning that returns.** If one weather forecast drops a humid period and a later one brings it back with the same start, its warning does not come back before a reset. This follows from D-4 and is accepted as a limit.
