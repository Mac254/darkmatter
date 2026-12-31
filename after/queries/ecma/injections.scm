; extends

((comment) @_marker
  .
  (template_string) @injection.content
  (#lua-match? @_marker "^/%*%s*glsl%s*%*/$")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "glsl"))

((comment) @_marker
  .
  (template_string) @injection.content
  (#lua-match? @_marker "^/%*%s*wgsl%s*%*/$")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "wgsl"))

(call_expression
  function: (identifier) @_tag
  arguments: (template_string) @injection.content
  (#any-of? @_tag "glsl" "frag" "vert")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "glsl"))

(call_expression
  function: (identifier) @_tag
  arguments: (template_string) @injection.content
  (#eq? @_tag "wgsl")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "wgsl"))
