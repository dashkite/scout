import { generic } from "@dashkite/joy/generic"
import * as Type from "@dashkite/joy/type"
import * as URLCodex from "@dashkite/url-codex"
import resources from "./resources"
import templates from "./templates"

isRequest = ( value ) ->
  ( Type.isObject value ) && value.target?

decode = generic name: "decode"

generic decode,
  isRequest,
  Type.isObject,
  ( request, api ) -> decode request.target, api

# curried form, since we have a unary variant
generic decode,
  Type.isDefined,
  ( value ) ->
    ( api ) -> decode value, api

matchTemplates = ( target, resource, allowQuery ) ->
  for template in templates resource
    continue if !allowQuery && ( template.includes "?" )
    if ( bindings = URLCodex.match template, target )?
      return { name: resource.name, bindings }

matchResources = ( target, allResources, allowQuery ) ->
  for resource in allResources
    if ( matched = matchTemplates target, resource, allowQuery )?
      return matched

generic decode,
  Type.isString,
  Type.isObject,
  ( target, api ) ->
    allResources = resources api
    if ( matched = matchResources target, allResources, true )?
      return matched
    if ( queryIndex = target.indexOf "?" ) != -1
      pathname = target.slice 0, queryIndex
      matchResources pathname, allResources, false

export default decode
export { decode }
