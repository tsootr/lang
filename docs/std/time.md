# Time: `std/time`

Points in time, durations, dates and time zones. `Time`, `Instant` and `Duration` are in the prelude; calendar types come from `std/time`:

```tsootr
import std/time.{AmbiguousTime, Date, DateTime, Month, TimeParseError, TimeZone, Weekday};
```

Reading the clock needs the `Clock` capability ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md)), so tests control time with `FakeClock`.

```tsootr
struct Token { issued_at: Time, ttl: Duration }

fn is_expired(token: Token) -> Bool with Clock => Time.now() > token.issued_at + token.ttl;

fn timed<T>(label: Str, f: fn() -> T) -> T with Clock, Stdio {
    val start = Instant.now();
    val result = f();
    println("{label} took {start.elapsed()}");
    result
}

val token = Token { issued_at: Time.now(), ttl: 1s };
timed("work", fn() => sleep(1500ms));
println(is_expired(token));
// Output:
// work took 1.5s
// true
```

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md).

**Which type to use:**

| Type | Is | Use it for |
|---|---|---|
| `Time` | an exact instant, in UTC | timestamps stored in a database, token expiry, log times |
| `Instant` | a reading of a clock that never goes backwards | measuring how long something took, timeouts |
| `Duration` | a length of time | `5s`, `100ms`; the difference between two times |
| `Date` | a calendar day, without time or zone | birthdays, billing days |
| `DateTime` | a date and time of day in a time zone | showing times to users, scheduling "every day at 9:00 in Paris" |

## `Duration`

