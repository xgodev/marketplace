**REQUIRED BACKGROUND:** `references/start.md`, `references/wrapper/config.md`, `references/factory/gcp-api.md`, `references/factory/gcp-grpc.md`.

In a builder app (every new app) the client is not built by hand:
`@Inject(index=N, name=<name>, plugins=[...])` on the `*bigquery.Client`
parameter generates it (`references/builder.md`, "Factory clients"):

```go
// @Provide(index=0)
// @Inject(index=0, name=history, plugins=[log])
func NewReader(c *bigquery.Client) *Reader { ... }
```

The named client reads `boost.factory.gcp.bigquery.clients.history.*`
(env `BOOST_FACTORY_GCP_BIGQUERY_CLIENTS_HISTORY_API__OPTIONS_PROJECT__ID`)
and the generated module closes it when the app stops. Canonical example:
`inject/examples/clients/` (the `history` client). The construction below is
for libraries and apps wired by hand.

```go
import bq "github.com/xgodev/boost/factory/contrib/cloud.google.com/bigquery/v1"

client, err := bq.NewClient(ctx)
if err != nil { log.Fatalf("bigquery: %v", err) }
defer client.Close()
```

Configure under `boost.factory.gcp.bigquery.*`: `userProject` (billing
project), `apiOptions.*` (project, credentials, endpoint, emulator --
`references/factory/gcp-api.md`) and `grpcOptions.*`. camelCase keys take a
double underscore in env:

```
BOOST_FACTORY_GCP_BIGQUERY_API__OPTIONS_PROJECT__ID=my-project
BOOST_FACTORY_GCP_BIGQUERY_USER__PROJECT=billing-project
```

## REST, not gRPC

`bigquery.NewClient` talks to the BigQuery REST API
(`google.golang.org/api/bigquery/v2`). The factory passes `grpcOptions.*` and
its `...clientgrpc.Plugin` arguments (the `log`, `datadog`, `prometheus` of
`@Inject`) as gRPC dial options, which the REST transport never reads: they
log, trace and measure none of the client's calls. Instrument at the call
site when the service needs it (`references/plugins.md`).

## Testing

Point the client at an `httptest.Server` that answers the REST paths:

```
BOOST_FACTORY_GCP_BIGQUERY_CLIENTS_HISTORY_API__OPTIONS_USE__EMULATOR=true
BOOST_FACTORY_GCP_BIGQUERY_CLIENTS_HISTORY_API__OPTIONS_EMULATOR__HOST=<server URL>/bigquery/v2/
```

and serve, e.g., `GET /bigquery/v2/projects/<project>/datasets/<dataset>`.

## Red flags

| Red flag | Fix |
|---|---|
| `bigquery.NewClient(ctx, projectID)` from upstream SDK directly | `@Inject` in a builder app; `bq.NewClient(ctx)` by hand |
| `GOOGLE_CLOUD_PROJECT` via `os.Getenv` | `BOOST_FACTORY_GCP_BIGQUERY_API__OPTIONS_PROJECT__ID` |
| `..._APIOPTIONS_PROJECTID` (no double underscore) | Silently ignored -- `..._API__OPTIONS_PROJECT__ID` |
| Counting on `log` / `datadog` / `prometheus` or `grpcOptions` for BigQuery calls | The client is REST; they see nothing -- instrument the call site |
| A hand-built client without `defer client.Close()` | Add it (a generated module closes it on stop) |
