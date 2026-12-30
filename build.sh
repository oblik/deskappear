#!/bin/sh
# Builds dist/Deskappear.app for Apple silicon and Intel.
# Signs for this Mac only, unless SIGN_IDENTITY names a certificate.
set -eu
cd "$(dirname "$0")"
. ./config.sh
SIGN_IDENTITY=${SIGN_IDENTITY:--}
APP="dist/$NAME.app"

set -- -c release --arch arm64 --arch x86_64
swift build "$@"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build "$@" --show-bin-path)/Deskappear" "$APP/Contents/MacOS/$NAME"
strip -x "$APP/Contents/MacOS/$NAME" 2>/dev/null
install -m 644 AppIcon.icns "$APP/Contents/Resources/icon.icns"
install -m 644 looks-compact/look-*.webp App/oblik.svg "$APP/Contents/Resources/"
sed -e "s/@NAME@/$NAME/g" -e "s/@BUNDLE_ID@/$BUNDLE_ID/g" -e "s/@VERSION@/$VERSION/g" \
    -e "s/@BUILD@/$BUILD/g" -e "s/@MIN_MACOS@/$MIN_MACOS/g" -e "s/@COPYRIGHT@/$COPYRIGHT/g" \
    -e "s|@UPDATE_ADDRESS@|$UPDATE_ADDRESS|g" -e "s|@UPDATE_KEY@|$UPDATE_KEY|g" \
    App/Info.plist > "$APP/Contents/Info.plist"
plutil -lint -s "$APP/Contents/Info.plist"

# Hardened runtime is required for notarization, so every build is tested with it.
if [ "$SIGN_IDENTITY" = - ]; then
  codesign --force --options runtime --sign - "$APP"
else
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi
codesign --verify --strict "$APP"
echo "Built $APP $VERSION ($BUILD)"
