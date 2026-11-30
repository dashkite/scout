# Scout Interfaces

This document defines the architectural boundaries for `@dashkite/scout`. For complete signatures, dispatch rules, and parameter details, read [Reference Documentation](reference.md).

## Public Interface

The public interface contains the entry points exported to external consumers from `src/index.coffee` and the `./json-schema` subpath (`src/json-schema.yaml`). Callers at this boundary are untrusted. Public entry points validate preconditions and fail fast on contract violations.

- [`accept`](reference.md#accept): Returns permissible request `content-type` media types for a path or method.
- [`aggregates`](reference.md#aggregates): Returns the parent resource name aggregated by a resource, if any.
- [`authorization`](reference.md#authorization): Returns permissible authorization schemes for a path or method.
- [`clear`](reference.md#clear): Evicts a normalized origin entry or clears all cached and in-flight discovery entries.
- [`decode`](reference.md#decode): Matches a URL target or request object against resource templates to return a resource specifier.
- [`description`](reference.md#description): Extracts the documentation string at a logical API path.
- [`discover`](reference.md#discover): Resolves and memoizes an API description from an origin, domain, `URL`, or Sky request.
- [`encode`](reference.md#encode): Expands a resource specifier into a URL target using API templates.
- [`get`](reference.md#get): Traverses an API description along a dot-delimited or array logical path.
- [`method`](reference.md#method): Returns a method definition by path or resource and method name.
- [`methods`](reference.md#methods): Returns the list of method definitions for a resource.
- [`resource`](reference.md#resource): Returns a single resource definition enriched with `name`, `origin`, and `domain`.
- [`resources`](reference.md#resources): Returns the list of all resource definitions in an API description.
- [`schema`](reference.md#schema): Returns the JSON Schema associated with a signature or logical path.
- [`seed`](reference.md#seed): Pre-populates the discovery cache for a normalized origin with a bounded TTL.
- [`signature`](reference.md#signature): Returns a request or response signature by path or method and signature name.
- [`statuses`](reference.md#statuses): Returns normalized HTTP status codes for a method response.
- [`template`](reference.md#template): Returns the primary URL template associated with a resource.
- [`templates`](reference.md#templates): Returns the list of URL templates associated with a resource.
- [`traits`](reference.md#traits): Extracts template binding variables as resource trait descriptors.
- [`types`](reference.md#types): Returns the list of `content-type` values declared on a signature.
- `./json-schema`: Exports the JSON Schema Draft 2020-12 specification describing valid Sky API description documents.

## Internal Interfaces

Internal interfaces represent boundaries between internal subsystems. Callers at these boundaries are trusted. Internal symbols operate on contract trust and omit duplicate defensive guards.

- **Path Predicate (`src/get.coffee`)**:
  - `isPath`: Identifies string and array logical paths for sibling generic dispatchers such as `src/authorization.coffee` and `src/signature.coffee`.

## Boundary Evolution

Boundaries evolve during active development. Authors adjust boundaries between internal and public interfaces by updating the Contract Triad in lockstep:

1. Code: Add boundary precondition checks when promoting a symbol to public, or remove duplicate guards when demoting to internal.
2. Tests: Update boundary rejection assertions and postcondition tests in the corresponding `test/` module.
3. Documentation: Update both `docs/interfaces.md` and `docs/reference.md`.
