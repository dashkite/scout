import Ajv from "ajv/dist/2020"
import { test } from "@dashkite/amen"
import assert from "@dashkite/assert"

import jsonSchema from "../src/json-schema"

SchemaValidator = Ajv
validator = new SchemaValidator allowUnionTypes: true
validateSchema = validator.compile jsonSchema

makeSchemaSpec = ({ request, response }) ->
  method = {}
  method.request = request if request?
  method.response = response if response?
  resources:
    item:
      template: "/items"
      methods:
        post: method

invalidStatuses = [ [], "200", [ "200" ], 200.5 ]
invalidAuthorizations = [ [], "rune", [ 123 ] ]

export default ->
  test "json-schema", [

    test "accepts scalar integer response.status", ->
      assert validateSchema makeSchemaSpec response: { status: 200 }

    test "accepts non-empty integer array response.status", ->
      assert validateSchema makeSchemaSpec response: { status: [ 200, 400 ] }

    test "rejects missing response.status", ->
      for spec in [ { response: {} }, {} ]
        assert !( validateSchema makeSchemaSpec spec )

    test "rejects empty or non-integer response.status", ->
      for status in invalidStatuses
        assert !( validateSchema makeSchemaSpec response: { status } )

    test "supports request.authorization schemes", ->
      valid = makeSchemaSpec
        request:
          authorization: [ "rune", "email" ]
        response:
          status: 200
      assert validateSchema valid

      for authorization in invalidAuthorizations
        invalid = makeSchemaSpec
          request: { authorization }
          response: { status: 200 }
        assert !( validateSchema invalid )

  ]
