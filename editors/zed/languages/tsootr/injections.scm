; The contents of a text with a tag are a language of their own.
((tagged_string tag: (identifier) @_tag text: (string (string_content) @injection.content))
  (#match? @_tag "^sql$") (#set! injection.language "sql") (#set! injection.combined))
((tagged_string tag: (identifier) @_tag text: (string (string_content) @injection.content))
  (#match? @_tag "^html$") (#set! injection.language "html") (#set! injection.combined))
((tagged_string tag: (identifier) @_tag text: (string (string_content) @injection.content))
  (#match? @_tag "^xml$") (#set! injection.language "xml") (#set! injection.combined))
