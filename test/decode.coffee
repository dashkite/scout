import { test } from "@dashkite/amen"
import assert from "@dashkite/assert"

import API from "../src"

decodeApi =
  resources:
    posts:
      template: "/posts"
    post:
      template: "/posts/{post}"
    authors:
      template: "/authors"

queryApi =
  resources:
    search:
      template: "/search"
    "search-query":
      template: "/search?{q}"
    explicit:
      template: "/only-query?{q}"

queryFallbackCases = [
  [ "/posts", { name: "posts", bindings: {} } ]
  [ "/posts?limit=1", { name: "posts", bindings: {} } ]
  [ "/posts?limit=1&after=abc=", { name: "posts", bindings: {} } ]
  [ "/posts?title=Foo", { name: "posts", bindings: {} } ]
  [ "/authors?email=a%40b.com", { name: "authors", bindings: {} } ]
  [ "/posts/post-1?foo=bar", { name: "post", bindings: { post: "post-1" } } ]
]

explicitQueryCases = [
  [ "/search?q=hi", { name: "search-query", bindings: { q: "hi" } } ]
  [ "/search", { name: "search", bindings: {} } ]
  [ "/only-query?q=hi", { name: "explicit", bindings: { q: "hi" } } ]
  [ "/only-query?other=1", undefined ]
]

assertDecodeCases = ( spec, cases ) ->
  for [ input, expected ] in cases
    actual = API.decode input, spec
    if expected?
      assert.deepEqual actual, expected
    else
      assert.equal undefined, actual

export default ( api ) ->
  test "decode", [

    test "path template", ->
      assert.deepEqual ( API.decode "/abc/def", api ),
        name: "bar"
        bindings:
          baz: "abc"
          buzz: "def"

    test "query-string fallback on path-only templates", ->
      assertDecodeCases decodeApi, queryFallbackCases

    test "explicit query template takes precedence over path-only", ->
      assertDecodeCases queryApi, explicitQueryCases

    test "unknown path with query string returns undefined", ->
      assertDecodeCases decodeApi, [
        [ "/unknown", undefined ]
        [ "/unknown?limit=1", undefined ]
      ]

    test "request object with target carrying query string", ->
      assert.deepEqual ( API.decode { target: "/posts?limit=1" }, decodeApi ),
        name: "posts"
        bindings: {}

      curriedRequest = API.decode target: "/posts/post-1?foo=bar"
      assert.deepEqual ( curriedRequest decodeApi ),
        name: "post"
        bindings:
          post: "post-1"

      assert.deepEqual ( ( API.decode "/authors?email=a%40b.com" ) decodeApi ),
        name: "authors"
        bindings: {}

  ]
