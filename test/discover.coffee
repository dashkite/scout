import { test } from "@dashkite/amen"
import assert from "@dashkite/assert"
import { sleep } from "@dashkite/joy/time"

import API, { discover, seed, clear } from "../src"
import {
  sampleApi
  withApiServer
  assertRejectsTypeError
  assertThrowsTypeError
} from "./helpers/server"

bypassHeaders = [
  { "cache-control": "max-age=0" }
  { "cache-control": "no-store" }
  { "cache-control": "no-cache, max-age=60" }
  { "cache-control": "max-age=60", age: "60" }
]

invalidInputs = [
  null
  undefined
  123
  {}
  []
  ""
  "ftp://example.com"
  "mailto:a@b.com"
  "api.example.com/bad"
  "api.example.com?q=1"
  "https://invalid host"
  "https://user:pass@example.com"
  new URL "ftp://example.com"
  new URL "data:text/plain,hi"
  new URL "https://user:pass@example.com"
  { domain: "ftp://example.com" }
  { domain: "api.example.com/bad" }
  { domain: "mailto:a@b.com" }
  { domain: 123 }
]

invalidOrigins = [
  "ftp://example.com"
  "mailto:a@b.com"
  "api.example.com/bad"
  "https://user:pass@example.com"
  new URL "ftp://example.com"
  new URL "data:text/plain,hi"
  new URL "https://user:pass@example.com"
  { domain: "ftp://example.com" }
  { domain: "api.example.com/bad" }
]

