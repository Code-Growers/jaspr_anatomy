# Changelog

## 0.1.0-dev.4

- Security: the overlay and `inspect` read the page's description only from the script the server added, never from other content of the page.
- Security: the overlay does not link a source location to a `javascript:`, `data:` or `vbscript:` address.
- Security: `inspect` sends the headers from `--header` and `--cookie` only to the origin of the address it was given. `--crawl` stays on that origin, scheme included, also when a page redirects. If the address itself redirects to another origin, the crawl may continue there, without those headers.
- Security: reports show control characters in names, keys, ids and classes as visible text, replace backticks, and shorten very long values.
- Security: `scan` does not save its result through a symbolic link. It prints the report and says why nothing was saved.
- Security: with `Anatomy` enabled, responses vary on the `X-Jaspr-Anatomy` header and the cookie, and pages that carry anatomy data are sent with `Cache-Control: no-store`.

## 0.1.0-dev.3

- Fixed: with `PUB_CACHE` set to another folder, the overlay, `inspect` and `scan` treated components of dependencies as part of the project.

## 0.1.0-dev.2

- `Anatomy` also works in the browser. Around the client root it lets the overlay follow what `@client` components build after load, and it gives client-mode apps the overlay without a server.
- The overlay keeps the selection when part of the page re-renders.
- Release builds of the client leave the overlay program out.
- Fixed: support for Jaspr 0.24.0-beta.3. The package did not compile with it.
- Fixed: a malformed `Cookie` header made pages with `Anatomy` fail with status 500.
- Fixed: Alt+Shift+A did nothing on a URL with `?anatomy=0`.

## 0.1.0-dev.1

First version.

- `Anatomy` component: describes the server-rendered component tree below it, for requests that ask.
- In-page overlay: 2D outlines, 3D layers with or without the page's own pixels, and a panel with tree, inventory and reuse findings.
- `inspect` command: component tree, inventory and repeated-markup findings for one or more pages of a running app, as Markdown or JSON.
- `scan` command: component classes and their construction sites, read from source.
- `skills/jaspr-anatomy` for coding agents.
- Requires Jaspr 0.24.0-beta.0 or later in the 0.24 line and Dart 3.13.
