**REQUIRED BACKGROUND:** `references/start.md`, `references/wrapper/config.md`.

client-go through boost: the cluster's `*rest.Config`, the typed
`*kubernetes.Clientset`, the `dynamic.Interface` (any resource, custom
resources included, as `*unstructured.Unstructured`), a shared informer per
resource, a resource cache, and leader election on a Lease.

```go
import client "github.com/xgodev/boost/factory/contrib/k8s.io/client-go/v0"

cfg, err := client.NewConfig(ctx)                 // *rest.Config
cs, err := client.NewClientsetForConfig(cfg)      // *kubernetes.Clientset
dyn, err := client.NewDynamicClientForConfig(cfg) // dynamic.Interface
```

| Function | Returns |
|---|---|
| `NewConfig(ctx)`, `NewConfigWithConfigPath(ctx, path)`, `NewConfigWithOptions(ctx, o)` | `*rest.Config, error` |
| `NewDynamicClient(ctx)`, `NewDynamicClientWithConfigPath`, `NewDynamicClientWithOptions` | `dynamic.Interface, error` |
| `NewClientsetForConfig(cfg)`, `NewDynamicClientForConfig(cfg)` | the client for an existing `*rest.Config`, `error` |
| `NewDynamicInformer(dyn, gvr, namespace, resync)` | `cache.SharedIndexInformer` of `*unstructured.Unstructured`, indexed by namespace; `""` = all namespaces |
| `NewResourceCache(dyn, gvr, namespace)` | `*ResourceCache` (below) |
| `NewClientset`, `NewClientsetWithConfigPath`, `NewClientsetWithOptions` | **deprecated**: a build error ends as a log line and a `nil` client -- never in new code |

Build the `*rest.Config` once and derive every client from it.

## Keys

Root `boost.factory.k8s` (env `BOOST_FACTORY_K8S_*`). No QPS/burst tunables.

| Key | Default | |
|---|---|---|
| `.type` | `KUBECONFIG` | `KUBECONFIG` reads the kubeconfig file; `INCLUSTER` the pod's service account |
| `.kubeConfigPath` | `~/.kube/config` | env `BOOST_FACTORY_K8S_KUBE__CONFIG__PATH` |
| `.kubeConfigContext` | `""` (current) | env `BOOST_FACTORY_K8S_KUBE__CONFIG__CONTEXT` |

In a pod set `type=INCLUSTER`. Out of the cluster (dev, a one-off job) keep
`KUBECONFIG` and point `.kubeConfigPath` / `.kubeConfigContext` at it.

## Custom resources: ResourceCache

A list+watch cache of one resource (a CRD, typically) that signals changes
and writes the status subresource -- what a controller or a reader of custom
resources needs, instead of hand-made list/watch code.

```go
gvr := schema.GroupVersionResource{Group: "example.com", Version: "v1", Resource: "widgets"}

c := clientfx.NewResourceCache(lc, dyn, gvr, "") // fx: syncs on start, stops with the app

// without fx
c := client.NewResourceCache(dyn, gvr, "")
if err := c.Start(ctx); err != nil { ... } // blocks until synced; error when ctx ends first
defer c.Stop()

for range c.Changes() {                // coalesced: one value for any number of changes
    for _, u := range c.List() { ... } // re-read the whole list
}
u, ok := c.Get(ns, name)
updated, err := c.PatchStatus(ctx, ns, name, map[string]any{"conditions": conds})
```

- `PatchStatus` is a merge patch `{"status": status}` on the `/status`
  subresource; errors come as client-go returns them (`apierrors.IsNotFound`, ...).
- `Informer()` exposes the underlying `cache.SharedIndexInformer`; for a
  bare informer use `NewDynamicInformer` and `cache.WaitForCacheSync`.
- client-go opens a watch-list stream by default and falls back to
  LIST+WATCH on an API server without it; the dynamic client speaks both, so
  no opt-out is needed.

## Leader election

Runs work only on the replica that holds a `coordination.k8s.io` Lease; the
others wait and take over when the leader stops renewing.

```go
import "github.com/xgodev/boost/factory/contrib/k8s.io/client-go/v0/leaderelection"

e, err := leaderelection.NewElector(ctx, cs) // kubernetes.Interface
err = e.Lead(ctx, func(ctx context.Context) error {
    return reconcile(ctx) // runs only while leading; ctx ends when the leadership ends
})
```

`Lead` blocks until this replica holds the Lease, runs the work, and
releases the Lease when it returns. It returns the work's error, `nil` when
the work returns `nil`, `nil` when `ctx` ends (work not started never
starts), and an `Internal` error when the leadership is lost while `ctx` is
alive. `NewElector*` fails with `NotValid` on an invalid Lease name or
namespace. The identity is the hostname (the pod name).

Root `boost.factory.k8s.leaderelection` (env `BOOST_FACTORY_K8S_LEADERELECTION_*`);
a second election reads another root with `NewElectorWithConfigPath(ctx, cs, path)`.

| Key | Default | |
|---|---|---|
| `.namespace` | `""` | empty = the pod's namespace (outside a pod it is an error) |
| `.name` | `""` | DNS-1123 name; empty = `boost.applicationName`, whose default is not valid -- set one of the two |
| `.leaseDuration` | `15s` | env `..._LEASE__DURATION` |
| `.renewDeadline` | `10s` | env `..._RENEW__DEADLINE` |
| `.retryPeriod` | `2s` | env `..._RETRY__PERIOD` |

The service account needs `get`, `create` and `update` on `leases` in the
Lease namespace.

## fx

| Module | Provides |
|---|---|
| `fx/modules/factory/contrib/k8s.io/client-go/v0` (`clientfx`) | `*rest.Config`, `*kubernetes.Clientset`, `dynamic.Interface` from the same config; a build error fails the app start. Also `clientfx.NewResourceCache(lc, dyn, gvr, namespace)` |
| `fx/modules/factory/contrib/k8s.io/client-go/v0/leaderelection` | `*leaderelection.Elector` on the module's `*kubernetes.Clientset` |

## Red flags

| Red flag | Fix |
|---|---|
| `kubernetes.NewForConfig` / `dynamic.NewForConfig` / `rest.InClusterConfig` by hand | `client.NewConfig(ctx)` + `NewClientsetForConfig` / `NewDynamicClientForConfig` |
| `client.NewClientset(ctx)` in new code | Deprecated (`nil` on error) -- `NewConfig` + `NewClientsetForConfig` |
| Hand-made list/watch loop over a custom resource | `ResourceCache` (or `NewDynamicInformer`) |
| Hand-rolled leader election (a lock row, a ConfigMap, `tools/leaderelection` directly) | `leaderelection.NewElector` + `Lead` |
| Hardcoded kubeconfig path | `BOOST_FACTORY_K8S_KUBE__CONFIG__PATH` |
| Watch or `Lead` without the lifecycle context | Pass it -- a leaked watch spends API server quota, and `Lead` stops only when `ctx` ends |
