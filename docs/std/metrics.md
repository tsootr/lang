# Metrics: `std/metrics`

Counters, gauges and histograms for monitoring a running service, exposed in the Prometheus text format or pushed to an OpenTelemetry collector.

Recording a metric goes through the `Metrics` capability, like logging goes through `Log`: there is no global registry, and tests can check exactly what was recorded. A metric's *definition* (name, help text, labels) is a constant declared once at module level; recording a value needs `with Metrics`.

```tsootr
import std/metrics;
import std/metrics.{Counter, Gauge, Histogram, Metrics};
```

```tsootr
val ORDERS_PLACED = Counter.def("orders_placed_total", "Orders placed", labels: ["plan"]);
val CHECKOUT_TIME = Histogram.def("checkout_seconds", "Time to place an order");

@derive(Show)
variant Plan { Free, Pro }

struct Cart { plan: Plan, items: List<Str> }

fn checkout(cart: Cart) -> Int with Metrics, Clock {
    val timer = CHECKOUT_TIME.start_timer();          // records the elapsed time when dropped
    sleep(200ms);                                     // stands for placing the order
    ORDERS_PLACED.inc(["plan": cart.plan.show()]);
    cart.items.len()
}

val prom = PromMetrics.new();
using Metrics = prom.copy() {
    _ = checkout(Cart { plan: .Pro, items: ["A1"] });
}
for line in prom.render().lines() {
    if line.starts_with("orders_placed_total") || line.starts_with("checkout_seconds_sum") { println(line); }
}
// Output:
// orders_placed_total{plan="Pro"} 1
// checkout_seconds_sum 0.2
```

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities).

## Defining metrics

Definitions are compile-time values (module-level `val`, [02](https://github.com/tsootr/book/blob/main/02-basics.md#bindings)). Names follow the Prometheus conventions: lowercase with underscores, a unit suffix (`_seconds`, `_bytes`), and `_total` for counters. Two definitions with the same name are a compile error.

| Signature | Description |
|---|---|
| `Counter.def(name: Str, help: Str, labels: List<Str> = []) -> Counter` | a number that only goes up |
| `Gauge.def(name: Str, help: Str, labels: List<Str> = []) -> Gauge` | a number that goes up and down |
| `Histogram.def(name: Str, help: Str, buckets: List<Float> = DEFAULT_BUCKETS, labels: List<Str> = []) -> Histogram` | a distribution of values |

## Recording

Each method takes the label values as a map; it can be left out for a metric without labels. A missing or unknown label name is a compile error.

| Type | Signature | Description |
|---|---|---|
| `Counter` | `fn inc(self, labels: Map<Str, Str> = [:]) -> () with Metrics` | adds 1 |
| | `fn add(self, n: Int, labels: Map<Str, Str> = [:]) -> () with Metrics` | adds `n`; panics if `n` is negative |
| `Gauge` | `fn set(self, x: Float, labels: …) -> () with Metrics` | replaces the value |
| | `fn inc(self, labels: …)`, `fn dec(self, labels: …)`, `fn add(self, x: Float, labels: …)` | adds 1, subtracts 1, adds `x` (which may be negative) |
| `Histogram` | `fn observe(self, x: Float, labels: …) -> () with Metrics` | records one value in its bucket, and in the sum and count |
| | `fn start_timer(self, labels: …) -> Timer with Metrics, Clock` | observes the elapsed seconds when the `Timer` is dropped |

Keep label values few and fixed (a plan name, a status code). A user id or a URL as a label creates one series per value and can exhaust memory; the lint `metric-label-cardinality` warns about label values built from request data.

## The `Metrics` capability

| Implementation | Use |
|---|---|
| `PromMetrics.new() -> PromMetrics` | keeps the values in memory for a Prometheus scrape endpoint |
| `OtlpMetrics.new(endpoint: Str) -> OtlpMetrics` | also pushes them to an OpenTelemetry collector |
| `NoMetrics` | records nothing |
| `CaptureMetrics.new()` | for tests (below) |

| Signature | Description |
|---|---|
| `fn handler(self) -> Handler` | on `PromMetrics`: an HTTP handler serving the Prometheus text format |
| `fn render(self) -> Str` | the current values as text |
| `metrics.report_forever(every: Duration = 15s) -> () fails NetError with Metrics, Net, Clock` | pushes to the collector periodically; meant for a long-lived task ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md#long-lived-background-tasks)) |

```tsootr no_run
import std/net/http.{Server, Router};

fn main() -> () fails Error {
    val prom = PromMetrics.new();
    using Metrics = prom.copy() {
        val app = Router.new().get("/metrics", prom.handler());
        try Server.bind(":8080").serve(app);
    }
}
```

The runtime adds its own metrics to every implementation: tasks running and waiting, worker utilisation and allocations, and, for programs that use a GPU, GPU memory and kernel times ([gpu](gpu.md#observability)). `http.middleware.metrics()` adds request counts and latency per route ([http](http.md#middleware)).

## Testing

```tsootr
import std/testing.{FakeClock};

test "each order is counted by plan" {
    val m = CaptureMetrics.new();
    using Metrics = m, Clock = FakeClock.epoch() {
        _ = checkout(Cart { plan: .Pro, items: ["A1", "B7"] });
    }
    expect_eq(m.counter("orders_placed_total", ["plan": "Pro"]), 1);
    expect_eq(m.observations("checkout_seconds"), [0.2]);
}
```

| Signature | Description |
|---|---|
| `fn counter(self, name: Str, labels: Map<Str, Str> = [:]) -> Int` | current value |
| `fn gauge(self, name: Str, labels: …) -> Float` | current value |
| `fn observations(self, name: Str, labels: …) -> List<Float>` | every value a histogram received |

## See also

- [log](log.md) for logs and tracing spans.
- [http](http.md#middleware) for the `metrics()` middleware, which records request counts and latencies.
- [12](https://github.com/tsootr/book/blob/main/12-capabilities.md) for capabilities.

## Design rationale

- **A capability, not a global registry.** Recording a value says `with Metrics`, so tests capture exactly what one call recorded, and two tests running at the same time can't see each other's counts.
- **Definitions are compile-time values.** Names and label sets are checked when the program is built: a duplicate name or a misspelt label is a compile error rather than a broken dashboard.
- **Fixed label sets.** Labels with unbounded values create unbounded series; the lint points at labels built from request data before they reach production.
