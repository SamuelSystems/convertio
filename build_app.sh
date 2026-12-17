#!/bin/zsh
# Build Convertio.app (universal arm64 + x86_64, ad-hoc signed) and a release zip.
#   BUNDLE_FFMPEG=1  also copy ffmpeg into Contents/Resources (local use only:
#                    Homebrew's ffmpeg is dynamic and GPL, do not distribute it)
#   FFMPEG_BIN=path  ffmpeg to bundle (default: the one in PATH)
set -e
cd "$(dirname "$0")"

swift build -c release --arch arm64 --arch x86_64
BIN=$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/Convertio

APP=dist/Convertio.app
rm -rf $APP && mkdir -p $APP/Contents/{MacOS,Resources}
cp "$BIN" $APP/Contents/MacOS/
cp Resources/Info.plist $APP/Contents/

if [ "${BUNDLE_FFMPEG:-0}" = "1" ]; then
  FF=${FFMPEG_BIN:-$(command -v ffmpeg || true)}
  [ -n "$FF" ] && cp "$FF" $APP/Contents/Resources/ffmpeg && echo "bundled ffmpeg: $FF"
fi

codesign --force --deep -s - $APP

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
ZIP=dist/Convertio-$VERSION.zip
rm -f $ZIP
ditto -c -k --norsrc --noextattr --noacl --keepParent $APP $ZIP

echo "built $APP ($(lipo -archs $APP/Contents/MacOS/Convertio))"
echo "release zip: $ZIP"
