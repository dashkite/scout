import { generic } from "@dashkite/joy/generic"
import * as Type from "@dashkite/joy/type"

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

discoverOrigin = ( origin ) ->
  key = normalizeOrigin origin
  response = await fetch key,
    method: "get"
    headers: accept: [ "application/json" ]
  if response.ok
    api = await response.json()
    domain = getDomain key
    { api..., origin: key, domain }

discoverSky = ({ domain, lambda }) ->
  key = normalizeOrigin { domain }
  resolvedDomain = getDomain key
  response = await Sky.fetch {
    domain: resolvedDomain
    lambda
    resource: { name: "description" }
    method: "get"
    headers: accept: [ "application/json" ]
  }
  if response.description == "ok"
    api = JSON.parse response.content
    { api..., origin: key, domain: resolvedDomain }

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
export { discover }
