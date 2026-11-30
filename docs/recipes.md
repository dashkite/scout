# Usage Guides

## Discovering an API Description

Before creators can analyze an API, they must locate its description document. Scout simplifies this process by resolving an origin, domain, or `URL` into a structured API description while automatically deduplicating concurrent in-flight requests and memoizing responses within bounded `Cache-Control` `max-age` limits.

```coffeescript
import { discover } from "@dashkite/scout"

# retrieve the description from a known origin
api = await discover "https://api.example.com"
```

1. Import the discovery function from the library.
2. Supply the origin, domain, or `URL` of the target service.
3. Await the function to retrieve the resolved and memoized API description.

## Seeding and Clearing the Discovery Cache

Applications often load an API description during startup (for example, inside an application bootstrap flow) and want downstream helpers to reuse it immediately without issuing another network request. Scout supports pre-populating the in-memory cache with `seed` and invalidating single origins or the entire cache with `clear`.

```coffeescript
import { seed, discover, clear } from "@dashkite/scout"

# pre-populate from a startup API payload with a 300-second TTL
seed "https://api.example.com", startupApi, 300

# subsequent discovery resolves from memory with zero HTTP requests
api = await discover "https://api.example.com"

# evict a single origin or omit the argument to clear all entries
clear "https://api.example.com"
```

1. Import `seed`, `discover`, and `clear` from the library.
2. Call `seed` with the target origin, the API description object, and an optional TTL in seconds (defaulting to 60 seconds and capped at 3600 seconds).
3. Invoke `discover` anywhere in the application to retrieve the enriched, cached description without extra network calls.
4. Call `clear` with an origin to evict a stale entry, or with no arguments to reset all cached and in-flight state.

## Navigating API Descriptions

Developers often need to extract deeply nested property values from an API description. Scout enables this task by providing utility functions that handle structural lookups, avoiding complex and repetitive property checks across the codebase.

```coffeescript
import { get, description } from "@dashkite/scout"

# assume api contains a loaded description
postResponse = get "person.post.response", api
docString = description "person", api
```

1. Import the necessary lookup utilities from the library.
2. Supply a logical dot-delimited path indicating the structure, such as `resource.method.signature` for a response, or simply the resource name for its documentation.
3. Provide the API description to extract the associated property.

## Evaluating Request and Response Signatures

When preparing an HTTP request or handling a response, creators must ensure the payload matches the expected schema, that the client provides appropriate authorization, and that expected response statuses are handled. Scout streamlines this validation by extracting specific signature constraints directly from the logical path.

```coffeescript
import { schema, authorization, accept, statuses } from "@dashkite/scout"

# assume api contains a loaded description
payloadSchema = schema "person.post.request", api
authSchemes = authorization "person.post", api
mediaTypes = accept "person.post", api
expectedStatuses = statuses "person.post", api

# implementation of payload validation goes here
# validate payload against payloadSchema
```

1. Import the signature extraction functions.
2. Pass the logical path of the target method or signature along with the API description.
3. Inspect the returned schema, acceptable media types, authorization requirements, and normalized response statuses before dispatching or handling the network request.

## Encoding Resource Specifiers

When building requests, creators must translate logical resource representations into literal URL targets. Scout accomplishes this natively by resolving API templates against binding variables.

```coffeescript
import { encode } from "@dashkite/scout"

specifier = 
  name: "person"
  bindings:
    id: "123"

# assume api contains a loaded description
target = encode specifier, api
```

1. Construct a resource specifier object detailing the target resource name and its template bindings.
2. Call the encoder function with the specifier and the overall API description.
3. Use the returned URL target path to perform network requests.

## Decoding URL Targets

Serverside frameworks must translate incoming URL targets back into logical resource specifiers to route requests accurately. Scout provides a decoding mechanism that reverses the encoding process, identifying the matched resource and extracting its traits.

```coffeescript
import { decode, traits } from "@dashkite/scout"

# assume api contains a loaded description
# assume targetPath represents an incoming request target
targetPath = "/person/123?include=profile"

specifier = decode targetPath, api
resourceTraits = traits specifier.name, api
```

1. Provide the literal URL target (or a request object with a `target` property) and the API description to the decoder function.
2. Scout matches explicit query templates against the full target first, and falls back to matching the pathname before `?` against path-only templates when no exact match exists.
3. Receive the corresponding resource specifier, which includes the matched resource name and any populated binding variables (or `undefined` when no template matches).
4. Optionally query the traits of the identified resource to retrieve abstract structural metadata.
