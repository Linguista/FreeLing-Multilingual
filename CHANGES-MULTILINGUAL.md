# Changes in FreeLing Multilingual

FreeLing Multilingual is FreeLing's current source (the `master` branch of https://github.com/TALP-UPC/FreeLing) with the changes below. Each is described as a report to the FreeLing maintainers would describe it: what happens, why, and what was changed. They are offered with thanks for FreeLing, and the maintainers are warmly invited to take any of them upstream, in whole or in part.

## 1. Building with current compilers

- **Templates that are never instantiated.** GCC 14 reports two errors, and GCC 15 two warnings, in template code no program uses: treeler's `ConstantScores` assigns to a `const` member (`src/libtreeler/treeler/base/scores.h`), and the bundled Eigen calls `derived()` on a `Transpose` in `Transpositions.h`. The member is no longer `const`, and the Eigen line is the one Eigen 3.4.1 itself uses.
- **`<cmath>`.** `src/libfreeling/coref/relaxcor/relaxcor_fex_dep.cc` now includes `<cmath>`, as the other files that use math functions already do.
- **64-bit ARM.** The bundled dynet allocates aligned memory with `_mm_malloc` from `mm_malloc.h`, a header that exists only on x86, so the build stopped on ARM (`fatal error: mm_malloc.h: No such file or directory`). On other architectures it now uses `posix_memalign` and `free`; x86 is unchanged. (File: `src/libdynet/dynet/mem.cc`.)
- **Builds that run on other machines.** dynet's release flags include `-march=native`, which tunes the code for the processor that builds it; a package built that way may stop with an illegal instruction on an older processor. A new CMake option, `PORTABLE` (off by default, so a local build is unchanged), leaves the flag out; the packages are built with `-DPORTABLE=ON`. (Files: `CMakeLists.txt`, `src/libdynet/CMakeLists.txt`.)
- **ICU's headers.** The build never added the include directory `find_package(ICU)` reports, which works only where ICU's headers are in the compiler's default path; with Homebrew's icu4c on macOS the build stopped (`'unicode/coll.h' file not found`). The top `CMakeLists.txt` now adds it.
- **`wchar_t` on 64-bit ARM.** `analyzer::safe_getline` kept each character in a `wchar_t` and compared it with `EOF`; `wchar_t` is unsigned on 64-bit ARM, and GCC rejects the comparison there (`narrowing conversion of '-1'`). The character is now kept in the stream buffer's `int_type`, which tells end of file from a character on every platform. (File: `src/libfreeling/analyzer.cc`.)
- **CMake 4.** CMake 4 refuses the bundled dynet's `cmake_minimum_required(VERSION 2.8)`, so a plain `cmake` stopped at once (FreeLing's own CI workflow fails this way). dynet now asks for 3.5, the oldest version CMake 4 accepts; FreeLing itself already requires 3.12. (File: `src/libdynet/CMakeLists.txt`.)
- **foma and C23.** libfoma is written in K&R C, which C23, GCC 15's default, rejects ("too many arguments to function 'fsm_state_close'"), so a plain `cmake` build stopped there. foma is now compiled as GNU C17 by its own `CMakeLists.txt`. (File: `src/libfoma/CMakeLists.txt`.)
- One more fix is a build option rather than a change to the source, and the packaging scripts pass it: `-Wno-template-body`, which silences GCC 15's warnings about template code no program uses.

## 2. Word sense annotation

`src/libfreeling/csr_kb.cc` reserves room in four vectors (`edges`, `first_edge`, `num_edges`, `out_coef`) and then indexes them; `reserve()` leaves their size at zero, so wherever assertions are enabled the UKB annotation stops at once. The vectors are now resized instead.

## 3. Windows with GCC (MSYS2's UCRT64 toolchain)

Each of these takes effect only on Windows with GCC (under `__MINGW32__`, or in a Windows-only part of a `CMakeLists.txt`), so other platforms build exactly as before.

