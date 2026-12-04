# Beej's Guide to C — EPUB builds

Unofficial EPUB builds of [Beej's Guide to C
Programming](https://beej.us/guide/bgc/) by Brian "Beej Jorgensen" Hall.

**[Download the latest EPUB →](../../releases/latest)**

The guide itself, and everything about it, is Beej's. Read it on [his
site](https://beej.us/guide/bgc/), and send corrections
[upstream](https://github.com/beejjorgensen/bgc). This fork only converts
it to EPUB.

## How this fork is laid out

| Branch | Contents |
|---|---|
| `epub` (default) | Only the build tooling: this README, the workflow, the build script |
| `main` | An exact mirror of [`beejjorgensen/bgc`](https://github.com/beejjorgensen/bgc) `main`. Never commit to it |

Each release tag (`v1.1.0`, …) points to the upstream commit the EPUB was
built from.

## How releases happen

`.github/workflows/epub.yml` runs every day and can also be started by hand
from the Actions tab:

1. It syncs `main` with upstream.
2. It reads the version from `VERSION_DATE` in `src/Makefile`.
3. If that version has no release yet, it builds the EPUB with Beej's
   [bgbspd](https://github.com/beejjorgensen/bgbspd) build system (latest
   `master`), runs [epubcheck](https://github.com/w3c/epubcheck) on it, and
   publishes a release.

Upstream commits that don't change the version don't trigger a release. To
rebuild the current version, run the workflow by hand with **force**
checked. That replaces the EPUB on the existing release.

### Changes compared with a plain `make bgc.epub`

`build-epub.sh` patches a temporary copy of bgbspd's epub rule:

- **`--webtex` → `--math-method=mathml`.** Math is built into the book
  instead of loaded as images from a web service.
- **`--lua-filter epub-fixes.lua`.** Removes `startFrom` code-block
  attributes and turns bare email links into `mailto:` links, so the book
  passes epubcheck.

If upstream changes that rule so the patch no longer applies, the build
fails and nothing is released.

## Building locally

```sh
nix develop          # or install pandoc, python3, make, epubcheck yourself
./build-epub.sh                      # clones upstream bgc + bgbspd into a temp dir
./build-epub.sh ../bgc ../bgbspd     # or use existing checkouts
epubcheck dist/bgc-v*.epub
```

## License

The guide is licensed by Beej under [CC BY-NC-ND
3.0](https://creativecommons.org/licenses/by-nc-nd/3.0/). See `LICENSE.md` on
`main`. These EPUBs are an unmodified format conversion, made under that
license's allowance for technical changes needed to use the work in other
formats. They are free and non-commercial.
