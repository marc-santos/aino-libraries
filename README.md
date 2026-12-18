# aino-libraries

Source code, pinned versions and build scripts for the open source libraries that ship in Aino.
Provided to meet LGPL source obligations.

Aino itself is closed source. It ships these libraries as five dynamic frameworks, which the app
links dynamically (never statically), so you can rebuild a framework from the sources here and
replace it. Three hold LGPL code; the other two (`Libssh2`, `Libmbedtls`) are under permissive licenses
and are here so every framework in the app can be rebuilt the same way.

| Framework | Contents | License |
|---|---|---|
| `Libmpv.xcframework` | mpv, FFmpeg, libplacebo, FriBidi (LGPL-2.1-or-later); libass (ISC), HarfBuzz (MIT), FreeType (FTL), dav1d (BSD-2-Clause) | LGPL-2.1-or-later as a whole |
| `Libsmb2.xcframework` | libsmb2 | LGPL-2.1-or-later |
| `Libnfs.xcframework` | libnfs (the library only; its utilities and examples are GPL and are not built). Its protocol files are BSD. | LGPL-2.1-or-later |
| `Libssh2.xcframework` | libssh2, linked against `Libmbedtls` for its crypto (SFTP) | BSD-3-Clause |
| `Libmbedtls.xcframework` | Mbed TLS (libssh2's crypto and the FTPS client's TLS) | Apache-2.0 |

Since 2026-11-28 FFmpeg decodes AV1 through dav1d, and `Libmpv` also exports FFmpeg's public API
(`av_*`, `avformat_*`, `avio_*`, `avcodec_*`, `avutil_*`) with the FFmpeg headers that API needs, so the
app can remux video with FFmpeg directly. A replacement `Libmpv` must export the same.

Since 2026-12-12 `Libmpv` and `Libmbedtls` carry Apple's privacy manifest (`PrivacyInfo.xcprivacy`),
copied into each framework from `scripts/privacy/` by `make_framework` in `scripts/env.sh`; it gives
the reasons for the required-reason APIs the library calls. `check-frameworks.sh` checks that each
slice's manifest names every such API its binary imports. A replacement framework needs the same manifest.

Exact versions, upstream repositories, commits and checksums are in [`SOURCES.md`](SOURCES.md).
License texts are in [`licenses/`](licenses/). The source of each shipped version is attached to this
repository's [Releases](../../releases) as a tarball (a full checkout at the pinned tag, with
submodules).

## Which version

The Source Code link in the app opens this page, and each shipped version's scripts are at its tag.

| Aino version | Scripts | Source tarballs | Patches |
|---|---|---|---|
| 1.0.0 (build 850) | tag `aino-1.0.0` | release `aino-2026-11-29` | none |
| 1.1.0 (in development) | `main` | release `aino-2026-11-29` | mpv 0001 (`scripts/patches/mpv/`) |

## Platforms built

- `iphoneos` and `iphonesimulator` (arm64, minimum iOS 17.0)
- `appletvos` and `appletvsimulator` (arm64, minimum tvOS 17.0)

See `PLATFORMS`, `MIN_IOS` and `MIN_TVOS` in `scripts/env.sh`.

## Build options that matter for the license

- mpv is built with `-Dgpl=false`.
- FFmpeg is built without `--enable-gpl` and without `--enable-nonfree`.
- Aino's patches live in `scripts/patches/<library>/` and are applied by the build (`apply_patches` in
  `scripts/env.sh`). There is one, since Aino 1.1.0: `build-libmpv.sh` applies
  `scripts/patches/mpv/0001-audiounit-stereo-without-channel-layout.patch` to mpv before building it, so
  mpv's iOS and tvOS audio output plays stereo when the route reports no channel layout. Every other
  library is built from its unmodified upstream tag. See [`SOURCES.md`](SOURCES.md#patches).

## Rebuilding

Requires macOS with Xcode. Nothing is installed system-wide; everything goes under `.build/`.

```sh
zsh scripts/bootstrap-tools.sh    # meson, ninja, pkgconf, cmake in a local virtualenv
zsh scripts/fetch-sources.sh      # shallow-clones each pinned tag into .build/src
zsh scripts/build-libmpv.sh       # -> Frameworks/Libmpv.xcframework
zsh scripts/build-libsmb2.sh      # -> Frameworks/Libsmb2.xcframework
zsh scripts/build-libnfs.sh       # -> Frameworks/Libnfs.xcframework
zsh scripts/build-libssh2.sh      # -> Frameworks/Libmbedtls.xcframework and Libssh2.xcframework
zsh scripts/check-frameworks.sh   # checks each slice's platform, minimum OS, exports and privacy manifest
```

`scripts/list-notice-files.sh` and `scripts/extract_notices.py` collect the third-party notices the app
shows in its Acknowledgements; they aren't needed to build.

To build from the release tarballs instead of cloning upstream, extract each one into `.build/src/`
(each archive's top folder is the library's name, for example `.build/src/mpv`) and skip
`fetch-sources.sh`.

## Licenses

The libraries are under their own licenses (see `licenses/` and `SOURCES.md`). The build scripts in
`scripts/` and this documentation are under the MIT License (see `LICENSE`); that license does not
cover the libraries.
