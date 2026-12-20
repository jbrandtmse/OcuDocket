## A reviewer's three-minute tour

What OcuDocket does, and where to see it:

- Approve makes the real change in the product's data. If a write fails, OcuDocket puts back what it already changed (one limit is stated under "No Undo"). Step 3 approves a decision.
- Every decision is logged with its effect before and after, and it stands until a reset: there is no Undo. Step 4 opens the log.
- A decision that rests on the demand forecast says so and offers a "Cautious option". Step 2 opens one.
- The back-test of the arrival estimates is published: see the section "The back-test of the arrival estimates".
- An optional MCP server lets an MCP client read the list and approve a decision: see the section "MCP server".
- Five kinds of decisions sit on one list, grouped by deadline. Step 1 opens it.

The steps work on the online demo (press "Enter the demo") and on a local install (the account `sam`, the password `ocudocket`, and the port that `./install.sh` printed).

1. **The decision list.** Open https://demo.ocudocket.com/ocudocket/ (local: http://localhost:52773/ocudocket/): the open decisions sit under "Today", "This week" and "Later". When a part is short today, its decision is which of the lines due now ship whole and which wait: an order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store and does not use the dataset's committed dates.
2. **One decision.** Open https://demo.ocudocket.com/ocudocket/#/decisions/stop-buying__all (local: http://localhost:52773/ocudocket/#/decisions/stop-buying__all), the decision the guide calls the largest. The main number of every decision opens the rows behind it: here "See the lines" opens the purchase order lines. The options include a "Cautious option", and the recommended option gives its reason. On the demo, if someone has already approved it, it is back once the list starts fresh (see "The online demo").
3. **Approve.** Press "Approve" on the recommended option and agree to the amount. This is not instant: the product's decision call takes about five seconds, and then OcuDocket writes each line through the product's data API and works the list again. After ten seconds the screen says "Still working. This can take up to a minute." The home view says "Done." with the value on order for the covered parts before and after, and the decision count shows "Changed".
4. **The decision log.** Open https://demo.ocudocket.com/ocudocket/#/log (local: http://localhost:52773/ocudocket/#/log): the approval is the newest entry, with its effect before and after.
5. **The four task checks.** With the guide on, each task check sets the README's figures beside the figures now and marks each row "Matches the README", "Changed since the last reset" or "Differs from the README". The section "The four tasks" links all four.
6. **Tableau.** On a local install with Tableau turned on, open `bi/tableau/OcuDocket.twb` in Tableau Desktop for the dashboard "Late shipments and the sales orders they hold up". See [Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md).
