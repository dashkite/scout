import { test } from "@dashkite/amen"
import assert from "@dashkite/assert"

import API, { discover } from "../src"
import * as DiscoverModule from "../src/discover"
import {
  sampleApi
  withApiServer
  assertRejectsTypeError
} from "./helpers/server"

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

withHttpsMappedFetch = ( task ) ->
  originalFetch = globalThis.fetch
  requested = []
  globalThis.fetch = ( input, init ) ->
    requested.push { input, init }
    target = if ( typeof input == "string" ) && ( input.startsWith "https://" )
      input.replace "https://", "http://"
    else
      input
    originalFetch target, init
  try
    await task requested
  finally
    globalThis.fetch = originalFetch

withSkyFetch = ( handler, task ) ->
  hadSky = "Sky" of globalThis
  previousSky = globalThis.Sky
  calls = []
  globalThis.Sky =
    fetch: ( request ) ->
      calls.push request
      handler request, calls
  try
    await task calls
  finally
    if hadSky
      globalThis.Sky = previousSky
    else
      delete globalThis.Sky

export default ->
  test "discover", [

    await test "repeated calls invoke fetch statelessly", ->
      headers = "cache-control": "max-age=60, s-maxage=60"
      await withApiServer { headers }, ( origin, state ) ->
        first = await discover origin
        second = await API.discover origin
        assert.equal state.hits, 2
        assert.equal first.version, 1
        assert.equal second.version, 2
        assert.equal first.origin, origin
        assert.equal first.domain, ( new URL origin ).host

    await test "concurrent calls execute independently without caching", ->
      await withApiServer delay: 30, ( origin, state ) ->
        results = await Promise.all [
          discover origin
          discover "#{ origin }/"
          discover ( new URL "#{ origin }/ignored/path" )
        ]
        assert.equal state.hits, 3
        versions = ( result.version for result in results ).sort()
        assert.deepEqual versions, [ 1, 2, 3 ]
        for result in results
          assert.equal result.origin, origin
          assert.equal result.domain, ( new URL origin ).host

    await test "origin normalization across URL, string, domain, and domain object", ->
      await withApiServer ( origin, state ) ->
        uppercaseOrigin = origin.replace "http://", "HTTP://"
        viaUpper = await discover uppercaseOrigin
        assert.equal state.hits, 1
        assert.equal viaUpper.origin, origin
        assert.equal viaUpper.domain, ( new URL origin ).host

        viaUrl = await discover ( new URL "#{ origin }/posts" )
        assert.equal state.hits, 2
        assert.equal viaUrl.origin, origin
        assert.equal viaUrl.version, 2

      await withApiServer ( origin, state ) ->
        host = ( new URL origin ).host
        await withHttpsMappedFetch ( requested ) ->
          viaDomain = await discover host
          viaDomainObject = await discover domain: host
          assert.equal state.hits, 2
          assert.equal requested[ 0 ].input, "https://#{ host }"
          assert.equal requested[ 0 ].init.method, "get"
          assert.deepEqual requested[ 0 ].init.headers, accept: [ "application/json" ]
          assert.equal viaDomain.origin, "https://#{ host }"
          assert.equal viaDomain.domain, host
          assert.equal viaDomain.version, 1
          assert.equal viaDomainObject.origin, "https://#{ host }"
          assert.equal viaDomainObject.domain, host
          assert.equal viaDomainObject.version, 2

    await test "non-2xx response resolves to undefined", ->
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

    await test "network failure rejects without affecting subsequent calls", ->
      onRequest = ( req, res, state ) ->
        if state.hits == 1
          req.socket.destroy()
          true
      await withApiServer { onRequest }, ( origin, state ) ->
        await assert.rejects -> discover origin
        recovered = await discover origin
        assert.equal state.hits, 2
        assert.equal recovered.version, 2

    await test "Sky.fetch stateless dispatch", ->
      handler = ( request, calls ) ->
        if calls.length <= 2
          description: "ok"
          content: JSON.stringify ( sampleApi calls.length )
        else
          description: "not-found"
          content: ""

      await withSkyFetch handler, ( calls ) ->
        first = await discover domain: "API.Example.COM", lambda: "api-fn"
        second = await discover domain: "api.example.com", lambda: "api-fn"
        assert.equal calls.length, 2
        assert.deepEqual calls[ 0 ],
          domain: "api.example.com"
          lambda: "api-fn"
          resource: { name: "description" }
          method: "get"
          headers: accept: [ "application/json" ]
        assert.equal first.version, 1
        assert.equal first.origin, "https://api.example.com"
        assert.equal first.domain, "api.example.com"
        assert.equal second.version, 2

        missing = await discover domain: "api.example.com", lambda: "api-fn"
        assert.equal missing, undefined

        await assertRejectsTypeError (
          discover domain: "api.example.com/bad", lambda: "api-fn"
        )

    await test "async TypeError rejection on invalid inputs", ->
      for input in invalidInputs
        await assertRejectsTypeError ( discover input )

      await assertRejectsTypeError ( discover "https://api.example.com", "extra" )

    await test "does not export seed or clear", ->
      assert.equal API.seed, undefined
      assert.equal API.clear, undefined
      assert.equal DiscoverModule.seed, undefined
      assert.equal DiscoverModule.clear, undefined

  ]
