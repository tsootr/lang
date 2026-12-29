# Full-screen terminal interfaces: `std/tui`

Interactive programs that take over the whole terminal window: dashboards, log viewers, queue inspectors, admin consoles that are navigated with the keyboard. The program describes what the screen should show from its state; the module draws it, redrawing only what changed, and delivers keys, mouse clicks, resizes and messages from background tasks as events.

```tsootr
import std/tui;
import std/tui.{App, Frame, Event, Key, Flow, Rect, Layout, Constraint};
import std/tui/widgets.{Block, Text, ListView, ListState, TableView, Gauge, Sparkline, Input, Tabs};
```

Runs through `Stdio` ([io](io.md)); like any program, it needs whatever capabilities its own work uses. For line-by-line output and prompts, [term](term.md) is simpler; use `tui` when the screen must update in place.

The examples use the `QueueStats` type of [fixtures/tui.tsr](fixtures/tui.tsr).

```tsootr
import std/redis.{Redis};

// A live view of the job queues, refreshed every second; j/k to move, q to quit.
struct QueueView {
    queues: List<QueueStats>,
    selected: ListState,
    history: List<Int>,                      // jobs done per second, for the sparkline
}

impl App for QueueView {
    type Msg = List<QueueStats>;

    fn view(mut self, mut f: Frame) -> () {
        val (top, bottom) = Layout.rows([Constraint.min(5), Constraint.len(5)]).split2(f.area());
        val items = self.queues.map(fn(q) => "{q.name:<20} {q.pending:>8} pending  {q.failed:>5} failed");
        f.render(ListView.new(items).block(Block.bordered("Queues")).highlight(.Reverse), top, &self.selected);
        f.render(Sparkline.new(self.history).block(Block.bordered("Throughput")), bottom);
    }

    fn update(mut self, e: Event<Self.Msg>) -> Flow {
        match e {
            .Key(Key.Char('q')) | .Key(Key.Esc) => return .Quit,
            .Key(Key.Char('j')) | .Key(Key.Down) => self.selected.next(self.queues.len()),
            .Key(Key.Char('k')) | .Key(Key.Up) => self.selected.prev(self.queues.len()),
            .Msg(stats) => {
                self.history.push(stats.map(fn(q) => q.done_last_second).sum());
                self.queues = stats;
            }
            _ => {}
        }
        .Continue
    }
}

fn watch(r: Redis) -> () fails Error with Stdio, Clock {
    tui.run(QueueView { queues: [], selected: ListState.new(), history: [] }, fn(tx) {
        loop {                                // runs as a task next to the interface
            try tx.send(try load_queue_stats(r));
            sleep(1s);
        }
    })
}
```

