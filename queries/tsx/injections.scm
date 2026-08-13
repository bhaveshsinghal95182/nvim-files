; extends

(variable_declarator
  (comment) @_comment
  value: (template_string
    (string_fragment) @injection.content)
  (#match? @_comment "glsl")
  (#set! injection.language "glsl"))
