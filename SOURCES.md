# Sources

The exact versions that ship in Aino. The commit is the authoritative pin; the tag is what
`scripts/env.sh` clones. Tarballs are attached to the Release and are checkouts of that commit with
submodules and without `.git` metadata.

Since 2026-11-30 the scripts also build libssh2 and Mbed TLS (`build-libssh2.sh`), for SFTP and FTPS. Their
licenses don't require publishing source, so they have no tarball; `fetch-sources.sh` clones their pinned tags.
Since 2026-12-12 `Libmpv` and `Libmbedtls` carry a privacy manifest from `scripts/privacy/`; no source or version
changed, so the tarballs are the same as in `aino-2026-11-29`.

Since 2026-11-28 the scripts also build tvOS (device and simulator) from the same sources, FFmpeg decodes AV1 through dav1d (`--enable-libdav1d`), and `Libmpv` exports FFmpeg's public API.

| Library | Version | Framework | License | Upstream | Commit | Tarball |
|---|---|---|---|---|---|---|
| mpv | v0.42.0 | Libmpv | LGPL-2.1-or-later | https://github.com/mpv-player/mpv | `b0841e8c4d156b8403dc1876c4cbd9011eb583f3` | `mpv-v0.42.0.tar.gz` |
| FFmpeg | n8.1.3 | Libmpv | LGPL-2.1-or-later | https://github.com/FFmpeg/FFmpeg | `1041abdc962f4cc4f394aa8de9dc5236c0c3b9e7` | `ffmpeg-n8.1.3.tar.gz` |
| libplacebo | v7.387.0 | Libmpv | LGPL-2.1-or-later | https://code.videolan.org/videolan/libplacebo | `275f7dea27924cdd34ab2e6c20e448b6bc4fab65` | `libplacebo-v7.387.0.tar.gz` |
| FriBidi | v1.0.18 | Libmpv | LGPL-2.1-or-later | https://github.com/fribidi/fribidi | `15393e4937aa95bcf865d92143735746aeb654fa` | `fribidi-v1.0.18.tar.gz` |
| libass | 0.17.5 | Libmpv | ISC | https://github.com/libass/libass | `4a05d8127f525943ebf45fdc6497c9e665947f0d` | `libass-0.17.5.tar.gz` |
| HarfBuzz | 15.1.0 | Libmpv | MIT | https://github.com/harfbuzz/harfbuzz | `3df40d9b98d6b32f0e4288d4ecfbb158ddb3a372` | `harfbuzz-15.1.0.tar.gz` |
| dav1d | 1.5.5 | Libmpv | BSD-2-Clause | https://code.videolan.org/videolan/dav1d | `6c7bee685677fd997a431302be4fea8ea4017606` | `dav1d-1.5.5.tar.gz` |
| FreeType | VER-2-14-3 (2.14.3) | Libmpv | FreeType License (FTL) | https://github.com/freetype/freetype | `0a0221a1347e2f1e07c395263540026e9a0aa7c7` | `freetype-VER-2-14-3.tar.gz` |
| libsmb2 | v6.0.0 (also tagged `libsmb2-6.0`) | Libsmb2 | LGPL-2.1-or-later | https://github.com/sahlberg/libsmb2 | `b9444620ba7f26ed216a663bf2282a9427e36c36` | `libsmb2-v6.0.0.tar.gz` |
| libnfs | libnfs-8.0.1 | Libnfs | LGPL-2.1-or-later (protocol files BSD) | https://github.com/sahlberg/libnfs | `504caa8c1c249da799b4a3bf88419f10b650e75b` | `libnfs-libnfs-8.0.1.tar.gz` |
| libssh2 | libssh2-1.11.1 | Libssh2 | BSD-3-Clause | https://github.com/libssh2/libssh2 | `a312b43325e3383c865a87bb1d26cb52e3292641` | none (permissive license; clone the tag) |
| Mbed TLS | v3.6.8 | Libmbedtls | Apache-2.0 | https://github.com/Mbed-TLS/mbedtls | `82e69999f91126589a28b70dd75b69fbcabe2711` | none (permissive license; clone the tag) |

## Submodules inside the tarballs

| In | Submodule | Commit |
|---|---|---|
| FreeType | `subprojects/dlg` | `395ccad2c1e0daae535c4d20bb0a3f2424648e17` |
| libplacebo | `3rdparty/Vulkan-Headers` | `74d8a6cb930c68ef617b202c3ff3c59d919e086b` |
| libplacebo | `3rdparty/fast_float` | `97b54ca9e75f5303507699d27c6b4f4efe4641a1` |
| libplacebo | `3rdparty/glad` | `73db193f853e2ee079bf3ca8a64aa2eaf6459043` |
| libplacebo | `3rdparty/jinja` | `15206881c006c79667fe5154fe80c01c65410679` |
| libplacebo | `3rdparty/markupsafe` | `297fc8e356e6836a62087949245d09a28e9f1b13` |
| libplacebo | `demos/3rdparty/nuklear` | `242f35efa067a46c595645eeda7b1771ea1f83b1` |

## Checksums (SHA-256)

```
86a1b1e67ac64780f87f12191eabca0b8e22ff3781294ed36995ceef1854b8c7  dav1d-1.5.5.tar.gz
8ecf85a234bd96acd2f434852e5264deb4aa0e2b9ff8eac949732eb0a6657149  ffmpeg-n8.1.3.tar.gz
ede5562f213d61cf03c8693887eac2b8dc1764557ba643a6634f7582b90bafb4  freetype-VER-2-14-3.tar.gz
1cd3f31268757fd17c261f309ea41eb1086f598e846f12c48126b0385f7200cc  fribidi-v1.0.18.tar.gz
a0b4ed24eaee152f250aeecea16dd37cceb6c75d3fc0244107ac11b9d3292911  harfbuzz-15.1.0.tar.gz
43b49abc3f89b5c85beebf291cb796d438177fae1cfe49da438f96c338519741  libass-0.17.5.tar.gz
4266651211cf61b2329d8e4680101f40989713885e57be4ed0b80dbc8eb80db9  libnfs-libnfs-8.0.1.tar.gz
7ac8980a7bdd915644ce4719a89b8e53c882c5c22ab807867f47f46f56938847  libplacebo-v7.387.0.tar.gz
fd5d8455635b76a2dd0584bb7fd59faa6ec8ac5fad9e65c5746b68838b1ed243  libsmb2-v6.0.0.tar.gz
6240aead7951edea3cc98fa0fde8eddecc7bc8052e884ca338f062c3856e3856  mpv-v0.42.0.tar.gz
```

## Patches

One, in mpv. Every other library is built from its unmodified upstream source. Patches live in
`scripts/patches/<library>/` and are applied in name order by `apply_patches` in `scripts/env.sh`.

- `scripts/patches/mpv/0001-audiounit-stereo-without-channel-layout.patch`
  (SHA-256 `332097fc30350fec0687b43460379ec66c1b3f25db4d8ecaad8b25212b571547`): mpv's iOS and tvOS audio
  output (`ao_audiounit`) plays stereo when the audio route reports no channel layout, instead of playing no
  sound. In Aino 1.1.0 and later; not in 1.0.0. The mpv tarball in release `aino-2026-11-29` is the
  unpatched pinned tag (`v0.42.0`); `build-libmpv.sh` applies the patch before building mpv.
