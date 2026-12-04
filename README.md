# FreeLing Multilingual

[![release](https://img.shields.io/github/v/release/Linguista/FreeLing-Multilingual?label=release)](https://github.com/Linguista/FreeLing-Multilingual/releases/latest)
[![Build FreeLing Multilingual packages](https://github.com/Linguista/FreeLing-Multilingual/actions/workflows/packages.yml/badge.svg)](https://github.com/Linguista/FreeLing-Multilingual/actions/workflows/packages.yml)
![license](https://img.shields.io/badge/license-AGPL--3.0-green)
![FreeLing](https://img.shields.io/badge/FreeLing-current%20source%20%284.3%20devel%29-blueviolet)

![packages](https://img.shields.io/badge/packages-Fedora%2043%20%7C%2044%20%7C%2045%20%7C%20RHEL%209%20%7C%2010%20%7C%20openSUSE%20%7C%20Debian%2012%20%7C%2013%20%7C%20Ubuntu%2022.04%20%7C%2024.04%20%7C%2026.04%20%7C%20Arch%20%7C%20any%20Linux-blueviolet)
![macOS](https://img.shields.io/badge/macOS-15%2C%20Apple%20silicon%20%7C%20Intel-blueviolet)
![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011%2C%20x86--64-blueviolet)

![processors](https://img.shields.io/badge/processors-x86--64%20%7C%20arm64-blue)
![data](https://img.shields.io/badge/data-UTF--8-orange)
![languages](https://img.shields.io/badge/languages-15%3A%20as%20%7C%20ca%20%7C%20cs%20%7C%20cy%20%7C%20de%20%7C%20en%20%7C%20es%20%7C%20fr%20%7C%20gl%20%7C%20hr%20%7C%20it%20%7C%20nb%20%7C%20pt%20%7C%20ru%20%7C%20sl-orange)

FreeLing Multilingual is a fork of [FreeLing](https://github.com/TALP-UPC/FreeLing), the open-source language analysis tool suite developed by the TALP Research Center of the Universitat Politècnica de Catalunya. FreeLing is the work of Lluís Padró and everyone who has contributed to it over the years; all credit for it is theirs. You'll find more information about it on the [FreeLing web page](http://nlp.cs.upc.edu/freeling).

This fork follows FreeLing's own development closely. It adds a small number of fixes and additions to the original program, and provides ready-made packages for all possible platforms. Changes are described in [CHANGES-MULTILINGUAL.md](CHANGES-MULTILINGUAL.md), and are offered with gratitude to the FreeLing maintainers, who, needless to say, are most welcome to upstream any and all of them.

A note on the name: FreeLing is and always has been multilingual. I've named this version "FreeLing Multilingual" to distinguish it from the decidedly monolingual (and monodialectal) [FreeLing es-CL 2027](https://github.com/Linguista/FreeLing-es_CL-2027), a fork I made that is highly customized for working with Chilean Spanish alone.

## What is different from FreeLing

- **It builds with current compilers** (GCC 14 and 15, recent Clang, CMake 4), and **on Windows with GCC** (MSYS2's UCRT64 toolchain).
- **Word sense annotation no longer aborts** where assertions are enabled.
- **Multiwords marked ambiguous are decided by the tagger.** The `A` flag of the multiword files is now used, and it may carry a weight (`A:0.9`).
- **Tag probabilities in the CoNLL output**: two optional columns, `LEX_PROB` (the probability of the selected reading among the readings of the word) and `TAG_PROB` (the probability the tagger gives the selected tag in its sentence).
- **A number's lemma can be the word itself.** A new option, `NumbersLemma=form` in a config file or `--numlemma form` on the command line, keeps the form of a number written in words as its lemma (`diez`, `veintitrés`) instead of its numeric value (`10`, `23`). The default, `value`, behaves exactly as FreeLing always has.
- **A known root is not taken apart.** A word the affix rules read as a dictionary root and a suffix (`acompañarlo`: `acompañar` + `lo`) is no longer also read as a prefix, another root and a suffix (`a` + `compañar` + `lo`, lemma `aacompañar`). This helps every language whose affix file has prefixes. An optional section of the affix file, `<HiatusRoots>`, makes a root written with the accent of a hiatus (`reír`, `oír`) win when the word is split; it is off unless a language's data turns it on.
- **Name classes that users can set.** Optional sections in the name recognizer's file (`np.dat`) and the name classifier's file let a user keep the class a dictionary gives a name, fix the class of particular names, choose the reading of a name at the start of a sentence, and give a name's classes their shares. Without the sections, nothing changes.
- **Analysis levels set in a config file are used.** `InputLevel` and `OutputLevel` in a config file were always overridden by the command line's defaults; now they apply unless the command line gives a level (so `analyze -f cs.cfg` works, at the morphological level Czech offers).
- **FreeLing Old parses.** The config of the Old Spanish variant (`es-old.cfg`) names the parser's files where FreeLing has them.
- **No Chilean Spanish variant (`es-cl`).** Chilean Spanish is served by a separate, much larger project, [FreeLing es-CL 2027](https://github.com/Linguista/FreeLing-es_CL-2027), which is the recommended tool for this language variety. Every other language and variant of FreeLing is here.

Nothing else has changed: FreeLing's languages, data, models, programs, options and output formats are FreeLing's own.

FreeLing Multilingual's name-class and known-roots changes were first written for [FreeLing es-CL 2027](https://github.com/Linguista/FreeLing-es_CL-2027), whose READMEs describe them at length, with measurements.

### Dates and numbers

FreeLing's date recognizer joins expressions such as `el diez de diciembre`, `el lunes pasado` or `a las ocho y media` into a single token whose lemma is a date code (`[??:10/12/??:??.??:??]`). This is very useful for information extraction, but in corpus work it hides the words themselves: `diciembre` and `lunes` no longer appear as lemmas. For corpus work we suggest:

```
analyze -f es.cfg --nodate --numlemma form
```

or, in a config file:

```
DatesDetection=no
NumbersLemma=form
```

With these, `el diez de diciembre` is `diez` (a number, tag `Z`, lemma `diez`; without `NumbersLemma=form` its lemma would be `10`), `de` (a preposition, lemma `de`) and `diciembre` (a noun, lemma `diciembre`).

## Installing

*Two* downloads are needed: **the program**, for your specific system and processor (the tables can be found below, one per system), and **the data for each language** you want (the last table). The program is attached to each [release](https://github.com/Linguista/FreeLing-Multilingual/releases); the language data, which changes far less often, has a [release of its own](https://github.com/Linguista/FreeLing-Multilingual/releases/tag/language-data). Every link below always gives the newest.

### Fedora

| Release | Download |
|---|---|
| 45 for x86-64 | [freeling-multilingual.fc45.x86_64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.fc45.x86_64.rpm) |
| 45 for 64-bit ARM | [freeling-multilingual.fc45.aarch64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.fc45.aarch64.rpm) |
| 44 for x86-64 | [freeling-multilingual.fc44.x86_64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.fc44.x86_64.rpm) |
| 44 for 64-bit ARM | [freeling-multilingual.fc44.aarch64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.fc44.aarch64.rpm) |
| 43 for x86-64 | [freeling-multilingual.fc43.x86_64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.fc43.x86_64.rpm) |
| 43 for 64-bit ARM | [freeling-multilingual.fc43.aarch64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.fc43.aarch64.rpm) |

### Red Hat Enterprise Linux, AlmaLinux, Rocky Linux, Oracle Linux

| Release | Download |
|---|---|
| 10 for x86-64 | [freeling-multilingual.el10.x86_64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.el10.x86_64.rpm) |
| 10 for 64-bit ARM | [freeling-multilingual.el10.aarch64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.el10.aarch64.rpm) |
| 9 for x86-64 | [freeling-multilingual.el9.x86_64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.el9.x86_64.rpm) |
| 9 for 64-bit ARM | [freeling-multilingual.el9.aarch64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.el9.aarch64.rpm) |

### openSUSE

| Release | Download |
|---|---|
| Tumbleweed for x86-64 | [freeling-multilingual.opensuse-tumbleweed.x86_64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.opensuse-tumbleweed.x86_64.rpm) |
| Tumbleweed for 64-bit ARM | [freeling-multilingual.opensuse-tumbleweed.aarch64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.opensuse-tumbleweed.aarch64.rpm) |
| Leap 16 for x86-64 | [freeling-multilingual.opensuse-leap16.x86_64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.opensuse-leap16.x86_64.rpm) |
| Leap 16 for 64-bit ARM | [freeling-multilingual.opensuse-leap16.aarch64.rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual.opensuse-leap16.aarch64.rpm) |

### Debian

| Release | Download |
|---|---|
| 13 for x86-64 | [freeling-multilingual_debian13_amd64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_debian13_amd64.deb) |
| 13 for 64-bit ARM | [freeling-multilingual_debian13_arm64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_debian13_arm64.deb) |
| 12 for x86-64 | [freeling-multilingual_debian12_amd64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_debian12_amd64.deb) |
| 12 for 64-bit ARM | [freeling-multilingual_debian12_arm64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_debian12_arm64.deb) |

### Ubuntu

Also for the systems built on Ubuntu (Linux Mint, Pop!_OS and others): take the Ubuntu release yours is built on.

| Release | Download |
|---|---|
| 26.04 for x86-64 | [freeling-multilingual_ubuntu26.04_amd64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_ubuntu26.04_amd64.deb) |
| 26.04 for 64-bit ARM | [freeling-multilingual_ubuntu26.04_arm64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_ubuntu26.04_arm64.deb) |
| 24.04 for x86-64 | [freeling-multilingual_ubuntu24.04_amd64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_ubuntu24.04_amd64.deb) |
| 24.04 for 64-bit ARM | [freeling-multilingual_ubuntu24.04_arm64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_ubuntu24.04_arm64.deb) |
| 22.04 for x86-64 | [freeling-multilingual_ubuntu22.04_amd64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_ubuntu22.04_amd64.deb) |
| 22.04 for 64-bit ARM | [freeling-multilingual_ubuntu22.04_arm64.deb](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual_ubuntu22.04_arm64.deb) |

### Arch Linux

| Release | Download |
|---|---|
| Rolling release for x86-64 | [freeling-multilingual-x86_64.pkg.tar.zst](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual-x86_64.pkg.tar.zst) |

### Alpine Linux

| Release | Download |
|---|---|
| 3.22 and later for x86-64 | [freeling-multilingual-alpine-x86_64.apk](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual-alpine-x86_64.apk) |
| 3.22 and later for 64-bit ARM | [freeling-multilingual-alpine-aarch64.apk](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual-alpine-aarch64.apk) |

### Any other Linux

Needs the GNU C library 2.34 or later.

| Release | Download |
|---|---|
| Any release for x86-64 | [freeling-multilingual-linux-x86_64.tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual-linux-x86_64.tar.gz) |
| Any release for 64-bit ARM | [freeling-multilingual-linux-aarch64.tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual-linux-aarch64.tar.gz) |

### macOS

| Release | Download |
|---|---|
| 15 or later for Apple silicon | [freeling-multilingual-macos-arm64.tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual-macos-arm64.tar.gz) |
| 15 or later for Intel | [freeling-multilingual-macos-x86_64.tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual-macos-x86_64.tar.gz) |

### Windows

| Release | Download |
|---|---|
| 10 and 11 for x86-64 | [freeling-multilingual-windows-x86_64.zip](https://github.com/Linguista/FreeLing-Multilingual/releases/latest/download/freeling-multilingual-windows-x86_64.zip) |
### Language data

One package per language, the same for every system and architecture, in the language data's own [release](https://github.com/Linguista/FreeLing-Multilingual/releases/tag/language-data). Take the format that goes with your program package: RPM for Fedora, Red Hat and its clones, and openSUSE; DEB for Debian and Ubuntu; Arch for Arch Linux; APK for Alpine Linux; tar.gz for macOS and any other Linux; zip for Windows.

| Family | Language | RPM | DEB | Arch | APK | tar.gz | zip |
|---|---|---|---|---|---|---|---|
| Romance | Asturian (`as`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-as.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-as_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-as-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-as.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-as.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-as.zip) |
|  | Catalan (with Balearic and Valencian) (`ca`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ca.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ca_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ca-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ca.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ca.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ca.zip) |
|  | Spanish (with Old Spanish and Argentine Spanish) (`es`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-es.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-es_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-es-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-es.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-es.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-es.zip) |
|  | French (`fr`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-fr.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-fr_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-fr-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-fr.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-fr.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-fr.zip) |
|  | Galician (`gl`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-gl.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-gl_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-gl-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-gl.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-gl.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-gl.zip) |
|  | Italian (`it`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-it.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-it_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-it-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-it.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-it.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-it.zip) |
|  | Portuguese (`pt`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-pt.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-pt_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-pt-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-pt.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-pt.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-pt.zip) |
| Germanic | German (`de`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-de.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-de_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-de-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-de.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-de.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-de.zip) |
|  | English (`en`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-en.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-en_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-en-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-en.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-en.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-en.zip) |
|  | Norwegian Bokmål (`nb`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-nb.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-nb_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-nb-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-nb.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-nb.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-nb.zip) |
| Slavic | Czech (`cs`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cs.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cs_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cs-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cs.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cs.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cs.zip) |
|  | Croatian (`hr`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-hr.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-hr_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-hr-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-hr.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-hr.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-hr.zip) |
|  | Russian (`ru`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ru.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ru_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ru-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ru.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ru.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-ru.zip) |
|  | Slovene (`sl`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-sl.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-sl_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-sl-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-sl.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-sl.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-sl.zip) |
| Celtic | Welsh (`cy`) | [rpm](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cy.noarch.rpm) | [deb](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cy_all.deb) | [arch](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cy-any.pkg.tar.zst) | [apk](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cy.apk) | [tar.gz](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cy.tar.gz) | [zip](https://github.com/Linguista/FreeLing-Multilingual/releases/download/language-data/freeling-multilingual-data-cy.zip) |

Czech has only FreeLing's tokenizer, sentence splitter, phonetic rules and a small dictionary, as FreeLing itself has.

Install the program package and the data packages together, for instance on Fedora, for Spanish and English:

```
sudo dnf install ./freeling-multilingual.fc44.x86_64.rpm ./freeling-multilingual-data-es.noarch.rpm ./freeling-multilingual-data-en.noarch.rpm
```

and on Debian or Ubuntu:

```
sudo apt install ./freeling-multilingual_debian13_amd64.deb ./freeling-multilingual-data-es_all.deb ./freeling-multilingual-data-en_all.deb
```

The tarballs and zips all unpack into a folder named `freeling-multilingual`; unpack the data ones into the same place as the program one. On macOS and any other Linux:

```
sudo tar -xzf freeling-multilingual-macos-arm64.tar.gz -C /opt
sudo tar -xzf freeling-multilingual-data-es.tar.gz -C /opt
```

On Windows, unzip the program zip and each data zip into the same folder.

The generic Linux tarball needs the GNU C library 2.34 or later. Alpine Linux, built on the musl C library, has packages of its own. They are signed with the project's key, `linguista-freeling-multilingual.rsa.pub` (from the release after 261203 on; it is in `packaging/` and attached to each release; the SHA-256 of its DER form is `7987a785cad187e4bdf114eb27e87dbe124843c483fff80a538615f3d16fe686`). Put it in `/etc/apk/keys/` once, and it serves every later release:

```
sudo wget -P /etc/apk/keys https://raw.githubusercontent.com/Linguista/FreeLing-Multilingual/master/packaging/linguista-freeling-multilingual.rsa.pub
```

Then install, for instance for Spanish and English (packages of 261203 and earlier were signed with a key made for each build: install those with `--allow-untrusted`):

```
sudo apk add ./freeling-multilingual-alpine-x86_64.apk ./freeling-multilingual-data-es.apk ./freeling-multilingual-data-en.apk
```

Everything is installed into `/opt/freeling-multilingual` (on Windows, the folder you unpack), with its own copies of the ICU and Boost libraries it was built against, so that a system upgrade cannot break it and it can live beside any other FreeLing on the same machine. The programs are in `/opt/freeling-multilingual/bin`:

```
echo "Los gatos duermen." | /opt/freeling-multilingual/bin/analyze -f es.cfg
```

On Windows, use `bin\analyze.bat` in the unpacked folder.

## Building from source

The source builds as FreeLing does (see `INSTALL`). The packaging scripts in `packaging/` and the workflow in `.github/workflows/packages.yml` show the exact steps and options used for each platform.

## License

FreeLing is distributed under the GNU Affero General Public License, version 3 or later (see `COPYING`), and so is this fork.
