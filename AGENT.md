# Agent instructions

The browser repo's root `AGENT.md` applies here too: how to work, commits, pull requests, issues, and style.
Issues for this repo are filed in the browser repo, with the `tooling` label.
This file adds what is specific to this repo.

- Ruby only, with its standard library at build time; gems are for linting and specs.
- Run `script/cibuild` before every commit.
- The site's pages are plain files with relative links, so they work from any folder or host.
- The browser repo's data is fetched at build time and never committed here.
- The conformance pages are generated; the home page and the 404 page are written by hand in `home/`.
- `home/404.html` is the exception to relative links: GitHub Pages serves it at whatever missing path was asked for, so its links start at the root (`/vendor/…`, `/spec/`).
- Links to the old address, `/browser/spec/`, are not redirected.
- No pass counts in this file or the README: they live in the browser repo's committed results.
