# Image sharing utility

Added `bin/image-share`, following the command interface of `video-share`.
It uses the existing ImageMagick dependency in the Debian/LMDE and Fedora
manifests. The macOS optional Brewfile now includes ImageMagick; the root
installer registers the command on all supported platforms.

The initial web publishing defaults are WebP, a 1600x1600 bounding box,
quality 82 and a 500 KiB hard limit. JPEG and PNG are selectable by output
extension. For a hard limit, quality falls to 65 before dimensions decrease;
the automatic resize stops at a 640-pixel long edge (or the initial smaller
size). The source stays unchanged, and an impossible size limit leaves no
new output. `--max-kib 0` disables the byte limit. The default no-overwrite
publication uses a hard link in the destination directory, so it requires
hard-link support (normal Linux and macOS local filesystems).

Verified in a Linux container with ImageMagick 7.1.2-1:

- `bash -n bin/image-share` and `bash -n tests/image_share_test.sh`.
- `bash tests/image_share_test.sh`, `sh tests/bin_options_test.sh`, and
  `bash tests/platform_test.sh`.
- A synthetic 1800x1200 PNG (10689.1 KiB) became a 1600x1067 WebP
  (119.1 KiB); this result is not representative of every source.
- A JPEG with orientation, author, description and GPS EXIF tags was
  converted to WebP, JPEG and PNG; all three had corrected orientation
  and no EXIF tags when independently read with Pillow.

ImageMagick 6 and macOS native runs have not been verified locally. The
existing GitHub Actions platform matrix now installs ImageMagick and runs
the focused regression suite on Ubuntu and macOS. HEIC support depends
on installed delegates, and wide-gamut ICC conversion is not verified.
