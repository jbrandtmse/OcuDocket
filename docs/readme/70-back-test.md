## The back-test of the arrival estimates

The back-test compares three arrival estimates with the actual delivery date over every delivered supplier shipment in the supplied dataset, as the mean absolute error in days.

| Estimate | Mean absolute error in days |
| --- | --- |
| Ship date plus 3 days | <!-- expected: supplied/2026-12-11/backtest/backtest.ship-date-plus-3 -->1.43 |
| ETA field | <!-- expected: supplied/2026-12-11/backtest/backtest.eta -->2.09 |
| Requested delivery date | <!-- expected: supplied/2026-12-11/backtest/backtest.requested -->2.19 |

The table covers <!-- expected: supplied/2026-12-11/backtest/backtest.delivered -->1,667 delivered shipments.

<details>
<summary>Run the back-test yourself</summary>

To run it after the install, run this in the repository's folder:

<!-- ci-run: backtest -->
```sh
docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Backtest).Run()'
```

It prints the number of shipments and the mean absolute error of each estimate.

</details>
