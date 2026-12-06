# attach-data-packages.sh

Documents `attach-data-packages.sh` 2.1.0.

## Purpose

Attaches FreeLing Multilingual's language data packages (one per language, in each of the six package formats) to the GitHub release of their own, `language-data` (made if it does not exist), each under two names: the file's own name, which carries the release, and its stable name, which does not and so stays the same from one release to the next (`freeling-multilingual-data-es.noarch.rpm`, `freeling-multilingual-data-es_all.deb`, `freeling-multilingual-data-es-any.pkg.tar.zst`, `freeling-multilingual-data-es.tar.gz`, `freeling-multilingual-data-es.zip`, `freeling-multilingual-data-es.apk`). The README's install table gives the stable names.

The data packages together come to about 11 GB, twice that with both names, which is more than a single upload step could reliably attach: in the release of 261203 the runner lost contact with GitHub after 118 of them. So this script:

- makes the stable names as hard links, which take no disk space;
- uploads each file on its own, with up to three tries, printing one line per file;
- skips every file the release already holds, fully uploaded, so that running it again after an interruption attaches only what is missing; an asset left half-uploaded is replaced.

## Usage

```bash
packaging/attach-data-packages.sh TAG DIR [FINGERPRINT] [REMOVE_FROM]
```

TAG is the release the packages were built for (261206), the release in their names; DIR the folder holding the data packages under their own names; FINGERPRINT, optional, the fingerprint of the source's `data/` folder, written into the data release's notes so that a release whose data did not change attaches nothing; REMOVE_FROM, optional, a program release whose own data packages are taken away once every one of them is on the data release. After attaching, it takes away the data packages of earlier releases from the data release. `GH_TOKEN` and `GITHUB_REPOSITORY` must be set, as they are in a GitHub workflow; the workflows set `GH_TOKEN` to the repository secret `RELEASE_TOKEN`, so the files are attached under the owner's name.

It is run by two workflows:

- `packages.yml`, job `publish` (a run started by hand with `only` set to `publish`), when the data changed or the data release does not exist;
- `release-data.yml`, started by hand from the Actions tab with the number of an earlier run and the release's tag: it takes the data packages that run built and attaches whatever the release is missing, so a release whose data upload was interrupted can be completed without a new release.

It ends with a count (attached, already attached, not attached) and fails if any file could not be attached.

## Changelog

- 2.1.0 (261204): Alpine Linux's apk data packages (`freeling-multilingual-data-es.apk`); every data package in the folder gets its stable name, since apk's release is a number rather than the tag.
- 1.0.0 (261203): first version.
