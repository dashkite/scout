import http from "node:http"
import assert from "@dashkite/assert"
import { sleep } from "@dashkite/joy/time"

import { clear } from "../../src"

sampleApi = ( version ) ->
  version: version
  resources:
    posts:
      template: "/posts"
      methods:
        get:
          response:
            status: 200

closeServer = ( server ) ->
  server.closeAllConnections?()
  new Promise ( resolve ) -> server.close resolve

withServer = ( handler, task ) ->
  server = http.createServer handler
  await new Promise ( resolve ) ->
    server.listen 0, "127.0.0.1", resolve
  address = server.address()
  origin = "http://127.0.0.1:#{ address.port }"
  try
    await task origin
  finally
    await closeServer server

sendJson = ( res, body, headers = {} ) ->
  res.writeHead 200, {
    "content-type": "application/json"
    headers...
  }
  res.end ( JSON.stringify body )

withApiServer = ( optionsOrTask, maybeTask ) ->
  if maybeTask?
    options = optionsOrTask
    task = maybeTask
  else
    options = {}
    task = optionsOrTask

  clear() unless options.keepCache
  state = hits: 0
  headers = options.headers ? "cache-control": "max-age=60"

  handler = ( req, res ) ->
    state.hits += 1
    await sleep options.delay if options.delay?
    if options.onRequest?
      handled = await options.onRequest req, res, state
      return if handled
    version = options.version ? state.hits
    sendJson res, ( sampleApi version ), headers

  await withServer handler, ( origin ) ->
    await task origin, state

assertRejectsTypeError = ( promise ) ->
  assert ( promise instanceof Promise ),
    "Expected discover to return a Promise"
  rejected = false
  try
    await promise
  catch error
    rejected = true
    assert ( error instanceof TypeError ),
      "Expected TypeError, got #{ error?.constructor?.name }"
  assert rejected, "Expected Promise to reject with TypeError"

assertThrowsTypeError = ( fn ) ->
  threw = false
  try
    fn()
  catch error
    threw = true
    assert ( error instanceof TypeError ),
      "Expected TypeError, got #{ error?.constructor?.name }"
  assert threw, "Expected synchronous TypeError"

export {
  sampleApi
  closeServer
  withServer
  withApiServer
  sendJson
  assertRejectsTypeError
  assertThrowsTypeError
}
