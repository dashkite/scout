import { generic } from "@dashkite/joy/generic"
import * as Type from "@dashkite/joy/type"

DEFAULT_MAX_AGE = 60
MAX_AGE_LIMIT = 3600

cache = new Map
inflight = new Map

isURL = Type.isKind URL

isOrigin = ( value ) ->
  if Type.isString value
    lower = value.toLowerCase()
    ( lower.startsWith "https://" ) || ( lower.startsWith "http://" )
  else
    false

hasDomainPortSyntax = ( value ) ->
  if value.startsWith "["
    /^\[[^\]]+\](?::\d+)?$/.test value
  else
    /^[^:]+(?::\d+)?$/.test value

isDomain = ( value ) ->
  if ( Type.isString value ) && ( value.length > 0 )
    !( /[\s/?#@\\]/.test value ) && ( hasDomainPortSyntax value )
  else
    false

isSkyRequest = ( value ) ->
  Sky?.fetch? &&
    ( Type.isObject value ) &&
    ( value.domain? && value.lambda? )

hasDomainProperty = ( value ) ->
  ( Type.isObject value ) && ( isDomain value.domain )

isDomainObject = ( value ) ->
  ( hasDomainProperty value ) && !( isSkyRequest value )

getOrigin = ( domain ) -> "https://#{ domain }"

getDomain = ( origin ) -> ( new URL origin ).host

isHttpProtocol = ( protocol ) ->
  ( protocol == "http:" ) || ( protocol == "https:" )

validateHttpUrl = ( url ) ->
  if ( isHttpProtocol url.protocol ) &&
      ( url.origin != "null" ) &&
      ( url.username == "" ) &&
      ( url.password == "" )
    url.origin
  else
    throw new TypeError "scout: expected HTTP(S) origin, domain, or URL"

normalizeOrigin = ( value ) ->
  if isURL value
    validateHttpUrl value
  else if isOrigin value
    validateHttpUrl ( new URL value )
  else if isDomain value
    validateHttpUrl ( new URL ( getOrigin value ))
  else if hasDomainProperty value
    validateHttpUrl ( new URL ( getOrigin value.domain ))
  else
    throw new TypeError "scout: expected origin, domain, or URL"

hasHeaderName = ( target ) ->
  ([ key ]) -> key.toLowerCase() == target

getHeader = ( headers, name ) ->
  if Type.isFunction headers?.get
    headers.get name
  else if headers? && ( typeof headers == "object" )
    target = name.toLowerCase()
    match = ( Object.entries headers ).find ( hasHeaderName target )
    match?[ 1 ]
  else
    undefined

parseAge = ( headers ) ->
  ageRaw = getHeader headers, "age"
  if ( Type.isString ageRaw ) && ( /^\d+$/.test ageRaw.trim() )
    Number ageRaw.trim()
  else
    0

isBypassDirective = ( part ) ->
  part == "no-store" ||
    part == "no-cache" ||
    ( part.startsWith "no-cache=" )

isMaxAgeDirective = ( part ) -> /^max-age\s*=/.test part

parseDirectiveMaxAge = ( directives ) ->
  if directives.some isBypassDirective
    0
  else
    part = directives.find isMaxAgeDirective
    if part?
      if ( match = part.match /^max-age\s*=\s*"?(\d+)"?$/ )?
        Number match[ 1 ]
      else
        0
    else
      undefined

parseMaxAge = ( headers ) ->
  raw = getHeader headers, "cache-control"
  if Type.isString raw
    directives = ( part.trim().toLowerCase() for part in raw.split "," )
    maxAge = parseDirectiveMaxAge directives
    if maxAge?
      remaining = Math.max 0, maxAge - ( parseAge headers )
      Math.min remaining, MAX_AGE_LIMIT
    else
      DEFAULT_MAX_AGE
  else
    DEFAULT_MAX_AGE

getCached = ( key ) ->
  entry = cache.get key
  if entry?
    if Date.now() < entry.expiresAt
      entry.api
    else
      cache.delete key
      undefined
  else
    undefined

setCached = ( key, api, maxAgeSeconds ) ->
  if maxAgeSeconds > 0
    bounded = Math.min maxAgeSeconds, MAX_AGE_LIMIT
    cache.set key,
      api: api
      expiresAt: Date.now() + ( bounded * 1000 )
  else
    cache.delete key
  return

clearInflight = ( key ) ->
  inflight.delete key
  for flightKey from inflight.keys() when flightKey.endsWith ":#{ key }"
    inflight.delete flightKey
  return

isFiniteNumber = ( value ) ->
  ( Type.isType Number, value ) && ( Number.isFinite value )

seed = ( origin, api, maxAge = DEFAULT_MAX_AGE ) ->
  if Type.isObject api
    if isFiniteNumber maxAge
      key = normalizeOrigin origin
      domain = getDomain key
      seeded = { api..., origin: key, domain }
      clearInflight key
      setCached key, seeded, maxAge
      return
    else
      throw new TypeError "scout: seed maxAge must be a finite number"
  else
    throw new TypeError "scout: seed requires an API description object"

clear = ( origin ) ->
  if origin != undefined
    key = normalizeOrigin origin
    cache.delete key
    clearInflight key
  else
    cache.clear()
    inflight.clear()
  return

fetchOrigin = ( key ) ->
  settled = false
  promise = undefined
  task = do ->
    try
      response = await fetch key,
        method: "get"
        headers: accept: [ "application/json" ]
      if 200 <= response.status < 300
        api = await response.json()
        domain = getDomain key
        result = { api..., origin: key, domain }
        if ( inflight.get key ) == promise
          setCached key, result, ( parseMaxAge response.headers )
        result
    finally
      settled = true
      if ( inflight.get key ) == promise
        inflight.delete key
  promise = task
  if !settled
    inflight.set key, promise
  promise

discoverOrigin = ( origin ) ->
  try
    key = normalizeOrigin origin
    if ( cached = getCached key )?
      Promise.resolve cached
    else if ( pending = inflight.get key )?
      pending
    else
      fetchOrigin key
  catch error
    Promise.reject error

fetchSky = ( key, lambda ) ->
  domain = getDomain key
  flightKey = "sky:#{ lambda }:#{ key }"
  if ( pending = inflight.get flightKey )?
    pending
  else
    settled = false
    promise = undefined
    task = do ->
      try
        response = await Sky.fetch {
          domain, lambda
          resource: { name: "description" }
          method: "get"
          headers: accept: [ "application/json" ]
        }
        if response.description == "ok"
          api = JSON.parse response.content
          result = { api..., origin: key, domain }
          if ( inflight.get flightKey ) == promise
            setCached key, result, ( parseMaxAge response.headers )
          result
      finally
        settled = true
        if ( inflight.get flightKey ) == promise
          inflight.delete flightKey
    promise = task
    if !settled
      inflight.set flightKey, promise
    promise

discoverSky = ({ domain, lambda }) ->
  try
    key = normalizeOrigin { domain }
    if ( cached = getCached key )?
      Promise.resolve cached
    else
      fetchSky key, lambda
  catch error
    Promise.reject error

discover = generic
  name: "discover"
  default: ->
    Promise.reject new TypeError "scout: expected origin, domain, or URL"

generic discover,
  isURL,
  discoverOrigin

generic discover,
  isDomain,
  discoverOrigin

generic discover,
  isDomainObject,
  discoverOrigin

generic discover,
  isOrigin,
  discoverOrigin

generic discover,
  isSkyRequest,
  discoverSky

export default discover
export { discover, seed, clear }
