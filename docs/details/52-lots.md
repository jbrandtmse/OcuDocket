## Task 2: the next-expiring-lot API

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

`GET /ocudocket/api/v1/lots/next-expiring` answers with the lot of a part that expires next and can still ship. It skips expired lots, lots too soon to ship and empty lots. The call needs the account the install creates.

On the online demo, task check 2 shows the whole command with the demo's shared account, `demo`.

With the account of a local install, the command is under "[The four tasks](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)" in the README.

The `data` of its answer gives the lot (`lot.uid` is the product's identifier of the inventory row, with `lot.units` and `lot.expiry`), the as-of date and the minimum days used, the cutoff, every lot it skipped with the reason, and this sentence:

```text
Lot of 10 units, expires Friday, January 14, 2028. As-of date used: Friday, December 11, 2026. Minimum days used: 21.
```

- With no `asOf` (YYYY-MM-DD) the call uses the install's as-of date. An `asOf` takes a real date from 1841-01-01 on; an earlier date gets `invalid-date`, and a date so late that the minimum days run past 9999-12-31 gets `invalid-minimum-days`.
- With no `minimumDays` it always uses <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.found.minimum-days -->21, as the contest states the rule. When the current minimum days setting is not <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.found.minimum-days -->21, the answer also states it in `currentSetting`.
- When no lot qualifies, `lot` is null and the sentence gives how many lots were skipped as expired, as too soon to ship and as empty.
- Opened by itself in a browser, the address is refused with status 401, because the call needs the account.
- An unknown part, a date that is not YYYY-MM-DD or is before 1841-01-01 and a minimum days that is not a whole number of 0 or more get `{code, message}` with `unknown-part`, `invalid-date` or `invalid-minimum-days`.

With the as-of date December 11, 2026 and the minimum days <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.cutoff-1.minimum-days -->21, the cutoff is January 1, 2027. A lot ships only if it expires after the cutoff, so a lot that expires on January 1, 2027 is too soon to ship. Three lots of the supplied data do:

| Product | Part | Units | Expires | Left out because |
| --- | --- | --- | --- | --- |
| Gingerbread Cookies (10 ct) | `PART004` | <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.cutoff-1.skipped-too-soon.4.units -->70 | January 1, 2027 | too soon to ship |
| Milk Chocolate Truffles (12 ct) | `PART007` | <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.cutoff-2.skipped-too-soon.3.units -->2,900 | January 1, 2027 | too soon to ship |
| Honey Roasted Cashews (8 oz) | `PART011` | <!-- expected: supplied/2026-12-11/step-1-engine/next-expiring.cutoff-3.skipped-too-soon.5.units -->410 | January 1, 2027 | too soon to ship |
