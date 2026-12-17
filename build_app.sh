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

# App icon: Resources/AppIcon.png (1024px, exported from AppIcon.svg) -> AppIcon.icns
ICONSET=$(mktemp -d)/AppIcon.iconset && mkdir -p $ICONSET
for s in 16 32 128 256 512; do
  sips -z $s $s Resources/AppIcon.png --out $ICONSET/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) Resources/AppIcon.png --out $ICONSET/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $ICONSET -o $APP/Contents/Resources/AppIcon.icns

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
