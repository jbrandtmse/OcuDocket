## A second dataset

The repository holds a second dataset in `data/second/`. The dataset generator made it from seed `1` with the snapshot date `2026-12-11`. It has the same catalog of parts, baskets, recipes and suppliers as the supplied dataset, with its own orders, stock, shipments, demand, prices and dates. Its figures, worked by the same rules, are in `expected/second/2026-12-11/`. Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review.

<details>
<summary>Install with the second dataset, or generate a dataset</summary>

### Install with it

The second dataset installs by one setting. Put this line in a file named `.env` in the repository's folder before the first install:

```text
OCUDOCKET_DATASET=second
```

The install reads this setting only the first time. An instance that is already installed keeps its dataset: to change it, run `docker compose down -v`, which deletes the instance and all its data, then run `./install.sh` again.

This setting is for the Docker install. The IPM install in the IPM part loads the supplied dataset.

Then run `./install.sh` as in the install part. With this dataset the install fetches no dataset file from github.com and checks no SHA-256: it copies the 17 files of `data/second/` from the dataset's own folder. It prints a row-count line for each of its files. Then, as for the supplied dataset, it compares each figure of the steps switched on in `release/steps` with the figure in `expected/second/2026-12-11/`, prints one line for each figure that matches, and stops the install at the first figure that differs.

The as-of date is the dataset's snapshot date, Friday, December 11, 2026. What the screen shows on it depends on the steps that `release/steps` switches on: the decision list shows the decisions that the same rules give on it for the decision kinds of steps `2a` and `3`, and the task checks of step `1` show their figures and compare nothing, because the README's answers are for the supplied dataset.

### Generate a dataset on the host

To make the second dataset again, run this in the repository's folder with Python 3.12:

<!-- ci-run: generate-dataset -->
```sh
cd python && python3.12 -B -c 'from ocudocket_tools import generator; print(generator.main(["1", "2026-12-11", "../data/second"]))'
```

The folder it writes is byte for byte the one in `data/second/`. For another seed, change the seed and the folder in the same command, and keep the folder outside `data/`: the image carries the files of `data/second/` only.

<!-- ci-run: generate-another-dataset -->
```sh
cd python && python3.12 -B -c 'from ocudocket_tools import generator; print(generator.main(["2", "2026-12-11", "../generated-2"]))'
```

### Generate a dataset in the instance

After an install, run this in the repository's folder:

<!-- ci-run: generate-in-instance -->
```sh
docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Generator).Run("1","2026-12-11")'
docker compose cp iris:/tmp/ocudocket-generated/1-2026-12-11/. generated-1
```

The first line prints the folder the instance wrote and the number of rows in each file. The second copies the files of that folder out of the container into `generated-1`, which is then byte for byte `data/second/`; run again, it writes the same files over them.

</details>