export default ->
  test "discover", [

    await test "concurrent in-flight deduplication", ->
      await withApiServer delay: 40, ( origin, state ) ->
        results = await Promise.all [
          discover origin
          discover "#{ origin }/"
          discover ( new URL "#{ origin }/ignored/path" )
        ]
        assert.equal state.hits, 1
        assert.equal results[ 0 ].version, 1
        assert.equal results[ 0 ].origin, origin
        assert.equal results[ 0 ].domain, ( new URL origin ).host
        assert.deepEqual results[ 0 ], results[ 1 ]
        assert.deepEqual results[ 0 ], results[ 2 ]

    await test "non-2xx response returns undefined without caching", ->
      onRequest = ( req, res, state ) ->
        if state.hits == 1
          res.writeHead 500, "content-type": "application/json"
          res.end ( JSON.stringify error: "boom" )
          true
      await withApiServer { onRequest }, ( origin, state ) ->
        first = await discover origin
        assert.equal first, undefined
        second = await discover origin
        assert.equal state.hits, 2
        assert.equal second.version, 2

    await test "in-flight network failure does not poison cache", ->
      onRequest = ( req, res, state ) ->
        if state.hits == 1
          req.socket.destroy()
          true
      await withApiServer { onRequest }, ( origin, state ) ->
        await assert.rejects -> discover origin
        recovered = await discover origin
        assert.equal state.hits, 2
        assert.equal recovered.version, 2

    await test "resolved memoization hit returns cached promise", ->
      headers = "cache-control": "max-age=60, s-maxage=60"
      await withApiServer { headers }, ( origin, state ) ->
        first = await API.discover origin
        second = await ( API.discover origin ).then ( value ) -> value
        assert.equal state.hits, 1
        assert.equal first.version, 1
        assert.equal second.version, 1

    await test "cache-control bypass and Age subtraction", ->
      for headers in bypassHeaders
        await withApiServer { headers }, ( origin, state ) ->
          first = await discover origin
          second = await discover origin
          assert.equal state.hits, 2
          assert.equal first.version, 1
          assert.equal second.version, 2

    await test "bounded max-age=1 expiration and default TTL", ->
      await withApiServer headers: { "cache-control": "max-age=1" },
        ( origin, state ) ->
          first = await discover origin
          cached = await discover origin
          assert.equal state.hits, 1
          assert.equal first.version, 1
          assert.equal cached.version, 1
          await sleep 1100
          refreshed = await discover origin
          assert.equal state.hits, 2
          assert.equal refreshed.version, 2

      await withApiServer headers: { "cache-control": "s-maxage=120" },
        ( origin, state ) ->
          await discover origin
          await discover origin
          assert.equal state.hits, 1

    await test "seed pre-populates, enriches, expires, and evicts", ->
      await withApiServer version: 99, ( origin, state ) ->
        result = API.seed origin, ( sampleApi 1 )
        assert.equal result, undefined
        fromCache = await discover origin
        assert.equal state.hits, 0
        assert.equal fromCache.version, 1
        assert.equal fromCache.origin, origin
        assert.equal fromCache.domain, ( new URL origin ).host

        seed origin, ( sampleApi 2 ), 0.04
        fresh = await discover origin
        assert.equal state.hits, 0
        assert.equal fresh.version, 2
        await sleep 60
        expired = await discover origin
        assert.equal state.hits, 1
        assert.equal expired.version, 99

        seed origin, ( sampleApi 3 ), 0
        afterEvict = await discover origin
        assert.equal state.hits, 2
        assert.equal afterEvict.version, 99

      assert.throws -> seed "https://example.com", "not-an-object"
      assert.throws -> seed "https://example.com", ( sampleApi 1 ), NaN
      assert.throws -> seed "https://example.com", ( sampleApi 1 ), Infinity
      assert.throws -> seed 123, ( sampleApi 1 )

    await test "clear evicts single origin, all, and mid-flight", ->
      await withApiServer ( originA, stateA ) ->
        await withApiServer keepCache: true, ( originB, stateB ) ->
          await discover originA
          await discover originB
          assert.equal stateA.hits, 1
          assert.equal stateB.hits, 1

          assert.equal ( API.clear originA ), undefined
          await discover originB
          assert.equal stateB.hits, 1
          await discover originA
          assert.equal stateA.hits, 2

          clear()
          await discover originA
          await discover originB
          assert.equal stateA.hits, 3
          assert.equal stateB.hits, 2

      await withApiServer delay: 50, ( origin, state ) ->
        inflightCall = discover origin
        clear origin
        first = await inflightCall
        assert.equal first.version, 1
        second = await discover origin
        assert.equal state.hits, 2
        assert.equal second.version, 2

      await withApiServer delay: 50, ( origin, state ) ->
        inflightCall = discover origin
        seed origin, ( sampleApi 77 )
        await inflightCall
        afterSeed = await discover origin
        assert.equal state.hits, 1
        assert.equal afterSeed.version, 77

      assert.throws -> clear 123
      assert.throws -> clear null

    await test "async TypeError rejection on invalid inputs", ->
      clear()
      for input in invalidInputs
        await assertRejectsTypeError ( discover input )

      await assertRejectsTypeError ( discover "https://api.example.com", "extra" )

      for invalidOrigin in invalidOrigins
        assertThrowsTypeError -> seed invalidOrigin, ( sampleApi 1 )
        assertThrowsTypeError -> clear invalidOrigin

    await test "subtract Age before clamping max-age ceiling", ->
      headers = "cache-control": "max-age=7200", age: "5000"
      await withApiServer { headers }, ( origin, state ) ->
        first = await discover origin
        second = await discover origin
        assert.equal state.hits, 1
        assert.equal first.version, 1
        assert.equal second.version, 1

    await test "origin normalization across discover, seed, and clear", ->
      await withApiServer ( origin, state ) ->
        uppercaseOrigin = origin.replace "http://", "HTTP://"
        viaUpper = await discover uppercaseOrigin
        assert.equal state.hits, 1
        assert.equal viaUpper.origin, origin
        assert.equal viaUpper.domain, ( new URL origin ).host
        viaLower = await discover origin
        assert.equal state.hits, 1
        assert.equal viaLower.version, 1

        clear uppercaseOrigin
        seed "#{ origin }/", ( sampleApi 7 )
        viaOrigin = await discover origin
        viaUrl = await discover ( new URL "#{ origin }/posts" )
        assert.equal state.hits, 1
        assert.equal viaOrigin.version, 7
        assert.equal viaOrigin.origin, origin
        assert.equal viaUrl.version, 7

        clear ( new URL "#{ origin }/other" )
        fetched = await discover "#{ origin }/posts"
        assert.equal state.hits, 2
        assert.equal fetched.version, 2

      clear()
      seed "API.Example.COM", ( sampleApi 10 )
      seededDomain = await discover "api.example.com"
      seededDomainObj = await discover domain: "API.Example.COM"
      assert.equal seededDomain.origin, "https://api.example.com"
      assert.equal seededDomain.domain, "api.example.com"
      assert.equal seededDomainObj.version, 10
      assert.equal seededDomainObj.origin, "https://api.example.com"
      clear domain: "api.example.com"

      seed { domain: "localhost:3000" }, ( sampleApi 11 )
      seededPort = await discover "localhost:3000"
      assert.equal seededPort.origin, "https://localhost:3000"
      assert.equal seededPort.domain, "localhost:3000"
      assert.equal seededPort.version, 11
      clear domain: "localhost:3000"
      clear()

  ]
