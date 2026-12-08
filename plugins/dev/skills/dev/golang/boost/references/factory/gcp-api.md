**REQUIRED BACKGROUND:** `references/start.md`, `references/wrapper/config.md`. Composed by `references/factory/bigquery.md`, `references/factory/firestore.md`, `references/factory/monitoring.md`, `references/factory/pubsub.md`.

## What it provides

Shared GCP API options (project, credentials, endpoint, emulator, user-agent). The package registers nothing on its own -- it only exports `ConfigAdd(path)`, which each concrete GCP factory calls at `<service-root>.apiOptions` (e.g. `boost.factory.gcp.pubsub.apiOptions`), and `ApplyAPIOptions(ctx, *Options)`, which turns them into `option.ClientOption`. There is no `boost.factory.gcp.api.*` root and no inheritance. You rarely import this package directly -- you configure the per-service keys instead.

## Tunables

- `apiOptions.projectId` -- GCP project (what each factory does with it is in its own file: Cloud Monitoring uses it only as the quota project)
- `apiOptions.credentials.json` / `apiOptions.credentials.file` -- service-account override (JSON wins); empty = Application Default Credentials
- `apiOptions.endpoint` -- private or regional endpoint
- `apiOptions.useEmulator` + `apiOptions.emulatorHost` -- dial `emulatorHost` without authentication and with insecure gRPC transport credentials; credentials are skipped. An empty `emulatorHost` falls back to the `EMULATOR_HOST` env var
- `apiOptions.scopes` -- comma-separated OAuth scopes
- `apiOptions.userAgent` -- header used in API calls
- `apiOptions.proxy` -- builds an `http.Client` with that proxy (`option.WithHTTPClient`)

Registered, NOT applied: `apiOptions.timeout` and `apiOptions.retry.*` (`maxAttempts`, `initialBackoff`, `maxBackoff`, `multiplier`) are parsed but `ApplyAPIOptions` never reads them -- setting them changes nothing (xgodev/boost#331).

camelCase keys take a double underscore in env. Override per-service: a dedicated endpoint for the BigQuery factory only:

```
BOOST_FACTORY_GCP_BIGQUERY_API__OPTIONS_ENDPOINT=localhost:9050
```

## Red flags

| Red flag | Fix |
|---|---|
| Expecting a shared `boost.factory.gcp.api.*` root that service factories inherit | No such root exists -- set the keys on each service's own `<service-root>.apiOptions.*` |
| Pointing one env var at all GCP services when only one needs an emulator | Use the per-service `apiOptions.useEmulator` + `apiOptions.emulatorHost` |
| Counting on `apiOptions.timeout` or `apiOptions.retry.*` | Not applied (xgodev/boost#331) -- set deadlines with `context.WithTimeout` at the call site |
| Hardcoded service-account JSON in the repo | Provide via Vault (`references/factory/vault.md`) or workload identity |
