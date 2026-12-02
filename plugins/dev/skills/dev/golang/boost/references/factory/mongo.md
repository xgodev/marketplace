**REQUIRED BACKGROUND:** `references/start.md`, `references/wrapper/config.md`.

In a builder app (every new app) the client is not built by hand: `@Inject(index=N, name=<name>, plugins=[...])` on the `*mongo.Conn` parameter generates it with its own config (`references/builder.md`, "Factory clients"). The construction below is for libraries and apps wired by hand.

## Canonical examples (ship with boost)

- `factory/contrib/go.mongodb.org/mongo-driver/v1/examples/ping/main.go`
- `factory/contrib/go.mongodb.org/mongo-driver/v2/examples/ping/main.go`

Read those before writing new wiring -- they are the framework's authoritative shape.

## Choose v1 or v2

Pick the version that matches the mongo-driver major your service depends on. Both expose the same boost constructor trio -- but the underlying `mongo.Connect` signature they wrap changed between majors: v1's is `mongo.Connect(ctx, co)` (context required), v2's dropped the context parameter (`mongo.Connect(co)`). This only matters if you're reading the factory's own source or writing code that calls the driver directly outside the factory -- the boost constructors below hide the difference.

## Construction

```go
import mongofact "github.com/xgodev/boost/factory/contrib/go.mongodb.org/mongo-driver/v2"

conn, err := mongofact.NewConn(ctx)
if err != nil { log.Fatalf("mongo: %v", err) }
// use conn.Client (*mongo.Client) and conn.Database (*mongo.Database)
```

Configure via `boost.factory.mongo.*` (override `BOOST_FACTORY_MONGO_*`). Multi-database: `mongofact.ConfigAdd("boost.factory.mongo.<name>")` per logical DB + `NewConnWithConfigPath`.

## Observability plugins

Same plugin set on both v1 and v2 (swap the import's version segment):

| Vendor | Import | Usage |
|---|---|---|
| Datadog | `.../factory/contrib/go.mongodb.org/mongo-driver/v2/plugins/contrib/datadog/dd-trace-go/v1` | `mongofact.NewConn(ctx, datadog.NewDatadog().Register)` |
| OpenTelemetry | `.../factory/contrib/go.mongodb.org/mongo-driver/v2/plugins/contrib/go.opentelemetry.io/contrib/v0` | `..., contrib.NewOtelMongo().Register)` |
| Prometheus | `.../factory/contrib/go.mongodb.org/mongo-driver/v2/plugins/contrib/prometheus/client_golang/v1` | `..., prometheus.NewPrometheus().Register)` |

## Filters on a request value

The id reaching a datastore was already checked by the domain service
(the Go leaf, Architecture: `entity.Valid<X>`, a `NotValid` error).
The filter still matches it with an explicit `$eq`:

```go
err := d.coll.FindOne(ctx, bson.M{"_id": bson.M{"$eq": sku}}).Decode(&doc)
```

CodeQL `go/sql-injection` flags a request value going into a mongo filter
and keeps flagging it after both steps -- Go has no string sanitizer it
recognizes for Mongo. With the service check and `$eq` in place, dismiss the
alert as a false positive pointing at the change that added them; without
them, it is a real finding.

## Red flags

| Red flag | Fix |
|---|---|
| `mongo.Connect(ctx, ...)` directly from upstream SDK | `mongofact.NewConn(ctx)` |
| `bson.M{"_id": id}` with a value from a request | `bson.M{"_id": bson.M{"$eq": id}}`, after the service checked `id` |
| CodeQL `go/sql-injection` dismissed with no service check and no `$eq` | Add both first; only then dismiss as false positive |
| URI via `os.Getenv` | `BOOST_FACTORY_MONGO_*` |
| `defer conn.Close(ctx)` | `*Conn` has no `Close` -- it exposes `ClientOptions`, `Client`, `Database`, `Options`, `Plugins` only |
