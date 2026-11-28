# aino-libraries

Source code, pinned versions and build scripts for the open source libraries that ship in Aino.
Provided to meet LGPL source obligations.

Aino itself is closed source. It ships these libraries as three dynamic frameworks, which the app
links dynamically (never statically), so you can rebuild a framework from the sources here and
replace it.

| Framework | Contents | License |
|---|---|---|
| `Libmpv.xcframework` | mpv, FFmpeg, libplacebo, FriBidi (LGPL-2.1-or-later); libass (ISC), HarfBuzz (MIT), FreeType (FTL) | LGPL-2.1-or-later as a whole |
| `Libsmb2.xcframework` | libsmb2 | LGPL-2.1-or-later |
| `Libnfs.xcframework` | libnfs (the library only; its utilities and examples are GPL and are not built). Its protocol files are BSD. | LGPL-2.1-or-later |

Exact versions, upstream repositories, commits and checksums are in [`SOURCES.md`](SOURCES.md).
License texts are in [`licenses/`](licenses/). The source of each shipped version is attached to this
repository's [Releases](../../releases) as a tarball (a full checkout at the pinned tag, with
submodules).

## Platforms built

- `iphoneos` and `iphonesimulator` (arm64, minimum iOS 17.0)
- `appletvos` and `appletvsimulator` (arm64, minimum tvOS 17.0)

See `PLATFORMS`, `MIN_IOS` and `MIN_TVOS` in `scripts/env.sh`.

## Build options that matter for the license

- mpv is built with `-Dgpl=false`.
- FFmpeg is built without `--enable-gpl` and without `--enable-nonfree`.
- No library is modified: there are no patches. Each one is built from its unmodified upstream tag.

## Rebuilding

Requires macOS with Xcode. Nothing is installed system-wide; everything goes under `.build/`.

```sh
zsh scripts/bootstrap-tools.sh    # meson, ninja, pkgconf, cmake in a local virtualenv
zsh scripts/fetch-sources.sh      # shallow-clones each pinned tag into .build/src
zsh scripts/build-libmpv.sh       # -> Frameworks/Libmpv.xcframework
zsh scripts/build-libsmb2.sh      # -> Frameworks/Libsmb2.xcframework
zsh scripts/build-libnfs.sh       # -> Frameworks/Libnfs.xcframework
zsh scripts/check-frameworks.sh   # checks each slice's platform, minimum OS and exports
```

To build from the release tarballs instead of cloning upstream, extract each one into `.build/src/`
(each archive's top folder is the library's name, for example `.build/src/mpv`) and skip
`fetch-sources.sh`.

## Licenses

The libraries are under their own licenses (see `licenses/` and `SOURCES.md`). The build scripts in
`scripts/` and this documentation are under the MIT License (see `LICENSE`); that license does not
cover the libraries.
