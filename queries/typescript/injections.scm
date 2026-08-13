; extends

; 1. Support for tagged template literals: glsl`...`
(call_expression
  function: (identifier) @_name
  (#match? @_name "^(glsl|frag|vert)$")
  arguments: (template_string) @injection.content
  (#set! injection.language "glsl"))

; 2. Support for comment tags
(
  (comment) @_comment
  .
  (template_string) @injection.content
  (#match? @_comment "glsl")
  (#set! injection.language "glsl")
)
