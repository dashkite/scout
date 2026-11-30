# Technical Notes

### The Accessor Pattern and Space-Time Tradeoffs

Parsing or navigating large data structures manually is often error-prone, brittle, and unwieldy. Scout implements an accessor pattern to abstract the traversal logic away from the developer.

This approach represents a fundamental space-time tradeoff in computer science. By deferring the navigation into an abstract computation process, we exchange a small amount of runtime computation for savings in code space. It frees creators from encoding repetitive traversal logic across multiple modules, preventing brittleness and simplifying maintenance. This structural accessor pattern is a recurring architectural theme throughout DashKite codebases.

### The Sky API Concept

The foundation of Scout is the Sky API concept, formally described by a [JSON schema](../src/json-schema.yaml) that defines HTTP APIs. 

The Sky API approach is highly prescriptive. It stipulates that authors organize their APIs using distinct HTTP resources and group them under related names that can be expressed with a URL Codex template. This structural discipline enables the creation of abstract resource spaces, explicitly modeling an application's interface as constraint-based hypermedia.

These stipulations are deliberately more restrictive than specifications like OpenAPI, which tend to support arbitrary constructions and a bias for Remote Procedure Call (RPC) interfaces. By adopting the Sky API constraints, we unlock metaprogramming capabilities that offer major implications for interface stability, correctness, compactness, and security. The JSON schema encodes these HTTP-related aspects systematically, providing the groundwork to build interfaces and tooling for both clientside and serverside environments.

### Curried Operations

By default, all utility functions that take more than one argument are curried. This provides an elegant mechanism for developers to construct partially applied functions during functional composition workflows.

### Path Resolution

Functions that accept a path argument support a logical dot-delimited string format (e.g., `"person.post.response"`) or an array format (e.g., `[ "person", "post", "response" ]`). The library handles both forms transparently to maximize flexibility.

### Sky API Description Integration

The Sky API description specification is available directly as a subpath import using `json-schema`. This allows consumers to quickly access the schema validations without manually reading external documentation.

In the schema:

- Every method `response` requires `status`, which may be either a scalar integer (e.g., `200`) or a non-empty array of integers (e.g., `[ 200, 400 ]`). The `statuses` accessor normalizes both forms to an array of integers.
- A method `request` may optionally declare `authorization` as a non-empty array of scheme names (e.g., `[ "rune", "email" ]`).

### Query-String Fallback in `decode`

Because Sky API collection templates are typically path-only (e.g., `/posts`) while incoming requests frequently carry query parameters for pagination or filtering (e.g., `/posts?limit=1` or `/authors?email=a%40b.com`), `decode` resolves targets in two passes:

1. **Exact match pass**: Evaluates `URLCodex.match(template, target)` across all resources and templates so any resource declaring an explicit query template (e.g., `/search?{q}`) takes precedence.
2. **Pathname fallback pass**: If no exact match is found and `target` contains `?`, extracts the pathname prefix before `?` and evaluates `URLCodex.match(template, pathname)` strictly against templates that do not contain `?`. Unmatched paths and targets that fail an explicit query template without a matching path-only template return `undefined`.

### In-Memory Discovery Memoization and Bounded Freshness

Downstream libraries such as `@dashkite/belmont`, `@dashkite/sky-sublime`, `@dashkite/broadway`, and `@dashkite/arbor` call `discover` on every request or locator resolution. To eliminate redundant discovery round-trips while preserving HTTP freshness semantics, `src/discover.coffee` maintains module-level `cache` and `inflight` maps keyed by canonical origin (`( new URL origin ).origin`).

- **Canonical key unification**: Origin strings (with or without trailing slashes or paths), `URL` instances, domain strings, and `{ domain }` objects normalize to the same canonical origin key across `discover`, `seed`, and `clear`.
- **Race-safe in-flight deduplication**: Concurrent `discover` calls for an uncached origin share a single pending promise. Identity guards (`inflight.get(key) == promise`) and a `settled` flag ensure that synchronous throws, network rejections, non-`2xx` responses (`undefined`), and mid-flight `seed` or `clear` calls never poison the cache or evict newer requests.
- **Bounded HTTP freshness alignment**: Response TTLs are derived from `Cache-Control` and `Age` headers. Directives `no-store`, `no-cache`, and `max-age=0` bypass memoization; `max-age=N` ignores `s-maxage`, subtracts any numeric `Age` header, and clamps to a 3600-second ceiling (`MAX_AGE_LIMIT`). When `Cache-Control` or `max-age` is omitted, Scout applies a bounded 60-second default (`DEFAULT_MAX_AGE`).
- **Startup seeding and invalidation**: Application bootstrappers such as `@dashkite/arbor` can call `seed(origin, api, maxAge)` with already-fetched API metadata so subsequent `discover` calls resolve from memory with zero HTTP overhead, and tests or control-plane workflows can evict entries cleanly with `clear(origin?)`.