Written with literals: `3ns`, `10us`, `150ms`, `2s`, `5m`, `1h`, `7d` ([02](https://github.com/tsootr/book/blob/main/02-basics.md#duration-literals)). `1d` is exactly 24 hours; for calendar days, which can be 23 or 25 hours long when clocks change, use `Date.add_days`. Stored as a signed number of nanoseconds; `Plain`.

| Signature | Description |
|---|---|
| `Duration.from_secs(n: Int) -> Duration`, `from_millis`, `from_micros`, `from_nanos` | for values computed at run time |
| `Duration.from_secs_f(x: Float) -> Duration` | from a number of seconds with a fraction, rounded to the nanosecond; panics for NaN and for a length that doesn't fit |
| `Duration.parse(s: Str) -> Duration fails TimeParseError` | a text as `Show` prints it and as in a program: `"1.5s"`, `"1h30m"`, `"-250ms"`. Also `text.parse<Duration>()` |
| `fn as_secs(self) -> Int`, `as_millis`, `as_micros`, `as_nanos` | whole units, rounded down |
| `fn as_secs_f(self) -> Float` | the length in seconds, with a fraction |
| `fn abs(self) -> Duration`, `fn is_negative(self) -> Bool` | the length without its sign; whether it is below zero |
| `Duration.ZERO`, `Duration.MAX` | no time at all; the longest length, about 292 years |
| `+`, `-` between durations; `*`, `/` by an `Int` or `Float`; `/` between durations gives a `Float` | `2 * 1s` scales; `2 + 1s` is a type error |

`Show` prints a short human form (`1.5s`, `250ms`, `2h3m`). `Data` encodes it as an ISO 8601 string in hours, minutes and seconds (`"PT1.5S"`), and reads that and what `Duration.parse` reads.

```tsootr
val budget = 2s;
val spent = Duration.from_millis(750);
println(budget - spent);
println((budget - spent) / budget);       // a fraction
println(spent * 4);
println(Duration.from_secs(3725));
println((try Duration.parse("1h30m")).as_secs_f());
// Output:
// 1.25s
// 0.625
// 3s
// 1h2m5s
// 5400.0
```

## `Time`

| Signature | Description |
|---|---|
| `Time.now() -> Time with Clock` | the current time |
| `Time.from_unix(secs: Int) -> Time`, `Time.from_unix_millis(ms: Int) -> Time` | from seconds or milliseconds since 1970-01-01T00:00:00Z |
| `Time.parse(s: Str) -> Time fails TimeParseError` | RFC 3339, with any offset: `"2026-03-01T09:30:00Z"`, `"2026-03-01T10:30:00.25+01:00"`; a space can take the place of the `T`. Also `text.parse<Time>()` |
| `fn unix(self) -> Int`, `fn unix_millis(self) -> Int` | seconds or milliseconds since 1970-01-01T00:00:00Z, rounded down |
| `fn to_rfc3339(self) -> Str` | in UTC, with a fraction only if there is one: `"2026-03-01T09:30:00.25Z"`. Also its `Show` and `Data` form |
| `fn in_zone(self, tz: TimeZone) -> DateTime` | the date and time of day this instant shows in `tz` |
| `fn date(self) -> Date` | the UTC date |
| `fn truncate(self, unit: Duration) -> Time` | `t.truncate(1h)`: start of the hour in UTC. It never goes forward, also before 1970; panics unless `unit` is above zero |
| `Time - Time -> Duration`, `Time ± Duration -> Time` | the time between two instants; an instant moved by a duration |

A `Time` is a whole number of nanoseconds, from the year 1677 to 2262. `Time.parse` reports an earlier or a later one, and arithmetic that leaves this range panics. A leap second (`23:59:60`) is no valid time.

`Time.now_utc()` is an alias of `Time.now()` kept for readability: a `Time` is always UTC.

```tsootr
val t = try Time.parse("2026-03-01T09:30:00Z");
println(t + 90m);
println(t.truncate(1h));
println(t.unix());
println(Time.from_unix(0));
// Output:
// 2026-03-01T11:00:00Z
// 2026-03-01T09:00:00Z
// 1772357400
// 1970-01-01T00:00:00Z
```

## `Instant`

| Signature | Description |
|---|---|
| `Instant.now() -> Instant with Clock` | the current reading of the steady clock |
| `fn elapsed(self) -> Duration with Clock` | the time since this reading |
| `Instant - Instant -> Duration`, `Instant + Duration -> Instant` | the time between two readings; a reading moved by a duration |

An `Instant` has no meaning outside the running process: don't store or send it.

## `Date`

| Signature | Description |
|---|---|
| `Date.new(year: Int, month: Int, day: Int) -> Option<Date>` | `none` for an invalid date like 2026-02-30. The years are 1 to 9999 |
| `Date.parse(s: Str) -> Date fails TimeParseError` | `"2026-03-01"`, which is also its `Show` and `Data` form |
| `Date.today(tz: TimeZone) -> Date with Clock` | today in that zone |
| `fn year(self) -> Int`, `month(self) -> Month`, `day(self) -> Int`, `weekday(self) -> Weekday` | the parts of the date |
| `fn add_days(self, n: Int) -> Date`, `fn add_months(self, n: Int) -> Date` | months clamp: Jan 31 + 1 month is Feb 28 (or 29) |
| `fn days_until(self, other: Date) -> Int` | the number of days from `self` to `other`; negative if `other` is earlier |
| `fn at(self, hour: Int, minute: Int, tz: TimeZone, second: Int = 0) -> DateTime` | that time of day on this date in `tz`; panics when there is no such time of day. See [changes of the clock](#changes-of-the-clock) |
| `fn at_strict(…) -> DateTime fails AmbiguousTime` | the same, but fails for a time that is skipped or occurs twice |
| `fn format(self, pattern: Str) -> Str` | see [the patterns](#format-patterns); panics for one with a time of day |

Dates are compared with `<` and `==`, and are `Plain` and `Hash`. Arithmetic that leaves the years 1 to 9999 panics.

`Month` has the cases `.January` to `.December`, and `Weekday` has `.Monday` to `.Sunday`. `fn number(self) -> Int` counts them from 1, and `Show` gives the English name.

## `DateTime` and `TimeZone`

| Signature | Description |
|---|---|
| **`TimeZone`** | a place whose clocks show the same time; `Plain`, and `Show` gives its name |
| `TimeZone.UTC` | Coordinated Universal Time |
| `TimeZone.named(name: Str) -> Option<TimeZone>` | `"Europe/Paris"`, from the time zone database in the program; `none` for a name that it doesn't have. Upper and lower case count |
| `TimeZone.fixed(offset: Duration) -> TimeZone` | a zone always `offset` ahead of UTC, with no daylight saving; panics for 24 hours or more, and for a part of a second |
| `TimeZone.local() -> TimeZone with Env, Fs` | the zone of this computer: the variable `TZ`, or else what `/etc/localtime` links to. `UTC` if neither names a zone |
| `fn name(self) -> Str` | `"Europe/Paris"`, `"UTC"`, `"+05:30"` |
| **`DateTime`** | made by `Time.in_zone`, `Date.at` and `DateTime.parse` |
| `fn to_time(self) -> Time` | the exact instant |
| `fn zone(self) -> TimeZone` | its time zone |
| `fn date(self) -> Date`, `hour`, `minute`, `second`, `nanosecond` | the parts of the local date and time |
| `fn offset(self) -> Duration` | offset from UTC at that moment |
| `fn format(self, pattern: Str) -> Str` | see [the patterns](#format-patterns) |
| `DateTime.parse(s: Str, pattern: Str, tz: TimeZone) -> DateTime fails TimeParseError` | reads a local time written with `pattern`, see [the patterns](#format-patterns) |

```tsootr
import std/time.{Date, TimeZone};

val paris = TimeZone.named("Europe/Paris") ?? TimeZone.UTC;
val due = Date.new(2026, 1, 31) ?? return;
println(due.add_months(1));
println(due.weekday());
println(due.days_until(Date.new(2026, 3, 1) ?? return));
val meeting = due.at(9, 0, paris);
println(meeting.to_time());               // 9:00 in Paris is 8:00 UTC in winter
println(meeting.format("dddd D MMMM YYYY, HH:mm"));
// Output:
// 2026-02-28
// Saturday
// 29
// 2026-01-31T08:00:00Z
// Saturday 31 January 2026, 09:00
```

Two `DateTime` are equal when both the instant and the zone are. To compare only the instants, use `to_time`. `Show` gives the local time with its offset: `2026-01-31T09:00:00+01:00`. To move one by a `Duration`, move its `Time`; to the same time on another day, use `Date.add_days` and `at`.

### Changes of the clock

When the clocks of a zone go forward, some times of day don't exist, and when they go back, some occur twice:

1. A time that is skipped counts from the last valid one: where 02:00 becomes 03:00, 02:30 is 03:30.
2. Of a time that occurs twice, `at` and `DateTime.parse` give the first.
3. `Date.at_strict` fails for both.

```tsootr
import std/time.{Date, TimeZone};

val paris = TimeZone.named("Europe/Paris") ?? TimeZone.UTC;
val spring = Date.new(2026, 3, 29) ?? return;
val autumn = Date.new(2026, 10, 25) ?? return;
println(spring.at(2, 30, paris));
println(autumn.at(2, 30, paris));
println((autumn.at(2, 30, paris).to_time() + 1h).in_zone(paris));
_ = spring.at_strict(2, 30, paris) catch { e => { println(e); return } };
// Output:
// 2026-03-29T03:30:00+02:00
// 2026-10-25T02:30:00+02:00
// 2026-10-25T02:30:00+01:00
// 2026-03-29 02:30:00 doesn't exist in Europe/Paris
```

### The time zone database

The data is that of the [IANA](https://www.iana.org/time-zones), with every change since the zones began. Only a program that uses a `DateTime` or a `TimeZone` contains it, about 130 KB. New rules come with a new version of Tsootr. This one has version 2026f.

### Format patterns

| Pattern | Output | Pattern | Output |
|---|---|---|---|
| `YYYY` | 2026 | `HH` | 09 (24-hour) |
| `MM` | 03 | `hh`, `a` | 09, AM |
| `DD`, `D` | 01, 1 | `mm`, `ss` | 30, 05 |
| `MMM`, `MMMM` | Mar, March | `SSS` | 250 (milliseconds) |
| `ddd`, `dddd` | Sun, Sunday | `Z` | +01:00 |
| `M` | 3 | `H`, `h` | 9, 9 |
| `[…]` | the text in the brackets | | |

1. Other letters are a mistake in the pattern, so they panic. Put words in brackets: `"D MMMM [at] HH:mm"`. Everything else stands for itself.
2. `DateTime.parse` needs a pattern with a year, a month and a day. A time of day that isn't in it is 0. Names can be in upper or lower case, and `M`, `D`, `H` and `h` read one or two digits. `h` and `a` need each other.
3. A weekday or an offset (`Z`) in the text must be right for the time in `tz`. The offset also tells which of two equal times is meant.

```tsootr
import std/time.{DateTime, TimeZone};

val t = try DateTime.parse("1 March 2026, 5:07 PM", "D MMMM YYYY, h:mm a", TimeZone.UTC);
println(t.format("ddd, DD MMM YYYY [at] HH:mm:ss.SSS Z"));
// Output: Sun, 01 Mar 2026 at 17:07:00.000 +00:00
```

Month and day names are in English; [`std/time/locale`](time-locale.md) formats them for other languages.

## Recurring schedules: `Schedule` (*planned*)

A `Schedule` describes when something recurs ("every day at 3:00 in Paris", "every 15 minutes") and computes the next time it is due. Running the job is ordinary task code: a loop that sleeps until the next time.

```tsootr no_run
import std/time.{Schedule, TimeZone};
import std/redis.{Redis};
# fn build_report() -> () fails Error {}

val NIGHTLY = Schedule.cron("0 3 * * *", tz: TimeZone.named("Europe/Paris") ?? TimeZone.UTC);

fn nightly_reports(r: Redis) -> Never fails Error with Clock, Log, Net {
    loop {
        sleep(NIGHTLY.next_after(Time.now()) - Time.now());
        guard try r.lock("nightly-report", ttl: 1h) is some(lock) else { continue; };   // one instance only
        build_report() catch e { log.error("nightly report failed", ["error": e]) };
    }
}
```

Start it with `spawn` in the scope that runs the server ([task](task.md)), so it stops when the server shuts down. When several instances of a service run the same schedule, a lock ([redis](redis.md#locks)) makes sure only one of them does the work.

| Signature | Description |
|---|---|
| `Schedule.cron(expr: Str, tz: TimeZone = TimeZone.UTC) -> Schedule` | a cron expression; with a string literal it is checked at compile time, otherwise invalid expressions panic. `Schedule.parse` returns an error instead |
| `Schedule.parse(expr: Str, tz: TimeZone = TimeZone.UTC) -> Schedule fails TimeParseError` | for expressions from configuration |
| `Schedule.every(d: Duration) -> Schedule` | at fixed intervals counted from the Unix epoch: `every(15m)` is due at :00, :15, :30 and :45 |
| `Schedule.daily(hour: Int, minute: Int, tz: TimeZone) -> Schedule` | also `weekly(day: Weekday, hour, minute, tz)` |
| `fn next_after(self, t: Time) -> Time` | the first time strictly after `t` when the schedule is due |
| `fn upcoming(self, from: Time) -> Iter<Time>` | the following times, in order, without end |

Cron expressions have five fields: minute, hour, day of month, month, day of week.

```tsootr
import std/time.{Schedule};

val every_quarter = Schedule.every(15m);
val weekdays = Schedule.cron("30 9 * * MON-FRI");
val friday = try Time.parse("2026-03-06T10:00:00Z");
println(every_quarter.next_after(friday));
println(weekdays.upcoming(friday).take(2).collect());
// Output:
// 2026-03-06T10:15:00Z
// [2026-03-09T09:30:00Z, 2026-03-10T09:30:00Z]
```

| Field | Values | Example |
|---|---|---|
| minute | `0-59` | `*/15`: every 15 minutes |
| hour | `0-23` | `9-17`: every hour from 9 to 17 |
| day of month | `1-31` | `1,15` |
| month | `1-12` or `JAN-DEC` | `*` |
| day of week | `0-6` (Sunday is 0) or `SUN-SAT` | `MON-FRI` |

`@daily`, `@hourly`, `@weekly` and `@monthly` are accepted as shortcuts. Times are computed in the schedule's time zone: on a day when clocks change, a time that doesn't exist (02:30 when clocks jump to 03:00) runs at the first valid instant after it, and a time that occurs twice runs once.

## Errors

```tsootr fragment
@derive(Error, Eq, Debug)
@{ msg: "invalid time {input:?}: {reason}" }
struct TimeParseError { input: Str, reason: Str }

@derive(Error, Eq, Debug)
variant AmbiguousTime {
    @{ msg: "{local} doesn't exist in {zone}" }
    Skipped(local: Str, zone: Str),
    @{ msg: "{local} occurs twice in {zone}" }
    Twice(local: Str, zone: Str),
}
```

`Schedule.parse` reports invalid cron expressions with the same error type.

## The capability `Clock`

| Method | Description |
|---|---|
| `fn now(self) -> Time` | what `Time.now()` gives |
| `fn timeline(self) -> Timeline` | the time that `Instant`, `sleep`, `timeout` and `after` follow |

`SystemClock` of `std/prelude` is the clock of the system, which `main` starts with. In a test it is virtual, so a test can use it with `using Clock = SystemClock`. An implementation that wraps another clock gives that one's `timeline()`. Only `FakeClock` makes a new `Timeline`.

## Testing

`FakeClock` ([testing](testing.md#fake-time)) implements `Clock`:

```tsootr
import std/testing.{FakeClock};

test "tokens expire after their ttl" {
    val clock = FakeClock.at("2026-03-01T00:00:00Z");
    using Clock = clock {
        val t = Token { issued_at: Time.now(), ttl: 1h };
        clock.advance(2h);
        expect(is_expired(t));
    }
}
```

## See also

- [time-locale](time-locale.md) for month and day names in other languages.
- [task](task.md) for `sleep`, `timeout` and `after`.
- [testing](testing.md#fakes) for `FakeClock`.
- [12](https://github.com/tsootr/book/blob/main/12-capabilities.md) for the `Clock` capability.

## Design rationale

- **Separate types for separate questions.** "When did it happen?" (`Time`), "how long did it take?" (`Instant`) and "what does the calendar say?" (`Date`, `DateTime`) have different correct answers when clocks are adjusted or zones change. Separate types stop a duration from being measured with a clock that can jump backwards.
- **`Time` is always UTC.** A time zone matters only when a time is shown to a person or entered by one, so zones appear only in `DateTime`.
- **The clock is a capability.** Code that reads the time says so in its signature, and tests replace the clock with `FakeClock`, so expiry, timeouts and schedules are tested without waiting.
- **Time zone data in the binary.** The rules change several times a year; embedding them makes results the same on every machine the binary runs on.
- **The first of two equal times.** Calendars (RFC 5545) and most other languages choose it, so a meeting means the same everywhere. `at_strict` is for code that has to ask.
