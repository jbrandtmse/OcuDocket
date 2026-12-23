### Try it in two minutes

1. Open https://demo.ocudocket.com/ and press "Enter the demo". No account or password is needed. The screen says Friday, December 11, 2026: that is the day the contest's data was taken.
2. Open "Stop buying parts that are already covered", press "Approve" on the recommended option, agree to the amount and wait for "Done."
3. Look at a decision you did not touch, "Move orders away from unreliable suppliers". It showed <!-- expected: supplied/2026-12-11/move-suppliers/move-suppliers.money-at-risk -->$131,166.50 at risk, and now it shows $45,359.00: some of the canceled lines were on order with the two unreliable suppliers, and OcuDocket worked the whole list again from the changed data.

The demo starts fresh by itself, so the decision comes back (see "The online demo"). To run OcuDocket yourself, clone the repository and run `./install.sh` (Docker), or run `zpm "install ocudocket"` in the `SC` namespace of a Supply Chain Orchestrator instance (see "Install").
