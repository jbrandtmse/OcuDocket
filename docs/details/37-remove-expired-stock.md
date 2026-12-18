## Remove expired stock

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

The job "Remove expired stock" appears on the strip while expired lots are in stock on hand. It lists each expired lot with its part, its expiry date, its units and its value, and one press of Confirm removes the lots in its total. A lot that expires on the as-of date is not expired.

With the as-of date December 11, 2026, the supplied data holds <!-- expected: supplied/2026-12-11/remove-expired-stock/listed.lots -->8 expired lots: <!-- expected: supplied/2026-12-11/remove-expired-stock/listed.units -->5,091 units, worth <!-- expected: supplied/2026-12-11/remove-expired-stock/listed.value -->$24,600.50.

One of them is a lot of Gift Basket & Wrap Set, a packaging part, with <!-- expected: supplied/2026-12-11/remove-expired-stock/left-out.units -->1,766 units, worth <!-- expected: supplied/2026-12-11/remove-expired-stock/left-out.value -->$5,298.00. Packaging with an expiry date may be a data error, so the job lists this lot last, with that note, and leaves it out of the total. Confirm does not touch it.

The job's total is the other <!-- expected: supplied/2026-12-11/remove-expired-stock/removed.lots -->7 lots: <!-- expected: supplied/2026-12-11/remove-expired-stock/removed.units -->3,325 units, worth <!-- expected: supplied/2026-12-11/remove-expired-stock/removed.value -->$19,302.50. Confirm asks first, with "Agree to remove <!-- expected: supplied/2026-12-11/remove-expired-stock/removed.value -->$19,302.50". Confirm sets the quantity of each of these lots to 0, so they leave the expired stock figure. The job stays on the strip as confirmed, and the packaging lot stays listed. A reset puts the lots back.
