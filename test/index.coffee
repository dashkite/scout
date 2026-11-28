import Ajv from "ajv/dist/2020"
import { test, success } from "@dashkite/amen"
import print from "@dashkite/amen-console"
import assert from "@dashkite/assert"

# MUT
import API from "../src"
import jsonSchema from "../src/json-schema"

SchemaValidator = Ajv
validator = new SchemaValidator allowUnionTypes: true
validateSchema = validator.compile jsonSchema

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

makeSchemaSpec = ({ request, response }) ->
  method = {}
  method.request = request if request?
  method.response = response if response?
  resources:
    item:
      template: "/items"
      methods:
        post: method

do ->

  print await test "Scout", [

    test "discover", [
      test "origin"
      test "domain"
      test "sublime"
    ]
    
    test "description", ->
      description = API.description "foo", api
      assert.equal description,
        "This is a test resource."

    test "resources", ->
      resources = API.resources api
      assert.equal resources.length, 3
      assert.equal "foo", resources[0]?.name

    test "resource", ->
      resource = API.resource "foo", api
      assert.equal "foo", resource?.name

    test "templates", ->
      templates = API.templates "foo", api
      assert.equal "/foo", templates[0]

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
      assert.equal "post", methods[0].name

    test "method", ->
      method = API.method "foo.post", api
      assert method.request?

    test "signature", ->
      signature = API.signature "foo.post.response", api
      assert.equal 200, signature.status[0]

    test "types", ->
      types = API.types "foo.post.response", api
      assert.equal "application/json", types[0]

    test "accept", ->
      accept = API.accept "foo.post", api
      assert.equal "application/json", accept[0]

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
          API.statuses response: { status: [ 200, 400 ] }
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

    test "json-schema", [

      test "accepts scalar integer response.status", ->
        spec = makeSchemaSpec response: { status: 200 }
        assert validateSchema spec

      test "accepts non-empty integer array response.status", ->
        spec = makeSchemaSpec response: { status: [ 200, 400 ] }
        assert validateSchema spec

      test "rejects missing response.status", ->
        assert !( validateSchema makeSchemaSpec response: {} )
        assert !( validateSchema makeSchemaSpec {} )

      test "rejects empty or non-integer response.status", ->
        assert !( validateSchema makeSchemaSpec response: { status: [] } )
        assert !( validateSchema makeSchemaSpec response: { status: "200" } )
        assert !( validateSchema makeSchemaSpec response: { status: [ "200" ] } )
        assert !( validateSchema makeSchemaSpec response: { status: 200.5 } )

      test "supports request.authorization schemes", ->
        valid = makeSchemaSpec
          request:
            authorization: [ "rune", "email" ]
          response:
            status: 200
        assert validateSchema valid

        emptyAuth = makeSchemaSpec
          request:
            authorization: []
          response:
            status: 200
        assert !( validateSchema emptyAuth )

        nonArrayAuth = makeSchemaSpec
          request:
            authorization: "rune"
          response:
            status: 200
        assert !( validateSchema nonArrayAuth )

        nonStringAuth = makeSchemaSpec
          request:
            authorization: [ 123 ]
          response:
            status: 200
        assert !( validateSchema nonStringAuth )

    ]

    test "encode", ->
      resource =
        name: "bar"
        bindings:
          baz: "abc"
          buzz: "def"
      assert.equal "/abc/def",
        API.encode resource, api
  
    test "decode", [

      test "path template", ->
        assert.deepEqual ( API.decode "/abc/def", api ),
          name: "bar"
          bindings:
            baz: "abc"
            buzz: "def"

      test "query-string fallback on path-only templates", ->
        decodeApi =
          resources:
            posts:
              template: "/posts"
            post:
              template: "/posts/{post}"
            authors:
              template: "/authors"

        assert.deepEqual ( API.decode "/posts", decodeApi ),
          name: "posts"
          bindings: {}

        assert.deepEqual ( API.decode "/posts?limit=1", decodeApi ),
          name: "posts"
          bindings: {}

        assert.deepEqual ( API.decode "/posts?limit=1&after=abc=", decodeApi ),
          name: "posts"
          bindings: {}

        assert.deepEqual ( API.decode "/posts?title=Foo", decodeApi ),
          name: "posts"
          bindings: {}

        assert.deepEqual ( API.decode "/authors?email=a%40b.com", decodeApi ),
          name: "authors"
          bindings: {}

        assert.deepEqual ( API.decode "/posts/post-1?foo=bar", decodeApi ),
          name: "post"
          bindings:
            post: "post-1"

      test "explicit query template takes precedence over path-only", ->
        decodeApi =
          resources:
            search:
              template: "/search"
            "search-query":
              template: "/search?{q}"
            explicit:
              template: "/only-query?{q}"

        assert.deepEqual ( API.decode "/search?q=hi", decodeApi ),
          name: "search-query"
          bindings:
            q: "hi"

        assert.deepEqual ( API.decode "/search", decodeApi ),
          name: "search"
          bindings: {}

        assert.deepEqual ( API.decode "/only-query?q=hi", decodeApi ),
          name: "explicit"
          bindings:
            q: "hi"

        assert.equal undefined, ( API.decode "/only-query?other=1", decodeApi )

      test "unknown path with query string returns undefined", ->
        decodeApi =
          resources:
            posts:
              template: "/posts"

        assert.equal undefined, ( API.decode "/unknown", decodeApi )
        assert.equal undefined, ( API.decode "/unknown?limit=1", decodeApi )

      test "request object with target carrying query string", ->
        decodeApi =
          resources:
            posts:
              template: "/posts"
            post:
              template: "/posts/{post}"
            authors:
              template: "/authors"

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

    test "aggregates", [
      test "has aggregates"
      test "no aggregates"
    ]

  ]

  if success then process.exit 0 else process.exit 1