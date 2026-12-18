## API

Every call needs a sign-in, on every install. Sign in with the platform's own calls: `POST /ocudocket/api/login` (a name and a password), `POST /ocudocket/api/refresh` (with `grant_type` set to `refresh_token`) and `POST /ocudocket/api/logout`. HTTP Basic also works.

This call reads the status of your instance:

<!-- ci-run: api-status -->
```sh
curl -s -u sam:ocudocket http://localhost:52773/ocudocket/api/v1/status
```

If `./install.sh` printed another port, use that port in the address. The published contract is [`contract/ocudocket-api.json`](https://github.com/jbrandtmse/OcuDocket/blob/main/contract/ocudocket-api.json) (OpenAPI 3.1) in this repository.
