# Dates in other languages: `std/time/locale`

Formatting dates and times for readers in a given language and region: month and day names, the usual order of day, month and year, 12- or 24-hour clocks, and relative times such as "3 days ago". The patterns of [time](time.md#format-patterns) always print English names; this module prints the names and layouts of the reader's language.

```tsootr
import std/time/locale.{Locale, Style};
```

No capability is needed, except `Clock` for `relative_now`. The locale data is embedded in the binary.

```tsootr
# import std/time.{Date};
val fr = Locale.parse("fr-FR") ?? Locale.en_us;
val d = Date.new(2026, 3, 1) ?? panic("valid date");

println(fr.date(d, .Long));
println(Locale.en_us.date(d, .Long));
println(fr.date(d, .Short));
println(fr.format(d, "dddd DD MMMM"));
println(fr.relative(-3 * 24h));
// Output:
// 1 mars 2026
// March 1, 2026
// 01/03/2026
// dimanche 01 mars
// il y a 3 jours
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) shows where the locale of a request comes from.

## `Locale`

A locale names a language and, optionally, a region: `"fr"`, `"fr-CA"`, `"pt-BR"`, `"zh-Hant-TW"`.

| Signature | Description |
|---|---|
| `Locale.parse(tag: Str) -> Option<Locale>` | a language tag; `none` if the language isn't known. An unknown region falls back to the language: `"fr-XX"` formats as `"fr"` |
| `Locale.negotiate(accept: Str, supported: List<Locale>) -> Locale` | picks the best of `supported` for an `Accept-Language` header; the first of `supported` if none matches |
| `Locale.en_us`, `Locale.en_gb`, `Locale.root` | constants; `root` gives neutral, language-independent forms |
| `fn tag(self) -> Str` | the normalised tag: `"fr-FR"` |
| `fn hour_cycle(self) -> HourCycle` | `.H12` or `.H24`, the clock readers of this locale expect |
| `fn first_weekday(self) -> Weekday` | `.Monday` in most of Europe, `.Sunday` in the United States |

`Locale` is `Plain`, `Eq`, `Hash`, `Show` and `Data` (as its tag), so it can be stored in a user's settings.

## Formatting

| Signature | Description |
|---|---|
| `fn date(self, d: Date, style: Style) -> Str` | the date in this locale's words and order |
| `fn time(self, t: DateTime, style: Style) -> Str` | the time of day; 12- or 24-hour as the locale expects |
| `fn date_time(self, t: DateTime, style: Style) -> Str` | the date and time of day together |
| `fn format(self, d: DateTime, pattern: Str) -> Str` | the [patterns](time.md#format-patterns) of `std/time`, with this locale's names; also on `Date` |
| `fn month_name(self, m: Month, short: Bool = false) -> Str`, `fn weekday_name(self, w: Weekday, short: Bool = false) -> Str` | the name of a month or a day, or its short form (`mars`, `mar.`) |
| `fn relative(self, d: Duration) -> Str` | `"in 2 hours"`, `"5 minutes ago"`: negative durations are in the past. Rounded to the largest whole unit |
| `fn relative_now(self, t: Time) -> Str with Clock` | `relative(t - Time.now())` |

`Style` chooses how much is written:

| `Style` | `en-US` | `fr-FR` | `de-DE` |
|---|---|---|---|
| `.Short` | 3/1/26 | 01/03/2026 | 01.03.26 |
| `.Medium` | Mar 1, 2026 | 1 mars 2026 | 01.03.2026 |
| `.Long` | March 1, 2026 | 1 mars 2026 | 1. März 2026 |
| `.Full` | Sunday, March 1, 2026 | dimanche 1 mars 2026 | Sonntag, 1. März 2026 |

Prefer a `Style` to a pattern in text for users: the order of day, month and year changes between locales, and a fixed pattern gets it wrong for some readers.

## In templates

```tsootr
import std/html;
import std/html.{Html};
import std/time.{TimeZone};
# struct Order { number: Int, placed_at: Time }

fn order_line(o: Order, loc: Locale, tz: TimeZone) -> Html =>
    html"<li>{o.number}: {loc.date_time(o.placed_at.in_zone(tz), .Medium)}</li>";

val o = Order { number: 42, placed_at: try Time.parse("2026-03-01T17:05:00Z") };
println(order_line(o, Locale.en_us, TimeZone.UTC));
// Output: <li>42: Mar 1, 2026, 5:05 PM</li>
```

The locale and time zone usually come from the user's settings, or from `Locale.negotiate(req.header("Accept-Language") ?? "", supported)` ([http](http.md#request)).

## Testing

Formatting is pure: given the same locale, value and style it returns the same text on every machine, because the locale data is embedded rather than read from the system. `relative_now` follows `FakeClock` ([testing](testing.md#fakes)).

```tsootr
test "dates are shown in the user's language" {
    val d = expect_some(Date.new(2026, 3, 1));
    val de = expect_some(Locale.parse("de-DE"));
    expect_eq(de.date(d, .Full), "Sonntag, 1. März 2026");
}
```

## See also

- [time](time.md) for `Date`, `DateTime`, time zones and the format patterns.
- [http](http.md#request) for the `Accept-Language` header.
- [unicode](unicode.md) for sorting and comparing text in a language.

## Design rationale

- **Styles before patterns.** A fixed pattern bakes one country's order of day, month and year into the code. A `Style` lets the locale choose, so the same code is correct for every reader.
- **Data in the binary.** Reading locale data from the system makes output depend on the machine. Embedding it gives the same text everywhere, which also keeps tests stable.
- **A separate module.** Most services show dates to programs (RFC 3339) rather than people; the locale data stays out of binaries that don't import it.
