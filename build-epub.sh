#!/usr/bin/env bash
# Build bgc.epub from an upstream bgc checkout using Beej's bgbspd build
# system, with math rendered as MathML instead of --webtex.
#
# Usage: build-epub.sh [BGC_DIR] [BGBSPD_DIR] [OUT_DIR]
#
#   BGC_DIR     bgc source checkout (default: fresh clone of upstream main)
#   BGBSPD_DIR  bgbspd checkout     (default: fresh clone of upstream master)
#   OUT_DIR     where to put the epub and build-info.env (default: ./dist)
#
# Outputs:
#   $OUT_DIR/bgc-vX.Y.Z.epub
#   $OUT_DIR/build-info.env   VERSION, BGC_SHA, BGBSPD_SHA, PANDOC_VERSION, COPYRIGHT

set -euo pipefail

BGC_UPSTREAM=https://github.com/beejjorgensen/bgc.git
BGBSPD_UPSTREAM=https://github.com/beejjorgensen/bgbspd.git

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

bgc_dir=${1:-}
bgbspd_src=${2:-}
out_dir=${3:-./dist}

if [[ -z $bgc_dir ]]; then
    git clone --quiet --depth 1 "$BGC_UPSTREAM" "$work/bgc"
    bgc_dir=$work/bgc
fi
if [[ -z $bgbspd_src ]]; then
    git clone --quiet --depth 1 "$BGBSPD_UPSTREAM" "$work/bgbspd-src"
    bgbspd_src=$work/bgbspd-src
fi

bgc_dir=$(cd "$bgc_dir" && pwd)
mkdir -p "$out_dir"
out_dir=$(cd "$out_dir" && pwd)

# --- Version -----------------------------------------------------------------

version_date=$(sed -n 's/^VERSION_DATE="\(.*\)"$/\1/p' "$bgc_dir/src/Makefile")
version=$(grep -oE '^v[0-9]+\.[0-9]+\.[0-9]+' <<<"$version_date" || true)
if [[ -z $version ]]; then
    echo "error: could not parse version from VERSION_DATE: '$version_date'" >&2
    exit 1
fi
copyright=${version_date#"$version, "}

# --- Patch a private copy of bgbspd ------------------------------------------
# --webtex -> MathML (math works offline), plus our epubcheck fixes filter.

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
bgbspd=$work/bgbspd
cp -r "$bgbspd_src" "$bgbspd"

# The epub rule is the only place --webtex appears. If that ever changes,
# fail loudly rather than silently shipping web-dependent (or no) math.
webtex_count=$(grep -c -- '--webtex' "$bgbspd/source.make" || true)
if [[ $webtex_count -ne 1 ]]; then
    echo "error: expected exactly one '--webtex' in bgbspd/source.make, found $webtex_count" >&2
    echo "       upstream build rule changed; review the epub rule and update build-epub.sh" >&2
    exit 1
fi
# lang is explicit because pandoc otherwise derives it from the locale, and
# CI runs with LANG=C.UTF-8, which gives the invalid language tag "C".
sed -i "s|--webtex|--math-method=mathml --lua-filter $here/epub-fixes.lua --metadata lang=en-US|" "$bgbspd/source.make"

# --- Build -------------------------------------------------------------------

export TERM=${TERM:-dumb}   # main.make/source.make call tput
make -C "$bgc_dir/src" BGBSPD_BUILD_DIR="$bgbspd" bgc.epub

epub=$out_dir/bgc-$version.epub
mv "$bgc_dir/src/bgc.epub" "$epub"
make -C "$bgc_dir/src" BGBSPD_BUILD_DIR="$bgbspd" clean >/dev/null

# --- Build info --------------------------------------------------------------

sha_of() { git -C "$1" rev-parse HEAD 2>/dev/null || echo unknown; }

cat >"$out_dir/build-info.env" <<EOF
VERSION=$version
BGC_SHA=$(sha_of "$bgc_dir")
BGBSPD_SHA=$(sha_of "$bgbspd_src")
PANDOC_VERSION=$(pandoc --version | head -1 | awk '{print $2}')
COPYRIGHT=$copyright
EPUB=$epub
EOF

echo "built $epub"
