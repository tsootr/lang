> SYNTAX TEST "text.html.markdown" "tsootr blocks in Markdown"

```tsootr compile_fail E0301
>        ^^^^^^^^^^^^^^^^^^ fenced_code.block.language.attributes.markdown
# struct UserId(Int);
> <- comment.line.hidden.tsootr
fn main() {}
> <-- meta.embedded.block.tsootr storage.type.function.tsootr
>  ^^^^ entity.name.function.tsootr
```

Plain text fn here.
>          ^^ - storage.type
