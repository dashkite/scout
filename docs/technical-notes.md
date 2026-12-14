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

### Stateless Discovery and Canonical Origin Normalization

Scout keeps `src/discover.coffee` completely pure and stateless so discovery introduces no module-level cache or in-flight state.

- **Canonical key unification**: Origin strings (with or without trailing slashes or paths), `URL` instances, domain strings, and `{ domain }` objects normalize to the same canonical origin via `( new URL origin ).origin`, enriching the returned object with `origin` and `domain`.
- **Delegated transport caching**: HTTP(S) targets invoke `fetch(key, { method: "get", headers: { accept: [ "application/json" ] } })` directly on every call, allowing browser `fetch` caches or HTTP intermediaries to honor `Cache-Control` headers natively. Inter-Lambda `{ domain, lambda }` targets invoke `Sky.fetch` for the `"description"` resource directly, relying on Sky Gateway (`Enchant` and `Dracarys`) for response caching.
- **Fail-fast boundary validation**: Non-HTTP(S) schemes, `"null"` origins, URLs containing credentials, and malformed domains reject asynchronously with `TypeError`, while non-`2xx` HTTP responses and non-`"ok"` Sky responses resolve cleanly to `undefined`.
