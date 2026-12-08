**REQUIRED BACKGROUND:** `references/start.md`, `references/wrapper/config.md`, `references/factory/gcp-api.md`, `references/factory/gcp-grpc.md`.

Cloud Monitoring `*monitoring.MetricClient`
(`cloud.google.com/go/monitoring/apiv3/v2`): READS metrics Google Cloud
already collects -- e.g. the backlog of a Pub/Sub subscription
(`pubsub.googleapis.com/subscription/num_undelivered_messages`), the age of
its oldest unacked message, its ack and send counts. It does not export the
service's own metrics: that is `references/factory/prometheus.md`,
`references/factory/otel.md` or `references/factory/datadog.md`.

In a builder app (every new app) the client is not built by hand:
`@Inject(index=N, name=<name>, plugins=[...])` on the `*monitoring.MetricClient`
parameter generates it (`references/builder.md`, "Factory clients"):

```go
import monitoring "cloud.google.com/go/monitoring/apiv3/v2"

// @Provide(index=0)
// @Inject(index=0, name=queues, plugins=[log])
func NewMetrics(client *monitoring.MetricClient) *Metrics { ... }
```

The named client reads `boost.factory.gcp.monitoring.clients.queues.*` (env
`BOOST_FACTORY_GCP_MONITORING_CLIENTS_QUEUES_*`) and the generated module
closes it when the app stops. Plugins: `log`, `datadog`, `prometheus` -- the
gRPC client plugins; the client is gRPC, so their interceptors see its calls.
Canonical example: `inject/examples/clients/queues`. The construction below is
for libraries and apps wired by hand.

```go
import gcpmonitoring "github.com/xgodev/boost/factory/contrib/cloud.google.com/monitoring/v1"

client, err := gcpmonitoring.NewClient(ctx) // boost.factory.gcp.monitoring
if err != nil { log.Fatalf("monitoring: %v", err) }
defer client.Close()
```

- Named client by hand: `gcpmonitoring.ConfigAdd("boost.factory.gcp.monitoring.clients.queues")`,
  then `gcpmonitoring.NewClientWithConfigPath(ctx, "boost.factory.gcp.monitoring.clients.queues")`.
- `NewClientWithOptions(ctx, *Options, plugins...)` takes the parsed
  `Options{APIOptions, GRPCOptions}`; every constructor takes
  `...clientgrpc.Plugin`.
- fx: `monitoringfx.Module()` (`github.com/xgodev/boost/fx/modules/factory/contrib/cloud.google.com/monitoring/v1`)
  provides the default-root `*monitoring.MetricClient`, passes the
  `[]clientgrpc.Plugin` it finds in the graph (optional) and closes the client
  on stop.

## Reading a metric

The project READ is the one each request names (`Name: "projects/<id>"`).
`apiOptions.projectId` is only the client's quota project
(`option.WithQuotaProject`); it does not pick what is read.

```go
import (
    "cloud.google.com/go/monitoring/apiv3/v2/monitoringpb"
    "google.golang.org/api/iterator"
    "google.golang.org/protobuf/types/known/timestamppb"
)

now := time.Now()
it := client.ListTimeSeries(ctx, &monitoringpb.ListTimeSeriesRequest{
    Name: "projects/" + project,
    Filter: fmt.Sprintf(`metric.type = %q AND resource.labels.subscription_id = %q`,
        "pubsub.googleapis.com/subscription/num_undelivered_messages", subscription),
    Interval: &monitoringpb.TimeInterval{
        StartTime: timestamppb.New(now.Add(-5 * time.Minute)),
        EndTime:   timestamppb.New(now),
    },
    View: monitoringpb.ListTimeSeriesRequest_FULL,
})
series, err := it.Next()
if err == iterator.Done { return 0, nil } // no series in the interval
if err != nil { return 0, err }
if len(series.GetPoints()) == 0 { return 0, nil }
return series.GetPoints()[0].GetValue().GetInt64Value(), nil
```

## Configuration

Under `boost.factory.gcp.monitoring.*` (or `...clients.<name>.*`):
`apiOptions.*` (`references/factory/gcp-api.md`) and `grpcOptions.*`
(`references/factory/gcp-grpc.md`). camelCase keys take a double underscore
in env:

```
BOOST_FACTORY_GCP_MONITORING_API__OPTIONS_PROJECT__ID=my-project
BOOST_FACTORY_GCP_MONITORING_CLIENTS_QUEUES_API__OPTIONS_CREDENTIALS_FILE=/secrets/monitoring.json
```

## Testing

Serve a fake `MetricServiceServer` on a local port and point the client at it.
`useEmulator` dials `emulatorHost` without TLS and without credentials;
`emulatorHost` is `host:port` (the listener address, no scheme):

```go
lis, _ := net.Listen("tcp", "localhost:0")
srv := grpc.NewServer()
monitoringpb.RegisterMetricServiceServer(srv, fake) // embeds monitoringpb.UnimplementedMetricServiceServer
go func() { _ = srv.Serve(lis) }()
t.Cleanup(srv.Stop)
t.Setenv("BOOST_FACTORY_GCP_MONITORING_CLIENTS_QUEUES_API__OPTIONS_USE__EMULATOR", "true")
t.Setenv("BOOST_FACTORY_GCP_MONITORING_CLIENTS_QUEUES_API__OPTIONS_EMULATOR__HOST", lis.Addr().String())
```

## Red flags

| Red flag | Fix |
|---|---|
| `monitoring.NewMetricClient(ctx, ...)` from the upstream SDK directly | `@Inject` in a builder app; `gcpmonitoring.NewClient(ctx)` by hand |
| Expecting `apiOptions.projectId` to choose the project read | It is the quota project; the request's `Name: "projects/<id>"` chooses |
| Using the `MetricClient` to publish the service's own metrics | It reads Cloud Monitoring; export with the Prometheus / OTel / Datadog factory |
| `..._APIOPTIONS_PROJECTID` (no double underscore) | Silently ignored -- `..._API__OPTIONS_PROJECT__ID` |
| Treating `iterator.Done` from the first `Next()` as an error | No series matched the filter in the interval -- an empty result |
| A hand-built client without `defer client.Close()` | Add it (a generated module and `monitoringfx.Module()` close it on stop) |