Doc examples have no terminal, so this one drives the app through the virtual terminal of [Testing](#testing):

```tsootr
mut t = tui.test(QueueView { queues: [], selected: ListState.new(), history: [] }, size: (60, 12));
t.msg([QueueStats.sample("emails"), QueueStats.sample("reports")]);
t.key("j");
println(t.state().selected.selected());
println(t.screen().lines().any(fn(l) => l.contains("reports") && l.contains("12 pending")));
// Output:
// some(1)
// true
```

Guide: [13 — Concurrency](https://github.com/tsootr/book/blob/main/13-concurrency.md) for the background task that feeds it, and [term](term.md) for styled text.

## Running an app

| Signature | Description |
|---|---|
| `tui.run<A: App>(own app: A) -> A fails TuiError with Stdio` | takes over the terminal until `update` returns `.Quit`; returns the final state |
| `tui.run<A: App>(own app: A, source: fn(Sender<A.Msg>) -> () fails E) -> A fails TuiError, E with Stdio` | also runs `source` as a task in the same scope; each value it sends arrives as `Event.Msg`. The task is cancelled when the app quits ([task](task.md)) |
| `tui.run_with<A: App>(own app: A, opts: TuiOptions) -> A fails TuiError with Stdio` | the same, with options such as mouse support and the tick interval |

| `TuiOptions` field | Default | Meaning |
|---|---|---|
| `tick` | `none` | `some(250ms)` delivers `Event.Tick` at that interval, for animations and clocks |
| `mouse` | `false` | delivers mouse clicks and scrolling |
| `fps` | `60` | most redraws per second; several events in between produce one redraw |
| `inline` | `none` | `some(rows)` draws in that many rows below the cursor instead of taking over the window, and leaves them on screen at the end |

While it runs, the terminal is in **raw mode** (keys arrive one by one, without being shown) and on the **alternate screen** (a separate buffer, so the shell's contents come back afterwards). The terminal is always restored when `run` ends, whether the app quits, `update` fails, the program panics or receives a terminating signal ([runtime](https://github.com/tsootr/lang/blob/main/docs/rules/28-runtime.md#the-end-of-a-program)). Ctrl-C arrives as an ordinary key event (`Key.Ctrl('c')`), so the app decides what it means; ignoring it is possible, but a second Ctrl-C within a second always quits.

`run` fails with `NotATerminal` if standard input or output is not a terminal: a dashboard started from a script stops at once with a clear message instead of filling a log with escape sequences.

## The `App` trait

| Member | Description |
|---|---|
| `type Msg` | the type of messages from background tasks; `Never` if there are none |
| `fn view(mut self, mut f: Frame) -> ()` | draws the whole screen from the current state. Called after every event that was handled. `mut` only so that widget state (scroll positions) can follow what was drawn; `view` must not do I/O |
| `fn update(mut self, e: Event<Self.Msg>) -> Flow` | changes the state in response to an event; `Flow` is `.Continue` or `.Quit` |

`view` always draws everything; the module compares the result with what is on screen and sends only the cells that changed, so a full redraw costs little.

Long work in response to a key (a database query, a retry of 10 000 jobs) belongs in the background task, not in `update`, which should return quickly so the interface stays responsive. Send a request to the task over a channel of your own, and let it send the result back as a message.

### Events

```tsootr fragment
// declared in std/tui
enum Event<M> {
    Key(Key),
    Mouse(MouseEvent),
    Resize(cols: Int, rows: Int),
    Paste(Str),                     // text pasted at once, not as separate keys
    Tick,
    Msg(M),
}

enum Key { Char(Char), Ctrl(Char), Alt(Char), Enter, Esc, Backspace, Delete, Tab, BackTab,
           Up, Down, Left, Right, Home, End, PageUp, PageDown, Insert, F(Int) }
```

`MouseEvent` has `kind` (`.Down`, `.Up`, `.Drag`, `.ScrollUp`, `.ScrollDown`), `button`, `col` and `row`.

## Layout

The screen is divided into rectangles. A `Layout` splits a `Rect` into rows or columns according to constraints:

| Signature | Description |
|---|---|
| `Layout.rows(c: List<Constraint>) -> Layout`, `Layout.columns(c: List<Constraint>) -> Layout` | a layout that stacks parts top to bottom; side by side |
| `fn split(self, area: Rect) -> List<Rect>` | one `Rect` per constraint, in order |
| `fn split2(self, area: Rect) -> (Rect, Rect)`, `split3`, `split4` | the same as a tuple, for destructuring: `val (top, bottom) = layout.split2(area)`; panics if the layout has a different number of constraints |
| `fn gap(own self, n: Int) -> Layout`, `fn margin(own self, n: Int) -> Layout` | space between parts and around them |
| `Constraint.len(n: Int)` | exactly `n` cells |
| `Constraint.min(n: Int)`, `Constraint.max(n: Int)` | at least / at most `n`, taking a share of the remaining space |
| `Constraint.percent(p: Int)`, `Constraint.ratio(a: Int, b: Int)` | a part of the space |
| `Rect` | `x`, `y`, `width`, `height`; `fn inner(self, margin: Int) -> Rect`, `fn centered(self, w: Int, h: Int) -> Rect` (for dialogs) |

When the terminal is too small for the constraints, parts shrink in order from last to first, down to zero.

## `Frame`

| Signature | Description |
|---|---|
| `fn area(self) -> Rect` | the whole screen |
| `fn render(mut self, w: W, area: Rect) -> ()` | draws a widget |
| `fn render(mut self, w: W, area: Rect, mut state: W.State) -> ()` | for widgets with state kept between frames (the selection of a `ListView`, the scroll position of a `TableView`, the text of an `Input`) |
| `fn set_cursor(mut self, col: Int, row: Int) -> ()` | shows the text cursor there, for text input |

## Widgets

From `std/tui/widgets`. Each widget is a value built with chained methods, and most take a `Block` for a border and title.

| Widget | Description | State |
|---|---|---|
| `Block.bordered(title: Str)` | a border with a title; `.border(.Rounded)`, `.title_right(s)` | a border with a title; `.border(.Rounded)`, `.title_right(s)` |
| `Text.new(s: Styled)` | text, wrapped to the area; `.align(.Center)`, `.scroll(n)` | text, wrapped to the area; `.align(.Center)`, `.scroll(n)` |
| `ListView.new(items: List<Styled>)` | a vertical list that scrolls to keep the selection visible; `.highlight(style)` | `ListState`: `selected() -> Option<Int>`, `select`, `next(len)`, `prev(len)` |
| `TableView.new(header: List<Str>, rows: List<List<Styled>>, widths: List<Constraint>)` | a table with a selectable row | `TableState`, like `ListState` |
| `Input.new()` | a single-line text editor: cursor movement, deletion, history with Up and Down | `InputState`: `fn handle(mut self, k: Key) -> Bool` (whether it used the key), `fn text(self) -> Str` |
| `Gauge.new(ratio: Float)` | a horizontal progress bar; `.label(s)` | a horizontal progress bar; `.label(s)` |
| `Sparkline.new(values: List<Int>)` | a small chart of recent values | a small chart of recent values |
| `BarChart.new(bars: List<(Str, Int)>)` | labelled bars | labelled bars |
| `Tabs.new(titles: List<Str>, selected: Int)` | a row of tabs | a row of tabs |
| `Clear` | erases its area, to draw a dialog on top of other widgets | erases its area, to draw a dialog on top of other widgets |

Text and styles are the `Styled` values of [term](term.md#styles-styled-and-term): `"failed".red()`, `term"{name.bold()} ({n})"`. Inserted text can't send escape sequences to the terminal there either.

A custom widget implements `Widget`: `fn draw(self, area: Rect, mut buf: Buffer) -> ()`, where `Buffer` sets the character and style of each cell (`fn set(mut self, col: Int, row: Int, s: Styled) -> ()`). Widgets with state implement `StatefulWidget`, with a `type State` and a `draw` that also receives `mut state: Self.State`.

## Errors

```tsootr fragment
// declared in std/tui
@derive(Error, Debug)
enum TuiError {
    @{ msg: "a full-screen interface needs a terminal: standard input or output is redirected" }
    NotATerminal,

    @{ msg: "terminal error: {cause}", source: cause }
    Io(cause: IoError),
}
```

## Testing

`tui.test` runs an app on a virtual terminal of a fixed size: no real terminal, no raw mode. Events are sent one at a time, and the screen is read as text, so tests check what the user would see. Under `@deterministic`, messages from background tasks arrive in a reproducible order ([11](https://github.com/tsootr/book/blob/main/11-testing.md#testing-concurrent-code)).

| Signature | Description |
|---|---|
| `tui.test<A: App>(own app: A, size: (Int, Int)) -> TestTerminal<A>` | a virtual terminal of `size` columns and rows |
| `fn key(mut self, k: Str) -> ()` | `"j"`, `"enter"`, `"ctrl+c"`, `"up"`; also `fn send(mut self, e: Event<A.Msg>) -> ()` for any event |
| `fn type_text(mut self, s: Str) -> ()` | one key event per character |
| `fn msg(mut self, m: A.Msg) -> ()` | as if a background task had sent it |
| `fn screen(self) -> Str` | the screen as lines of text, without styles |
| `fn style_at(self, col: Int, row: Int) -> Style` | to check a highlight or a colour |
| `fn state(self) -> A` | the app's current state |
| `fn quit_requested(self) -> Bool` | whether the app returned `.Quit` |

```tsootr
test "j moves the selection and q quits" {
    mut t = tui.test(QueueView { queues: [], selected: ListState.new(), history: [] }, size: (60, 12));
    t.msg([QueueStats.sample("emails"), QueueStats.sample("reports")]);
    t.key("j");
    expect_eq(t.state().selected.selected(), some(1));
    expect_snapshot(t.screen());
    t.key("q");
    expect(t.quit_requested());
}
```

`expect_snapshot(t.screen())` stores the rendered screen as text and shows a diff when it changes ([11](https://github.com/tsootr/book/blob/main/11-testing.md)).

## See also

- [term](term.md) for styled text and simpler line-by-line programs.
- [task](task.md#channels) for the channel that feeds `Msg` events.
- [testing](testing.md) for snapshots.

## Design rationale

- **The screen is a function of the state.** `view` draws everything from the app's state each time; the module compares frames and redraws only what changed. There is no widget tree to keep in sync with the data.
- **Events, including background messages, go through `update`.** All changes to the state happen in one place, one event at a time, so there are no races between the interface and the task that loads data.
- **A virtual terminal for tests.** Reading the screen as text lets tests check what the user sees, without a real terminal or raw mode.
