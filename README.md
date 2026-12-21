# oncemoreintotheabyss.github.io

The website: a home page and the [browser](https://github.com/oncemoreintotheabyss/browser)'s conformance site, at <https://oncemoreintotheabyss.github.io/>.

## How it works

The browser's packages commit their conformance results in `Packages/<Name>/Tests/ConformanceResults/`, beside their expected-failure lists.
After each merge in the browser repo that changes those files, every hour, and on every push here, the Site workflow fetches them and builds the site from them.
It deploys only when the data or this repo changed since the last deployment.

## Scripts

- `script/bootstrap`: install the gems.
- `script/fetch-browser`: fetch the browser repo's data into `tmp/browser`, w3c/browser-specs' index, for each spec's standing upstream, into `tmp/browser-specs`, and the web-features package, for each spec's Baseline status, into `tmp/web-features`.
- `script/build`: build the site into `_site`.
- `script/server`: fetch, build, and open the site.
- `script/test`: run the specs.
- `script/cibuild`: lint and run the specs, as CI does.
