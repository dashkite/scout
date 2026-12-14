# Testing

Scout uses `@dashkite/amen` and `@dashkite/assert` to verify stateless discovery, accessor composition, URL template encoding and decoding, JSON Schema conformance, and browser bundle purity without mocks.

## Running Tests

Execute the test suite directly (running `pnpm test` automatically compiles both Node and browser targets via `genie test`, so do not run `pnpm build` beforehand):

```bash
pnpm test
```

## Test Organization

- `test/index.coffee`: Top-level Amen coordinator importing sibling suites and covering accessor utilities, `statuses`, `traits`, `authorization`, `encode`, and `aggregates`.
- `test/discover.coffee`: Zero-mock `node:http` (`127.0.0.1:0`) and protocol tests verifying stateless repeated `fetch` and `Sky.fetch` discovery, canonical origin normalization, non-`2xx` / non-`"ok"` `undefined` responses, network failure rejections, async `TypeError` rejections, and absence of `seed` / `clear` exports.
- `test/schema.coffee`: JSON Schema validation suite using Ajv (`response.status` scalar/array forms and `request.authorization` schemes).
- `test/decode.coffee`: URL template and query-string decoding suite covering path templates, query-string fallbacks, explicit query templates, unknown paths, and curried request targets.
- `test/browser.coffee`: Static purity verification over `build/browser/src/**/*.js` confirming pure ES module `discover` export (without `seed` or `clear`), zero `node:*`, `require`, `module.exports`, or `Buffer` references, and zero dangling relative imports.
- `test/helpers/server.coffee`: Shared local `node:http` server lifecycle, JSON response, `sampleApi` fixture, and `TypeError` assertion helpers used by `test/discover.coffee`.
