# Tables as text: `std/data/csv` (*planned*)

Reading and writing CSV: tables as text, with a line for each row. Rows are values of a struct.

```tsootr
import std/data/csv;
```

```tsootr
@derive(Csv)
struct Row { sku: Str, qty: Int, price: Decimal }

val text = """
    sku,qty,price
    A1,2,9.99
    "B,7",1,120.00
    """;
val rows = try csv.decode<Row>(text);                  // the header line names the fields
println(rows.map(fn(r) => r.sku));
print(csv.encode(rows));
// Output:
// [A1, B,7]
// sku,qty,price
// A1,2,9.99
// "B,7",1,120.00
```

| Signature | Description |
|---|---|
| `csv.decode<T: Csv>(text: Str) -> List<T> fails CsvError` | every row, typed; the header line names the fields |
| `csv.stream<T: Csv>(mut r: Reader) -> Iter<T> fails CsvError, IoError` | row by row |
| `csv.encode<T: Csv>(rows: List<T>) -> Str` | a header line, then one line per row, quoting where needed |
| `csv.records(text: Str) -> List<List<Str>> fails CsvError` | untyped |
| `CsvOptions { delimiter: Char = ',', header: Bool = true, quote: Char = '"' }` | passed as `options:` to every function |

Field attributes: `csv: (rename: "x")`, `csv: (skip)`, `csv: (default)`.

## Errors

```tsootr fragment
// declared in std/data/csv
@derive(Error, Debug)
@{ msg: "CSV line {line}, column {column:?}: {reason}" }
struct CsvError { line: Int, column: Str, reason: Str }
```

## See also

- [json](json.md), [toml](toml.md), [yaml](yaml.md) and [xml](xml.md) for data that isn't a table.
- [math](math.md#decimal) for `Decimal`, and [io](io.md) for `Reader`.

## Design rationale

- **Typed rows.** `@derive(Csv)` turns rows into values with checked types, so a bad number is reported with its line and column instead of surfacing later.
