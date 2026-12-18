## The pack-first list

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

Step 2a also adds a list of the lots to pack first this week. It sits second in the strip of jobs on the home view, after "Remove expired stock", and it is a list only: it has no Confirm, it changes no stock and it writes no log entry. A Confirm sent for it to the API is refused, because it has nothing to do.

A lot is on the list when it can ship today at the current minimum days and cannot ship 7 days from today. Its last day to ship is the latest of the next 7 days on which it can still ship. The lots are in the order they leave shippable stock, and each row shows the part, the lot's last day to ship, its units and its value. The list uses the same can-ship rule as the next-expiring-lot API: a lot can ship on a day only if it expires after that day plus the minimum days. For any part on the list, its first lot is the lot that API gives at the same minimum days, so the two never disagree.

The list also says how many of its units this week's need is expected to use. The need is worked from the demand forecast and the open sales orders, the same need the decisions use, with the lots packed first-expiring-first. With no lot to pack, the strip row stays and reads "0 lots", and the sentence is hidden.

With the minimum days at 21, the supplied data gives these lists:

- As of Friday, December 11, 2026: <!-- expected: supplied/2026-12-11/pack-first-list/pack-first-list.lots -->5 lots, <!-- expected: supplied/2026-12-11/pack-first-list/pack-first-list.units -->4,457 units, worth <!-- expected: supplied/2026-12-11/pack-first-list/pack-first-list.value -->$28,178.00. This week's need is expected to use <!-- expected: supplied/2026-12-11/pack-first-list/pack-first-list.used -->308 of those units.
- As of Monday, December 14, 2026: <!-- expected: supplied/2026-12-14/pack-first-list/pack-first-list.lots -->14 lots, <!-- expected: supplied/2026-12-14/pack-first-list/pack-first-list.units -->12,897 units, worth <!-- expected: supplied/2026-12-14/pack-first-list/pack-first-list.value -->$86,743.00. This week's need is expected to use <!-- expected: supplied/2026-12-14/pack-first-list/pack-first-list.used -->3,424 of those units.

Changing the minimum days, in the shipping-rule decision or in Settings, changes the list at once.
