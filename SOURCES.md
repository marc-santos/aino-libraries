# Sources

The exact versions that ship in Aino. The commit is the authoritative pin; the tag is what
`scripts/env.sh` clones. Tarballs are attached to the Release and are checkouts of that commit with
submodules and without `.git` metadata.

Since 2026-11-28 the scripts also build tvOS (device and simulator) from the same sources.

| Library | Version | Framework | License | Upstream | Commit | Tarball |
|---|---|---|---|---|---|---|
| mpv | v0.42.0 | Libmpv | LGPL-2.1-or-later | https://github.com/mpv-player/mpv | `b0841e8c4d156b8403dc1876c4cbd9011eb583f3` | `mpv-v0.42.0.tar.gz` |
| FFmpeg | n8.1.3 | Libmpv | LGPL-2.1-or-later | https://github.com/FFmpeg/FFmpeg | `1041abdc962f4cc4f394aa8de9dc5236c0c3b9e7` | `ffmpeg-n8.1.3.tar.gz` |
| libplacebo | v7.387.0 | Libmpv | LGPL-2.1-or-later | https://code.videolan.org/videolan/libplacebo | `275f7dea27924cdd34ab2e6c20e448b6bc4fab65` | `libplacebo-v7.387.0.tar.gz` |
| FriBidi | v1.0.18 | Libmpv | LGPL-2.1-or-later | https://github.com/fribidi/fribidi | `15393e4937aa95bcf865d92143735746aeb654fa` | `fribidi-v1.0.18.tar.gz` |
| libass | 0.17.5 | Libmpv | ISC | https://github.com/libass/libass | `4a05d8127f525943ebf45fdc6497c9e665947f0d` | `libass-0.17.5.tar.gz` |
| HarfBuzz | 15.1.0 | Libmpv | MIT | https://github.com/harfbuzz/harfbuzz | `3df40d9b98d6b32f0e4288d4ecfbb158ddb3a372` | `harfbuzz-15.1.0.tar.gz` |
| FreeType | VER-2-14-3 (2.14.3) | Libmpv | FreeType License (FTL) | https://github.com/freetype/freetype | `0a0221a1347e2f1e07c395263540026e9a0aa7c7` | `freetype-VER-2-14-3.tar.gz` |
| libsmb2 | v6.0.0 (tag `libsmb2-6.0`) | Libsmb2 | LGPL-2.1-or-later | https://github.com/sahlberg/libsmb2 | `b9444620ba7f26ed216a663bf2282a9427e36c36` | `libsmb2-libsmb2-6.0.tar.gz` |
| libnfs | libnfs-8.0.1 | Libnfs | LGPL-2.1-or-later (protocol files BSD) | https://github.com/sahlberg/libnfs | `504caa8c1c249da799b4a3bf88419f10b650e75b` | `libnfs-libnfs-8.0.1.tar.gz` |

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
2386aef1ad5185834d0a113c43bd10af5190fb5e8d5842fd833026e9d3c8273e  ffmpeg-n8.1.3.tar.gz
5aa2fc9a913ba7c4c32226ad96589007221e680363aa0db60504ffbca63b0a56  freetype-VER-2-14-3.tar.gz
d97e9b6578c542e2fe16f1d7860544c6b660b9d5a0c6d3d357f74dd11fa3eb7e  fribidi-v1.0.18.tar.gz
0f8a3433e74ddc798004e4d1866fd9cd48fdb447130dbfe756b31be435c6aa58  harfbuzz-15.1.0.tar.gz
418805bd557aa5fc3310c90cb879bd63b23a2ea7f0a7a8af69bade10be8e7c1d  libass-0.17.5.tar.gz
9aec2b1c64abcbb94a5e3149540dabdf9b1628ee1058eccca932b3f007828628  libnfs-libnfs-8.0.1.tar.gz
3c62ccb98a4015e98b67284c7eff7c8398cb8e8ad57f62eae6fc751f52d48c5a  libplacebo-v7.387.0.tar.gz
8a48d3809b68741906c3a4f2171a73f8b23a4a82c50b9caeb876b884fd82ed5e  libsmb2-libsmb2-6.0.tar.gz
b9a763b9ab8d5d84bbc4c46760d73fd05bc00ee6b6617582bcc9804991c91907  mpv-v0.42.0.tar.gz
```

## Patches

None. Every library is built from its unmodified upstream source.
