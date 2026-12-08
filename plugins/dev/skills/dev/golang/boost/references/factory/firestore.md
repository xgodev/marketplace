**REQUIRED BACKGROUND:** `references/start.md`, `references/wrapper/config.md`, `references/factory/gcp-api.md`, `references/factory/gcp-grpc.md`.

```go
import fs "github.com/xgodev/boost/factory/contrib/cloud.google.com/firestore/v1"

client, err := fs.NewClient(ctx)
if err != nil { log.Fatalf("firestore: %v", err) }
defer client.Close()
```

Configure under `boost.factory.gcp.firestore.*`. Composes `apiOptions.*` (GCP credentials, endpoint) + `grpcOptions.*` (only `tls.enabled` + `tls.insecureSkipVerify` and the plugins reach the dial -- the other registered keys are not applied, `references/factory/gcp-grpc.md`). Override at deploy via `BOOST_FACTORY_GCP_FIRESTORE_*` (camelCase keys take a double underscore: `..._API__OPTIONS_PROJECT__ID`). `plugins ...clientgrpc.Plugin` accepts gRPC interceptors.

## Red flags

| Red flag | Fix |
|---|---|
| `firestore.NewClient(ctx, projectID)` from upstream SDK directly | `fs.NewClient(ctx)` |
| `GOOGLE_CLOUD_PROJECT` via `os.Getenv` | `BOOST_FACTORY_GCP_FIRESTORE_API__OPTIONS_PROJECT__ID` |
| Forgetting `defer client.Close()` | Add it |
