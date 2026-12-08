#!/usr/bin/env bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
image_share=$project_dir/bin/image-share
if command -v magick >/dev/null 2>&1; then
  convert_image=(magick)
  identify_image=(magick identify)
elif command -v convert >/dev/null 2>&1 && command -v identify >/dev/null 2>&1; then
  convert_image=(convert)
  identify_image=(identify)
else
  printf 'image_share_test: skipping (missing ImageMagick)\n'
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
fail() { printf 'image_share_test: %s\n' "$*" >&2; exit 1; }
assert_fails() {
  local expected=$1 actual
  shift
  if actual=$("$@" 2>&1); then fail "unexpected success: $*"; fi
  [[ $actual == *"$expected"* ]] || fail "expected '$expected' in: $actual"
}
inspect() { "${identify_image[@]}" -format "$1" - < "$2"; }

# A detailed source with metadata, an alpha image and a multi-frame image.
input=$tmp/photo\ \[1\].png
"${convert_image[@]}" -size 1800x1200 plasma:fractal -set comment 'private comment' png:- > "$input"
cp "$input" "$tmp/original.png"
"${convert_image[@]}" -size 80x60 xc:none -fill red -draw 'rectangle 10,10 30,30' "$tmp/alpha.png"
"${convert_image[@]}" -size 20x20 xc:red xc:blue "$tmp/animated.gif"
"${convert_image[@]}" -size 100x60 xc:red -orient RightTop "$tmp/oriented.miff"

assert_fails 'unknown option' "$image_share" --bogus
assert_fails '--max-size must be' "$image_share" --max-size bad "$input"
assert_fails '--quality must be' "$image_share" --quality 101 "$input"
assert_fails '--max-kib must be' "$image_share" --max-kib -1 "$input"
assert_fails 'single still image' "$image_share" "$tmp/animated.gif"
assert_fails 'same file' "$image_share" -f "$input" "$input"
ln "$input" "$tmp/hardlink.png"
assert_fails 'same file' "$image_share" -f "$input" "$tmp/hardlink.png"
ln -s "$tmp/original.png" "$tmp/symlink.png"
assert_fails 'symbolic link' "$image_share" -f "$input" "$tmp/symlink.png"

"$image_share" "$input"
output=$tmp/photo\ \[1\]-share.webp
[[ $(inspect '%m %wx%h' "$output") == 'WEBP 1600x1067' ]] || fail 'wrong default output format or dimensions'
(( $(wc -c < "$output") <= 500 * 1024 )) || fail 'default size limit exceeded'
[[ -z $(inspect '%c' "$output") ]] || fail 'comment metadata retained'
assert_fails 'output already exists' "$image_share" "$input"
"$image_share" --force --max-size 900x900 --max-kib 80 "$input" >/dev/null
(( $(wc -c < "$output") <= 80 * 1024 )) || fail 'custom size limit exceeded'
cmp "$input" "$tmp/original.png" || fail 'original changed'

# The hard cap can fail; an existing output must remain intact even with -f.
cp "$output" "$tmp/previous.webp"
assert_fails 'cannot meet size limit' "$image_share" -f --max-kib 1 "$input" "$output"
cmp "$output" "$tmp/previous.webp" || fail 'existing output changed on failure'
assert_fails 'cannot meet size limit' "$image_share" --max-kib 1 "$input" "$tmp/impossible.webp"
[[ ! -e $tmp/impossible.webp ]] || fail 'failed conversion published output'

"$image_share" "$tmp/alpha.png" "$tmp/alpha.webp" >/dev/null
"$image_share" "$tmp/alpha.png" "$tmp/alpha-out.png" >/dev/null
"$image_share" "$tmp/alpha.png" "$tmp/alpha.jpg" >/dev/null
for image in "$tmp/alpha.webp" "$tmp/alpha-out.png"; do
  [[ $(inspect '%wx%h %[opaque]' "$image") == '80x60 '[fF]alse ]] || fail "lost alpha or upscaled: $image"
done
[[ $(inspect '%m %wx%h %[opaque]' "$tmp/alpha.jpg") == 'JPEG 80x60 '[tT]rue ]] || fail 'JPEG output incorrect'
"$image_share" "$tmp/oriented.miff" "$tmp/oriented.png" >/dev/null
[[ $(inspect '%wx%h' "$tmp/oriented.png") == '60x100' ]] || fail 'orientation was not corrected'
"$image_share" --max-kib 0 "$input" "$tmp/unlimited.png" >/dev/null
[[ $(inspect '%m %wx%h' "$tmp/unlimited.png") == 'PNG 1600x1067' ]] || fail 'unlimited PNG incorrect'
[[ -z $(inspect '%c' "$tmp/unlimited.png") ]] || fail 'PNG comment metadata retained'

mkdir "$tmp/home"
install_preview=$(HOME="$tmp/home" "$project_dir/install.sh" --only bin --check)
[[ $install_preview == *'/.local/bin/image-share'* ]] || fail 'installer does not expose image-share'
[[ ! -e "$tmp/home/.local/bin/image-share" ]] || fail 'installer dry run changed files'

printf 'image_share_test: ok\n'
