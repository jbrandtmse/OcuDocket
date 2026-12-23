## Five minutes as Sam

Sam manages the warehouse. On a Monday morning in December, Sam opens OcuDocket to see what needs deciding. The steps work on the online demo, https://demo.ocudocket.com/ocudocket/ (press "Enter the demo"), and on a local install, http://localhost:52773/ocudocket/ (the account `sam`, the password `ocudocket`, and the port that `./install.sh` printed). The guide on the screen walks the same route. On a phone it fills the screen until you press "Hide guide".

1. Sam signs in. The header shows the date the data is as of: a Friday, the day the contest's data was taken. OcuDocket works the list for that day, whichever day Sam opens it. The guide says what to do next: "Open the largest decision: Stop buying parts that are already covered."
2. Sam opens the decision marked "Next step" on the list (https://demo.ocudocket.com/ocudocket/#/decisions/stop-buying__all, local: http://localhost:52773/ocudocket/#/decisions/stop-buying__all). It says how much money is at risk and by when. The main number of every decision opens the rows behind it: here "See the lines" lists the purchase order lines that can still be stopped, and "Hide the lines" closes them. The recommended option gives its reason, and the "Cautious option" defers the lines until after the horizon.
3. Sam reads the reason, presses "Approve" on the recommended option and agrees to the amount. The change is not instant, and the screen shows its progress.
4. Supply Chain Orchestrator's decision call takes about five seconds, and then OcuDocket writes each line through the data API and works the list again. After ten seconds the screen says "Still working. This can take up to a minute." Then the home view says "Done." with the value on order for the covered parts before and after, and the decision count shows "Changed".
5. Sam opens "See it in the decision log" (https://demo.ocudocket.com/ocudocket/#/log, local: http://localhost:52773/ocudocket/#/log). The newest entry says what Sam chose, with its effect before and after. The decision stands until a reset.
6. Then one warehouse task: under "The four tasks", Sam opens "Warehouse dashboard" (https://demo.ocudocket.com/ocudocket/#/warehouse-dashboard, local: http://localhost:52773/ocudocket/#/warehouse-dashboard). Task check 4 sets this README's figure for each KPI of task 4 beside its figure now and marks each row "Matches the README", "Changed since the last reset" or "Differs from the README". The other three task checks do the same, and all four show while the guide is on.

<details>
<summary>Three notes on the list: its groups, the date an order is due, and where moved orders go</summary>

The open decisions sit under "Today", "This week" and "Later". When a part is short today, its decision is which of the lines due now ship whole and which wait: an order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store and does not use the dataset's committed dates. And "Move orders away from unreliable suppliers" sends its lines to the supplier most often on time, because, as its note says, "Price and parts are identical across suppliers in the data."

</details>
