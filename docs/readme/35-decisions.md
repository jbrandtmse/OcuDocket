## The decision list, the strip and the decision log

These calls read what OcuDocket lists. They change nothing, and each one needs the account the install creates. The published contract, `contract/ocudocket-api.json`, holds every field and every error.

The decision list gives the open decisions grouped by deadline, with the count of the open ones and the failed ones marked:

<!-- ci-run: api-decisions -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/decisions"
```

If `./install.sh` printed another port, use that port in the address.

One decision is read by the `uid` its row in the list carries. The uid below is the first kind's; use a uid from your list:

<!-- ci-run: api-decision -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/decisions/stop-buying__all"
```

If `./install.sh` printed another port, use that port in the address. A uid that is not on the list gets the error `not-found`.

The strip gives the jobs, then the warnings, in a fixed order:

<!-- ci-run: api-strip -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/strip"
```

If `./install.sh` printed another port, use that port in the address.

The decision log gives every decision that was made, newest first:

<!-- ci-run: api-log -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/log"
```

If `./install.sh` printed another port, use that port in the address.

The rows behind a decision's or a job's main number open from the `rows.path` the decision or the job carries (`/v1/decisions/{uid}/rows` or `/v1/strip/{uid}/rows`). The rows are worked when that path is read, with the as-of date they were worked for.
