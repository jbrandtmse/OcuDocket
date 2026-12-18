## The storm warning's soft goods figure

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

With the step `soft-goods` on, the storm warning also states how much soft goods stock a humid period puts at risk. The step needs steps 1 and 2a. The figure is the shippable stock of each soft goods category on the as-of date, which is the stock that can still ship under the current minimum days, in units and in dollars, with the total of the categories. It shows in the storm warning's row under "To do and watch" on the home view, and task check 3 shows a fourth row for it, "Cookies and Candy exposed". On the supplied data at the default as-of date, with the minimum days at 21, that row is marked "Matches the README".

The categories are the setting "Soft goods categories". It is set at install to Cookies and Candy, the Settings view shows it with "Set at install", and it cannot be changed on the screen. What it affects:

<!-- definition: soft-goods soft-goods.categories.affects -->The soft goods a storm warning counts<!-- /definition -->

The figure names no place in the warehouse and costs no option. The data has no zones, no humidity mark on goods and no reading from inside the warehouse, so the figure says how much stock is exposed to a humid period and nothing about which shelf it is on or what to do about it. With the step off, the storm warning, task check 3 and the Settings view show none of this.

The answers below are for the supplied data on Friday, December 11, 2026, with the minimum days at 21:

- All soft goods together: <!-- expected: supplied/2026-12-11/soft-goods/soft-goods.units -->16,823 units worth <!-- expected: supplied/2026-12-11/soft-goods/soft-goods.value -->$91,446.00.
- Cookies: <!-- expected: supplied/2026-12-11/soft-goods/soft-goods.cookies.units -->12,783 units worth <!-- expected: supplied/2026-12-11/soft-goods/soft-goods.cookies.value -->$67,451.00.
- Candy: <!-- expected: supplied/2026-12-11/soft-goods/soft-goods.candy.units -->4,040 units worth <!-- expected: supplied/2026-12-11/soft-goods/soft-goods.candy.value -->$23,995.00.

With the as-of date set to Monday, December 14, 2026 at install, the total reads <!-- expected: supplied/2026-12-14/soft-goods/soft-goods.units -->15,170 units worth <!-- expected: supplied/2026-12-14/soft-goods/soft-goods.value -->$81,667.50.
