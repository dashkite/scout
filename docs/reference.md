# Reference Documentation

All functions with more than one argument are curried by default, supporting flexible functional composition.

## accept

$\text{accept}: path \to types$
$\text{accept}: method \to types$

Returns the list of possible accept media types for a request, given either a logical path (and an API description via currying) or a method. This serves as a convenience form of `types` for the response signature.

## aggregates

$\text{aggregates}: name \to resource\_name$
$\text{aggregates}: resource \to resource\_name$

Returns the name of the resource that the given resource aggregates, if any. 

## authorization

$\text{authorization}: path \to schemes$
$\text{authorization}: method \to schemes$

Returns the list of permissible authorization schemes for a method, given either a logical path or a method.

## clear

$\text{clear}: \to \emptyset$
$\text{clear}: origin \to \emptyset$

Evicts cached API descriptions and active in-flight discovery tracking. When `origin` is provided (as an origin string, domain string, `URL`, or `{ domain }` object), it normalizes the origin and removes only that origin's entries. When called without arguments or with `undefined`, it clears all cached and in-flight entries. Throws a `TypeError` if a non-undefined `origin` cannot be normalized.

```coffeescript
assert.equal ( clear "https://api.example.com" ), undefined
assert.equal clear(), undefined
```

## decode

$\text{decode}: target \to specifier$
$\text{decode}: request \to specifier$

Given a URL target (path and optional query) or a request object with a `target` property, and an API description (via currying), returns a resource specifier (`{ name, bindings }`), or `undefined` if no template matches.

Templates are matched in two passes: first by exact `URLCodex.match` against the full `target` across all resources so explicit query templates (such as `/search?{q}`) take precedence; then, if `target` contains `?` and no exact match was found, by matching the pathname before `?` against path-only templates (templates without `?`).

## description

$\text{description}: path \to text$

Given a logical path and an API description, returns the description property associated with the object.

## discover

$\text{discover}: origin \dashrightarrow api$
$\text{discover}: domain \dashrightarrow api$
$\text{discover}: url \dashrightarrow api$
$\text{discover}: sky\_request \dashrightarrow api$

Resolves an API description from an HTTP(S) origin string, domain string, `{ domain }` object, `URL` instance, or Sky request descriptor, normalizing keys via `( new URL origin ).origin` and enriching the result with canonical `origin` and `domain` properties. Invalid inputs, non-HTTP(S) schemes, and URLs with credentials reject asynchronously with a `TypeError`. Concurrent calls for the same normalized origin share a single in-flight request, while resolved `2xx` responses are memoized in memory according to bounded `Cache-Control` freshness (`no-store`, `no-cache`, and `max-age=0` bypass caching; `max-age=N` ignores `s-maxage`, subtracts any numeric `Age` header, and clamps to a 3600-second ceiling; missing `Cache-Control` defaults to 60 seconds). Non-`2xx` responses resolve to `undefined` without caching, and rejected fetches leave the cache unpoisoned.

```coffeescript
api = await discover "https://api.example.com"
assert api.resources?
```

## encode

$\text{encode}: specifier \to target$

Given a resource specifier and an API description (via currying), returns a URL target (path and query).

## get

$\text{get}: path \to description$

Given a logical path and an API description, returns the specified object from within the description or `undefined` if it doesn't exist. The path is a dot-delimited list of *resource, method, signature*.

## method

$\text{method}: path \to method$
$\text{method}: name \to method$

Returns a method given either a path and an API description, or a name and a resource definition.

## methods

$\text{methods}: name \to method\_list$
$\text{methods}: resource \to method\_list$

Returns a list of methods given either a resource name and an API description, or an API resource description directly.

## resource

$\text{resource}: name \to resource$

Returns the resource with the given name from an API description.

## resources

$\text{resources}: api \to resource\_list$

Return a list of resources from an API description.

## schema

$\text{schema}: path \to schema$
$\text{schema}: signature \to schema$

Returns the schema associated with a signature, given either a path and an API description, or a signature directly.

## seed

$\text{seed}: origin \times api \to \emptyset$
$\text{seed}: origin \times api \times max\_age \to \emptyset$

Pre-populates the discovery cache for a normalized `origin` with an enriched copy `{ api..., origin, domain }` and clears any matching in-flight request so an older fetch cannot overwrite the seeded entry. The optional `max_age` parameter specifies the cache lifetime in seconds (defaulting to `60`, clamped to `3600`, or evicting the entry when `<= 0`). Throws a `TypeError` if `api` is not a plain object, `max_age` is not a finite number, or `origin` cannot be normalized.

```coffeescript
assert.equal ( seed "https://api.example.com", api ), undefined
seeded = await discover "https://api.example.com"
assert.equal seeded.origin, "https://api.example.com"
```

## signature

$\text{signature}: path \to signature$
$\text{signature}: name \to signature$

Returns a method signature given either a path and an API description, or a name (request or response) and a method.

## statuses

$\text{statuses}: path \to statuses$
$\text{statuses}: method \to statuses$

Returns the list of possible statuses for a response, given either a path and an API description, or a method directly. A scalar integer `status` in the API description is normalized to a single-element array.

## template

$\text{template}: name \to url\_template$
$\text{template}: resource \to url\_template$

Returns the primary URL template associated with a resource.

## templates

$\text{templates}: name \to url\_template\_list$
$\text{templates}: resource \to url\_template\_list$

Returns the list of URL templates associated with a resource.

## traits

$\text{traits}: name \to traits$
$\text{traits}: resource \to traits$

Returns the list of traits (such as binding variables) for a given resource, which may be specified by name and API description.

## types

$\text{types}: path \to types$
$\text{types}: signature \to types$

Returns the content-types of a signature, given either a path and an API description, or a signature.
