# Scout

*Convenience functions for working with Sky API descriptions*

[![Hippocratic License HL3-CORE](https://img.shields.io/static/v1?label=Hippocratic%20License&message=HL3-CORE&labelColor=5e2751&color=bc8c3d)](https://firstdonoharm.dev/version/3/0/core.html)

Scout provides convenience utilities for navigating, discovering, and interacting with Sky API descriptions. It handles pure, stateless origin-normalized API discovery and functional metadata extraction.

## Features

- Statelessly discovers Sky API descriptions from origins, domains, `URL` instances, or Sky requests
- Extracts API properties such as resources, methods, authorization schemes, and media types
- Supports functional composition with curried utility functions
- Evaluates URL templates to encode and decode resource specifiers
- Retrieves nested API definitions using logical path traversal

## Installation

```bash
pnpm install @dashkite/scout
```

## Usage

Discover an API description once and extract a resource and its primary URL template:

```coffeescript
import { discover, resource, template } from "@dashkite/scout"

api = await discover "https://api.example.com"
personResource = resource "person", api
endpoint = template personResource
```

## Other Resources

- [Interfaces](docs/interfaces.md)
- [Reference Documentation](docs/reference.md)
- [Usage Guides](docs/recipes.md)
- [Technical Notes](docs/technical-notes.md)
- [Testing](docs/testing.md)
