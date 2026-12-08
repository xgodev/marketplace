**REQUIRED BACKGROUND:** `references/start.md`, `references/wrapper/config.md`. Composed by `references/factory/bigquery.md`, `references/factory/firestore.md`, `references/factory/monitoring.md`, `references/factory/pubsub.md`. For non-GCP gRPC client/server -> `references/factory/grpc.md`.

## What it provides

gRPC dial options for the cloud.google.com factories. The package registers nothing on its own -- it only exports `ConfigAdd(path)`, which each concrete GCP factory calls at `<service-root>.grpcOptions` (e.g. `boost.factory.gcp.pubsub.grpcOptions`), and `ApplyDialOptions(ctx, *Options, plugins...)`, which the factory turns into `option.WithGRPCDialOption`. There is no `boost.factory.gcp.grpc.*` root.

## What is applied

- `grpcOptions.tls.enabled` -- TLS transport credentials, with `grpcOptions.tls.insecureSkipVerify`.
- The dial options of each `...clientgrpc.Plugin` passed to the factory (`log`, `datadog`, `prometheus` through `@Inject`). The plugins' call options are dropped.

## Registered, NOT applied

`ConfigAdd` also registers these keys with defaults, but `ApplyDialOptions` never reads them -- setting them changes nothing (xgodev/boost#331):

- `grpcOptions.tls.certFile` / `.keyFile` / `.caFile`
- `grpcOptions.initialWindowSize` / `initialConnWindowSize`
- `grpcOptions.hostOverwrite`
- `grpcOptions.connectParams.backoff.*`, `connectParams.minConnectTimeout`
- `grpcOptions.keepalive.time` / `.timeout` / `.permitWithoutStream`

The SDK's own defaults rule keepalive, backoff and window sizes.

## Red flags

| Red flag | Fix |
|---|---|
| Building dial options by hand for a GCP service | Pass `...clientgrpc.Plugin` to the factory, or `@Inject(..., plugins=[...])` |
| Tuning `grpcOptions.keepalive.*`, `connectParams.*`, window sizes or `hostOverwrite` and expecting an effect | Not applied (xgodev/boost#331) -- the SDK defaults stay |
| Mutual TLS through `grpcOptions.tls.certFile` / `keyFile` / `caFile` | Not read -- only `tls.enabled` + `tls.insecureSkipVerify` reach the dial |
| One global gRPC config across mixed GCP and non-GCP services | Use this file ONLY for cloud.google.com factories; generic gRPC uses `references/factory/grpc.md` |
