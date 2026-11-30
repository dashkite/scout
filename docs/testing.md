# Testing

Scout uses `@dashkite/amen` and `@dashkite/assert` to verify discovery memoization, accessor composition, URL template encoding and decoding, JSON Schema conformance, and browser bundle purity without mocks.

## Running Lint and Tests

Run the linter before executing the test suite:

```bash
npx genie lint
pnpm test
```

Running `pnpm test` (`npx genie test`) automatically compiles both Node and browser targets before running the suite, so do not run `pnpm build` beforehand.

## Test Organization

- `test/index.coffee`: Top-level Amen coordinator importing sibling suites and covering accessor utilities, `statuses`, `traits`, `authorization`, `encode`, and `aggregates`.
- `test/discover.coffee`: Zero-mock `node:http` (`127.0.0.1:0`) tests verifying concurrent in-flight deduplication, non-`2xx` and network failure non-poisoning, resolved memoization hits, `Cache-Control` (`max-age`, `no-store`, `no-cache`, `Age`) handling, bounded TTL expiration, `seed`, `clear`, and origin normalization.
- `test/schema.coffee`: JSON Schema validation suite using Ajv (`response.status` scalar/array forms and `request.authorization` schemes).
- `test/decode.coffee`: URL template and query-string decoding suite covering path templates, query-string fallbacks, explicit query templates, unknown paths, and curried request targets.
- `test/browser.coffee`: Static purity verification over `build/browser/src/**/*.js` confirming pure ES module exports (`discover`, `seed`, `clear`), zero `node:*`, `require`, `module.exports`, or `Buffer` references, and zero dangling relative imports.
- `test/helpers/server.coffee`: Shared local `node:http` server lifecycle, JSON response, `sampleApi` fixture, and `TypeError` assertion helpers used by `test/discover.coffee`.
