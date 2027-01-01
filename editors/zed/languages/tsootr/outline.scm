(function_declaration "fn" @context name: (_) @name) @item
(struct_declaration "struct" @context name: (_) @name) @item
(variant_declaration "variant" @context name: (_) @name) @item
(trait_declaration "trait" @context name: (_) @name) @item
(impl_declaration "impl" @context trait: (_)? @context "for"? @context type: (_) @name) @item
(type_declaration "type" @context name: (_) @name) @item
(contract_declaration "contract" @context name: (_) @name) @item
(derive_declaration "derive" @context name: (_) @name) @item
(test_declaration "test" @context name: (_) @name) @item
(bench_declaration "bench" @context name: (_) @name) @item
(fuzz_declaration "fuzz" @context name: (_) @name) @item
(source_file (let_statement "val" @context pattern: (_) @name) @item)
(field_declaration name: (_) @name) @item
(case_declaration name: (_) @name) @item
