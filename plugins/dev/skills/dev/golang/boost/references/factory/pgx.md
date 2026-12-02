**REQUIRED BACKGROUND:** `references/start.md`, `references/wrapper/config.md`. Layout/trio convention -> `references/CONTRIBUTING.md`.

**In a builder app (every new app) this page is NOT the wiring:** the `*sql.DB` is generated from `@Inject(index=0, name=orders, drivers=[pgx], plugins=[health, otel])` on the constructor's param, keys under `boost.factory.pgx.clients.orders.*` (`references/builder.md`, "`*sql.DB`"). No `pgx.NewDB`, no `ConfigAdd` and no fx module by hand. The code below is for an app without inject.

```go
import pgx "github.com/xgodev/boost/factory/contrib/jackc/pgx/v5"

db, err := pgx.NewDB(ctx)
if err != nil { log.Fatalf("pgx: %v", err) }
defer db.Close()
```

Returns `*sql.DB` (database/sql interface) backed by jackc/pgx v5. Four keys only under `boost.factory.pgx.*` (override `BOOST_FACTORY_PGX_*`):

| Key | Default | Meaning |
|---|---|---|
| `.connectString` | `postgres://localhost:5432/postgres?sslmode=disable` | full DSN -- host, port, database, sslmode all live inside it |
| `.username` | empty | non-empty OVERRIDES the DSN user and the `PGUSER` / OS-user fallback of `pgx.ParseConfig`; empty keeps what the DSN resolved |
| `.password` | empty | non-empty OVERRIDES the DSN password and `PGPASSWORD`; empty keeps what the DSN resolved |
| `.ping` | `true` | pings while building the `*sql.DB`, so a database that is down fails the boot; `false` skips it and the connection error shows up on the first query |

So a secret injected as `BOOST_FACTORY_PGX_PASSWORD` wins over a password left in the DSN. `pgx.NewConnConfig(opts)` returns the `*pgx.ConnConfig` (DSN + overrides) without connecting.

Pool sizing is shared, not per-factory: `boost.factory.sql.*` (`.connMaxLifetime`, `.connMaxIdletime`, `.maxIdleConns`, `.maxOpenConns`).

Multi-DB pattern:

```go
pgx.ConfigAdd("boost.factory.pgx.orders")
pgx.ConfigAdd("boost.factory.pgx.analytics")

ordersDB, _    := pgx.NewDBWithConfigPath(ctx, "boost.factory.pgx.orders")
analyticsDB, _ := pgx.NewDBWithConfigPath(ctx, "boost.factory.pgx.analytics")
```

## Observability plugins

`pgx.NewDB(ctx, plugins ...Plugin)` (the `Plugin` interface lives in `factory/core/database/sql`, shared by every `database/sql`-backed factory including godror) accepts:

| Vendor | Import | Usage |
|---|---|---|
| Datadog | `.../factory/core/database/sql/plugins/contrib/datadog/dd-trace-go/v1` | `pgx.NewDB(ctx, datadog.NewDatadog())` |
| OpenTelemetry | `.../factory/core/database/sql/plugins/contrib/xsam/otelsql/v0` | `pgx.NewDB(ctx, otelsql.NewOTel())` |

No Prometheus plugin exists at this shared layer.

## Red flags

| Red flag | Fix |
|---|---|
| `sql.Open("pgx", dsn)` with hand-built DSN | `pgx.NewDB(ctx)` |
| Connection URL via `os.Getenv` | `BOOST_FACTORY_PGX_*` |
| Credentials spliced into `.connectString` from a secret | `.username` / `.password` (they override the DSN's) |
| Pool sizes hardcoded | Tune via `boost.factory.sql.maxOpenConns` / `.maxIdleConns` (shared root, not under `boost.factory.pgx`) |
| Forgetting `defer db.Close()` | Add it |
