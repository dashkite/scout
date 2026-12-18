import { test, success } from "@dashkite/amen"
import print from "@dashkite/amen-console"
import assert from "@dashkite/assert"

# MUT
import API from "../src"
import discoverTests from "./discover"
import browserTests from "./browser"
import schemaTests from "./schema"
import decodeTests from "./decode"

api =
  resources:
    foo:
      description: "This is a test resource."
      templates: [ "/foo" ]
      methods:
        post:
          request:
            "content-type": [ "application/json" ]
            schema:
              type: "object"
            authorization: [ "rune" ]
          response:
            status: [ 200 ]
            "content-type": [ "application/json" ]

    bar:
      description: "This is another test resource."
      templates: [ "/{baz}/{buzz}" ]
      # we're currently only using this to test the traits
      # combinator so it doesn't need any further detail

    baz:
      description: "Resource with scalar status and multi-scheme authorization."
      template: "/baz"
      methods:
        get:
          response:
            status: 200
            "content-type": [ "application/json" ]
        put:
          request:
            "content-type": [ "application/json" ]
            authorization: [ "rune", "email" ]
          response:
            status: [ 200, 400 ]
            "content-type": [ "application/json" ]

do ->

  print await test "Scout", [

    await discoverTests()
    await browserTests()

    test "description", ->
      description = API.description "foo", api
      assert.equal description,
        "This is a test resource."

    test "resources", ->
      resources = API.resources api
      assert.equal resources.length, 3
      assert.equal "foo", resources[ 0 ]?.name

    test "resource", ->
      resource = API.resource "foo", api
      assert.equal "foo", resource?.name

    test "templates", ->
      templates = API.templates "foo", api
      assert.equal "/foo", templates[ 0 ]

    test "template", ->
      template = API.template "foo", api
      assert.equal "/foo", template

    test "get", [

      test "resource", ->
        resource = API.get "foo", api
        assert resource.methods?

      test "method"

      test "signature"

    ]

    test "methods", ->
      methods = API.methods "foo", api
      assert.equal 1, methods.length
      assert.equal "post", methods[ 0 ].name

    test "method", ->
      method = API.method "foo.post", api
      assert method.request?

    test "signature", ->
      signature = API.signature "foo.post.response", api
      assert.equal 200, signature.status[ 0 ]

    test "types", ->
      types = API.types "foo.post.response", api
      assert.equal "application/json", types[ 0 ]

    test "accept", ->
      accept = API.accept "foo.post", api
      assert.equal "application/json", accept[ 0 ]

    test "schema", ->
      schema = API.schema "foo.post.request", api
      assert.equal "object", schema.type

    test "statuses", [

      test "array status via path", ->
        assert.deepEqual [ 200 ], API.statuses "foo.post", api
        assert.deepEqual [ 200, 400 ], API.statuses [ "baz", "put" ], api

      test "scalar status via path and currying", ->
        assert.deepEqual [ 200 ], API.statuses "baz.get", api
        assert.deepEqual [ 200 ], ( API.statuses "baz.get" ) api

      test "direct method object with scalar and array status", ->
        assert.deepEqual [ 204 ], API.statuses response: { status: 204 }
        assert.deepEqual [ 200, 400 ],
          API.statuses response: { status: [ 200, 400 ]}
        assert.deepEqual [], API.statuses response: {}

    ]

    test "traits", [

      test "no traits", ->
        traits = API.traits "foo", api
        assert.equal 0, traits.length

      test "has traits", ->
        traits = API
          .traits "bar", api
          .map ({ name }) -> name
        assert.deepEqual [ "baz", "buzz" ], traits
    ]

    test "authorization", [

      test "single scheme", ->
        authorization = API.authorization "foo.post", api
        assert.deepEqual [ "rune" ], authorization

      test "multiple schemes", ->
        authorization = API.authorization "baz.put", api
        assert.deepEqual [ "rune", "email" ], authorization

      test "omitted authorization", ->
        assert.equal undefined, API.authorization "baz.get", api

    ]

    await schemaTests()

    test "encode", ->
      resource =
        name: "bar"
        bindings:
          baz: "abc"
          buzz: "def"
      assert.equal "/abc/def",
        API.encode resource, api

    await decodeTests api

    test "aggregates", [
      test "has aggregates"
      test "no aggregates"
    ]

  ]

  if success then process.exit 0 else process.exit 1