| | Where | The change |
|---|---|---|
| a | `src/crfsuite/CMakeLists.txt` | crfsuite no longer defines `_MSC_VER`: with it, MinGW's headers give their inline functions ordinary definitions, and the library does not link (multiple definitions of `llabs`, `fabs` and others) |
| b | crfsuite's `vecmath.h`, `arithmetic_sse_double.h`, `arithmetic_sse_float.h` | aligned memory through MinGW's `_aligned_malloc` and `_aligned_free`, since MinGW has no `posix_memalign` |
| c | `src/libfreeling/CMakeLists.txt` | libfreeling also links ICU's i18n and data libraries under their Windows names (`ICU_IN_LIBRARY`, `ICU_DT_LIBRARY`), without which ICU's collator is not found |
| d | `src/libfreeling/util.cc` | the locale: libstdc++ on MinGW knows only "C", so the C runtime is given the UTF-8 locale and the C++ locale stays "C" |
| e | `src/libfreeling/util.cc` | the standard streams convert UTF-8 themselves, as on macOS, instead of the C runtime's wide mode (`_O_U8TEXT`), through which only Microsoft's streams write |
| f | `src/libfreeling/util.cc`, `src/libfreeling/dictionary.cc` | upper and lower case through ICU (`u_tolower`, `u_toupper`): MinGW's C runtime changes the case of A to Z only, so a capitalized `Él` or `Ñuñoa` kept its capital when lowercased, and was not found in the dictionary |

Two more are build options, used by the Windows job of the workflow: Boost linked dynamically (`-DBoost_USE_STATIC_LIBS=OFF`), and every symbol of each DLL exported (`-Wl,--export-all-symbols`).

## 4. Multiwords marked ambiguous

The multiword files can mark an entry as ambiguous (`A`, as opposed to `I`, invariable), meaning that the words may or may not form the multiword in a given sentence. The flag is read when the file is loaded, but it is not used afterwards, so every multiword is always joined: in Spanish, `a ver` would be one token both in "a ver, dime qué pasó" and in "voy a ver la película".

Now the HMM tagger decides: for each multiword marked `A`, it compares the sentence with the multiword joined and with it taken apart, and keeps the one it finds more probable. The flag may carry a weight, the prior probability of the joined reading (`A:0.9`); a plain `A` is 0.5. Entries marked `I` are joined as before. (Files: `hmm_tagger.cc`, `hmm_tagger.h`, `language.cc`, `language.h`, `locutions.cc`, `locutions.h`, `probabilities.cc`.)

## 5. Tag probabilities in the CoNLL output

