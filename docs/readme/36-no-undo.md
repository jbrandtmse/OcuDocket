## No Undo

There is no Undo. An approved decision stands until a reset. This is what stands in its place:

- **Before the change.** A decision that rests on the demand forecast says so and offers a cautious option. An option with a large amount asks first, and its confirmation names the amount.
- **During the change.** If a write fails, OcuDocket puts back the rows it already changed. Approve has one limit: a write that times out and that Supply Chain Orchestrator commits late can leave one row changed.
- **After the change.** The decision log keeps each decision with its effect before and after.
- **The way back.** A reset is the only way back: `./reset.sh` (see "Reset") puts back the copy saved at the end of the install, with every decision and job as it was then. The online demo starts fresh by itself (see "The online demo").

No call, command or screen of OcuDocket takes an action back. A decision you approved, including one you chose to leave as it is, and a job you confirmed stay as they are. So does a decision or a job that was withdrawn because the data no longer called for it, or that failed. None of them comes back to be decided again, even when the data calls for it again later.
