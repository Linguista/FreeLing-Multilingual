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

FreeLing Multilingual is a fork of [FreeLing](https://github.com/TALP-UPC/FreeLing), the open-source language analysis tool suite developed by the TALP Research Center of the Universitat Politècnica de Catalunya. FreeLing is the work of Lluís Padró and of everyone who has contributed to it over the years; all credit for it is theirs, and you will find much more about it on the [FreeLing web page](http://nlp.cs.upc.edu/freeling).

This fork follows FreeLing's own development closely. It adds only a small number of fixes and additions that its maintainer needed in corpus work, and it provides ready-made packages for many platforms. Every change is described in [CHANGES-MULTILINGUAL.md](CHANGES-MULTILINGUAL.md), and each is offered with gratitude to the FreeLing maintainers, who are most welcome to take any of it upstream.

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
- **No Chilean Spanish variant (`es-cl`).** Chilean Spanish is served by a separate, much larger project, [FreeLing for Chilean Spanish](https://github.com/Linguista/FreeLing-es_CL-2027), which is the recommended tool for it. Every other language and variant of FreeLing is here.

Nothing else changes: FreeLing's languages, data, models, programs, options and output formats are FreeLing's own.

FreeLing Multilingual's name-class and known-roots changes were first written for [FreeLing for Chilean Spanish](https://github.com/Linguista/FreeLing-es_CL-2027), whose READMEs describe them at length, with measurements.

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

With these, `el diez de diciembre` is `diez` (tagged as a number, lemma `diez`), `de` and `diciembre` (a noun, lemma `diciembre`).

## Installing

Packages are attached to each [release](https://github.com/Linguista/FreeLing-Multilingual/releases). FreeLing's data for all its languages together is too large for one release file, so it comes in two parts:

1. **The program package**, for your system: the programs, the libraries, the configs and the data every language shares.
2. **One data package per language** you want: `freeling-multilingual-data-LANG`, where LANG is `as`, `ca`, `cs`, `cy`, `de`, `en`, `es`, `fr`, `gl`, `hr`, `it`, `nb`, `pt`, `ru` or `sl` (`es` includes Old Spanish and Argentine Spanish, `ca` Balearic and Valencian). The data packages are the same for every system and architecture.

Every Linux program package is built for both x86-64 and 64-bit ARM (aarch64); in the names below, ARCH is `x86_64` or `aarch64` for the RPM packages and tarballs, and `amd64` or `arm64` for the Debian and Ubuntu packages.

| System | Program package | Data package for each language |
|---|---|---|
| Fedora 43, 44, 45 | `freeling-multilingual.fcNN.ARCH.rpm` | `freeling-multilingual-data-LANG.noarch.rpm` |
| Red Hat Enterprise Linux 9 and 10, and AlmaLinux, Rocky Linux and Oracle Linux 9 and 10 | `freeling-multilingual.el9.ARCH.rpm`, `freeling-multilingual.el10.ARCH.rpm` | `freeling-multilingual-data-LANG.noarch.rpm` |
| openSUSE Tumbleweed | `freeling-multilingual.opensuse-tumbleweed.ARCH.rpm` | `freeling-multilingual-data-LANG.noarch.rpm` |
| openSUSE Leap 16 | `freeling-multilingual.opensuse-leap16.ARCH.rpm` | `freeling-multilingual-data-LANG.noarch.rpm` |
| Debian 12, 13 | `freeling-multilingual_debianNN_ARCH.deb` | `freeling-multilingual-data-LANG_all.deb` |
| Ubuntu 22.04, 24.04, 26.04, and the systems built on them (Linux Mint, Pop!_OS and others) | `freeling-multilingual_ubuntuNN.04_ARCH.deb` | `freeling-multilingual-data-LANG_all.deb` |
| Arch Linux (x86-64) | `freeling-multilingual-x86_64.pkg.tar.zst` | `freeling-multilingual-data-LANG-any.pkg.tar.zst` |
| Any other Linux | `freeling-multilingual-linux-ARCH.tar.gz` | `freeling-multilingual-data-LANG.tar.gz` |
| macOS, Apple silicon | `freeling-multilingual-macos-arm64.tar.gz` | `freeling-multilingual-data-LANG.tar.gz` |
| macOS, Intel | `freeling-multilingual-macos-x86_64.tar.gz` | `freeling-multilingual-data-LANG.tar.gz` |
| Windows, x86-64 | `freeling-multilingual-windows-x86_64.zip` | `freeling-multilingual-data-LANG.zip` |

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

The generic Linux tarball needs the GNU C library 2.34 or later. Systems built on the musl C library (Alpine Linux) are not covered: FreeLing works in named UTF-8 locales, and the C++ library on musl supports only the C locale.

Everything is installed into `/opt/freeling-multilingual` (on Windows, the folder you unpack), with its own copies of the ICU and Boost libraries it was built against, so that a system upgrade cannot break it and it can live beside any other FreeLing on the same machine. The programs are in `/opt/freeling-multilingual/bin`:

```
echo "Los gatos duermen." | /opt/freeling-multilingual/bin/analyze -f es.cfg
```

On Windows, use `bin\analyze.bat` in the unpacked folder.

## Building from source

The source builds as FreeLing does (see `INSTALL`). The packaging scripts in `packaging/` and the workflow in `.github/workflows/packages.yml` show the exact steps and options used for each platform.

## License

FreeLing is distributed under the GNU Affero General Public License, version 3 or later (see `COPYING`), and so is this fork.