Two new CoNLL columns, which appear only when a column list asks for them (`--oconll FILE`, or the config's column list):

- `LEX_PROB`: the probability of the selected reading among the readings of the word, out of context (what the probabilities module assigned);
- `TAG_PROB`: the probability the tagger gives the selected tag in its sentence: the posterior of the HMM, computed with the forward-backward algorithm over the same states and probabilities the Viterbi search uses. `-` when no tagger computed it (the relax tagger, for instance).

Both are read back by the CoNLL input. (Files: `hmm_tagger.cc`, `hmm_tagger.h`, `language.cc`, `language.h`, `conll_handler.cc`, `conll_handler.h`, `input_conll.cc`, `output_conll.cc`, `tagger.cc`.)

## 6. The lemma of a number: `NumbersLemma`

The numbers module gives a number written in words its numeric value as lemma (`diez` is `10`, `veintitrés` is `23`). That is right for information extraction, but in corpus work it is often the word that is wanted: a search for the lemma `diez` should find it.

A new option chooses the lemma: `NumbersLemma=value` (the default, FreeLing's behavior) or `NumbersLemma=form` (the word itself, lowercased: `diez`, `veintitrés`, `veinte_y_tres`). On the command line: `--numlemma value|form`. Any other value stops the analyzer with a message. The numeric value is still what the dates and quantities modules read, so they work as before; the lemma is replaced only after they have run, and only for the words the numbers module read that no later module made part of something else. The tag is unchanged. (Files: `analyzer_config.cc`, `analyzer_config.h`, `maco.cc`.)

Together with `--nodate` (`DatesDetection=no`), which FreeLing has always had, this keeps every word of a date as a word of its own: `el diez de diciembre` is `diez` (lemma `diez`), `de` and `diciembre` (lemma `diciembre`).

## 7. FreeLing Old's parser

`data/config/es-old.cfg` names its parser's files at `es/grammar-dep.dat` and `es/dep/dependences.dat`, where FreeLing has none, so asking FreeLing Old to parse (`--outlv dep`) stops with "Error opening file". The two lines now name the files `es.cfg` uses: `es/chunker/grammar-chunk.dat` and `es/dep_txala/dependences.dat`. Nothing else in FreeLing Old changes.

## 8. No `es-cl` variant

The Chilean Spanish variant (`data/es/es-cl`, `data/config/es-cl.cfg`) is not included. It was contributed to FreeLing in 2018 by the maintainer of this fork, and it has since grown into a separate project, [FreeLing for Chilean Spanish](https://github.com/Linguista/FreeLing-es_CL-2027), with a far larger dictionary, the full Chilean voseo paradigm, 19th-century and informal dictionaries, and tools for spoken corpora. For Chilean Spanish, that project is the one to use. The default list of variants no longer names `es/es-cl`.

## 9. A known root is not taken apart

FreeLing's affix analysis (`suffixes.cc`, configured by each language's `afixos.dat`) reads a word in three ways: a dictionary root and a suffix, a prefix and a dictionary root, and a prefix, a dictionary root and a suffix. It keeps every reading the three give. So a word that the first way reads correctly was also taken apart the third way, into a prefix and another dictionary word, with a lemma that is not a word: `acompañarlo` was also `a` + `compañar` + `lo`, lemma `aacompañar`; `reírme` was `re` + `ír` + `me`, lemma `reir`. The two readings mostly share a tag, FreeLing then orders them alphabetically, and the wrong lemma came first whenever it sorted first; the tagger, which splits a clitic form only when a single reading is left, then kept the token whole with a joined tag (`acompañarlo aacompañar+lo VMN0000+PP3MSA0`).

Now, when a word is read as a dictionary root and a suffix, no prefix + root + suffix reading is tried. FreeLing already never takes a known word apart into a prefix and another word; this extends that to a word whose root is known. A word with no dictionary root is read as before (`reagendarlo`: `re` + `agendar` + `lo`), and the other two ways are unchanged. No affix rule is added, removed or changed.

A second, optional part concerns roots written with the accent of a hiatus (an accented i or u next to a, e or o: `reír`, `oír`, `actúa`). When the dictionary also has the same root without the accent, the root found first, in alphabetical order, gave the split its form (`reir` + `me`). With the new optional section

```
<HiatusRoots>
yes
</HiatusRoots>
```

in the affix file, such a root is searched first and the split keeps its accent (`reír` + `me`, `oír` + `lo`). The default is `no`, and FreeLing's own data do not turn it on: it matters only for a dictionary that holds both spellings. Any other value stops the analyzer with a message. (Files: `suffixes.cc`, `suffixes.h`.)

## 10. Name classes that users can set

FreeLing's basic name recognizer (`np`, configured by `np.dat`) turns a capitalized word inside a sentence into an unclassified name, dropping the readings the dictionary gave it, and the classifier (`nec`) then gives it a class. Users had no way to tell either module what they already know about particular names. Four optional sections in `np.dat` and one in the classifier's file now let them:

| Section | File | Effect |
|---|---|---|
| `<DictionaryClasses>` | `np.dat` | proper-noun tags, in order of preference: a one-word name whose dictionary entry has one of them keeps that class and the dictionary's lemma |
| `<FixedClasses>` | `np.dat` | `form tag` per line: the name always takes this tag |
| `<ClassesAtSentenceStart>` | `np.dat` | `yes` or `no` (the default): whether the two rules above also apply at the start of a sentence (useful for transcribed speech) |
| `<SentenceStartClasses>` | `np.dat` | `form tag [keep or keep:prefixes]` per line: the reading of a one-word name at the start of a sentence, with or without its dictionary readings beside it |
| `<ClassShares>` | classifier's file (`nec-ab-poor1.dat`) | `form tag share [tag share ...]` per line: the classifier chooses among the classes listed, weighing each by its share |

Without these sections, both modules behave exactly as before. Nothing in the change is specific to one language. The forms are written in lowercase, the words of a multiword name joined by `_`. Note that `es.cfg` uses the CRF recognizer (`nerc/nerc/nerc.dat`) by default; the sections apply wherever `np.dat` is used, as with `--fnp` or `NPDataFile`. (Files: `np.cc`, `np.h`, `nec.cc`.)

## 11. Analysis levels set in a config file

The config keys `InputLevel` and `OutputLevel` share their variables with the command-line options `--inplv` and `--outlv`, and both pairs gave a default value (`text`, `tagged`). The command-line default was applied after the config file's value, so a level set in a config file was never used: `cs.cfg` sets `OutputLevel=morfo`, because FreeLing has no Czech tagger, yet `analyze -f cs.cfg` asked for the tagger and stopped ("Error opening file .../cs/tagger.dat"). The two command-line options no longer carry a default of their own: a level given on the command line still wins, a level in the config file is used when none is given there, and the defaults stay `text` and `tagged`. (File: `analyzer_config.cc`.)

## 12. Packages

`packaging/` and `.github/workflows/packages.yml` build, install and check packages for Fedora, Red Hat Enterprise Linux and its rebuilds (9 and 10), openSUSE (Tumbleweed and Leap 16), Debian (12 and 13), Ubuntu (22.04, 24.04 and 26.04), Arch Linux, Alpine Linux and a generic Linux tarball, each for x86-64 and 64-bit ARM (Arch Linux for x86-64 only), and for macOS (Apple silicon and Intel) and Windows (x86-64). Everything goes into `/opt/freeling-multilingual`, with FreeLing's own copies of the ICU and Boost libraries it was built against. The data of each language is a package of its own (`freeling-multilingual-data-LANG`), the same for every system and architecture: all of FreeLing's data together exceeds the 2 GiB that a file attached to a GitHub release may hold.

Every program package is attached twice to its release, under its own name, which carries the release, and under a stable name without it, the one the README links to, which stays the same from release to release. The language data has a release of its own, `language-data`, so that the program releases stay short and the 11 GB of data are uploaded only when the data changes: the publish job compares a fingerprint of the source's `data/` folder with the one in that release's notes, and attaches the data packages (`packaging/attach-data-packages.sh`, one file at a time, skipping those already there) only when they differ, then takes away the data packages of earlier releases from it. The workflow `.github/workflows/release-data.yml`, started by hand with the number of the run that built the packages and the release they were built for, attaches what is missing without a new release, and can take the data packages away from a program release once every one of them is on the data release. Nothing is attached by a build: a build started with the input `tag` keeps its checked packages as artifacts named `checked-...`, and a run started by hand with `only` set to `publish` creates the release from `release-notes/<tag>.md`, attaches them and the language data, and publishes the release, every write with the repository secret `RELEASE_TOKEN`, so that releases and their files are published under the owner's name. The README gives the downloads in one table per system, and the language data in one table, by language family.

## 13. Alpine Linux and the musl C library

FreeLing did not build or run on systems built on the musl C library, such as Alpine Linux. Four changes make it do so; none of them changes anything on the GNU C library, macOS or Windows.

- **The locale** (`src/libfreeling/util.cc`). FreeLing asks the C++ library for a named locale (`en_US.UTF-8`); on musl the C++ library knows no named locales, and its classic locale reads bytes, not UTF-8: each byte above 127 became a code point that cannot be written back, and German, whose compound-word checker writes its dictionary out again, aborted while loading (`utf8::invalid_code_point`). On musl, FreeLing now uses the classic locale with a UTF-8 converter (`std::codecvt_utf8<wchar_t>`), and sets the C library to `C.UTF-8` for its own wide-character functions.
- **strerror_r** (`src/zstr/strict_fstream.hpp`). The bundled zstr library chose between the two kinds of `strerror_r` by `_GNU_SOURCE`, which g++ always defines, and so took the GNU kind on musl, whose `strerror_r` is the POSIX kind: the build failed. It now chooses by the C library (`__GLIBC__`). In the same function, the message the GNU kind returns holds no terminating zero, so looking for one and cutting the string there threw `std::length_error` whenever a file could not be opened; it is now cut only where a zero is found.
- **Finding libraries** (`packaging/build-freeling.sh`, `packaging/bundle-libraries.sh`). Both found the system's libraries with `ldconfig -p`, which musl does not have; they now look in `/lib`, `/usr/lib` and the others where there is no cache, and find the package that holds a file with `apk info -W` on Alpine.
- **The packages** (`packaging/make-apk.sh`, the job `alpine` of `.github/workflows/packages.yml`). Packages made by nfpm are refused by Alpine's apk ("package file format error"), so the Alpine packages are made by Alpine's own packager, abuild: the program package and one package per language's data, signed with the project's permanent key, `linguista-freeling-multilingual.rsa`, whose private half is the repository secret `APK_PRIVATE_KEY` and whose public half is attached to every release (so that a user puts it in `/etc/apk/keys/` once); when `packaging/linguista-freeling-multilingual.rsa.pub` is in the repository, a secret that is not its private half stops the build. A build without the secret (a fork) signs with a key made for that build, and says so. The job builds in an Alpine 3.22 container for x86-64 and for 64-bit ARM, and checks the packages in a fresh container with nothing but them installed and no system ICU or Boost. GitHub's JavaScript actions cannot run inside an Alpine container on ARM, so both containers are started from the runner. apk's package release is a number, so the release tag becomes one (261203 is 2612030, 261203b 2612032).

