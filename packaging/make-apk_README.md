# make-apk.sh

## Purpose

Makes the Alpine Linux packages of FreeLing Multilingual with Alpine's own packager, abuild, from what `build-freeling.sh` left in the repository (`pkgroot/`, `pkgdata/`, `pkgdeps.txt`): the program package, and with `LANGUAGES=yes` one package per language's data. It runs as root in an Alpine container (the job `alpine` of `.github/workflows/packages.yml`); abuild itself runs as an ordinary user, `builder`, made by the script.

## Usage

```bash
make-apk.sh RELEASE ARCH OUTDIR
```

```bash
APK_WORK=/mnt LANGUAGES=yes make-apk.sh RELEASE ARCH OUTDIR
```

- `RELEASE`: apk's package release, a number (the workflow makes it from the release tag: 261203 is 2612030, 261203b 2612032).
- `ARCH`: `x86_64` or `aarch64`.
- `OUTDIR`: where the packages and the public key are left.
- `APK_WORK`: where abuild works (it holds a copy of everything packaged); `/tmp` by default.
- `LANGUAGES=yes`: also the data packages, one per language of `pkgdata/languages.txt`.
- `APK_PRIVATE_KEY`: the permanent signing key (below). `APK_KEY_NAME`: its name, `linguista-freeling-multilingual.rsa` by default.

The program package is named `freeling-multilingual-alpine-VERSION-rRELEASE-ARCH.apk`, since Alpine's own names carry no architecture and both are attached to the same release; the data packages keep abuild's names (`freeling-multilingual-data-es-VERSION-rRELEASE.apk`).

## The signing key

apk installs only packages signed by a key in `/etc/apk/keys/`, and finds the key by the name the signature gives.

- **With `APK_PRIVATE_KEY`** (the private key in PEM form; the workflow passes the repository secret of that name), the packages are signed with that permanent key under the name `linguista-freeling-multilingual.rsa`, and its public half, `linguista-freeling-multilingual.rsa.pub`, is left beside them and attached to the release. A user puts it in `/etc/apk/keys/` once, and it serves every later release. When `packaging/linguista-freeling-multilingual.rsa.pub` is in the repository, the script checks that the secret is its private half, and makes nothing if it is not.
- **Without it** (a fork, a local build), a key is made for this build alone (`builder-XXXXXXXX.rsa`), its public half left beside the packages, and the script says so.

Either way the public half is also put in the container's `/etc/apk/keys/`.

Making the permanent key, once, on any Linux machine with OpenSSL:

```bash
openssl genrsa -out linguista-freeling-multilingual.rsa 4096
```

```bash
openssl rsa -in linguista-freeling-multilingual.rsa -pubout -out linguista-freeling-multilingual.rsa.pub
```

The whole of `linguista-freeling-multilingual.rsa` (from `-----BEGIN PRIVATE KEY-----` to `-----END PRIVATE KEY-----`) goes into the repository secret `APK_PRIVATE_KEY` (Settings, Secrets and variables, Actions, New repository secret); the private key is kept nowhere else that others can read. The public half is in `packaging/` of the repository (`linguista-freeling-multilingual.rsa.pub`, put there 261204; SHA-256 of its DER form `7987a785cad187e4bdf114eb27e87dbe124843c483fff80a538615f3d16fe686`), so every build checks the secret against it.

## Requirements

Alpine Linux (3.22 is the one the workflow uses), run as root, with bash; the script installs abuild and openssl with apk.

## Change log

- 1.1.1 (261204): a secret that holds the public key, or lacks the BEGIN line, is named as such; carriage returns are dropped (a key pasted from Windows); the key is read with `openssl pkey`, which takes both forms of PEM private key.
- 1.1.0 (261204): the permanent signing key from `APK_PRIVATE_KEY`, checked against the public key in `packaging/` when it is there; a key made for the build only without it.
- 1.0.0 (261203): first version.
