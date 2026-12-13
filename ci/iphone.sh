#!/usr/bin/env bash
set -euo pipefail
cd "$CM_BUILD_DIR"
out="$CM_BUILD_DIR/build"
xcodebuild -version
xcodebuild -project "$out/ios/MintMarket.xcodeproj" -scheme MintMarket \
  -configuration Release -destination 'generic/platform=iOS' -sdk iphoneos \
  -derivedDataPath "$out/DerivedData" ONLY_ACTIVE_ARCH=NO ARCHS=arm64 \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" PROVISIONING_PROFILE_SPECIFIER="" \
  COMPILER_INDEX_STORE_ENABLE=NO build 2>&1 | tee "$out/xcode.log"
app="$out/DerivedData/Build/Products/Release-iphoneos/MintMarket.app"
test -x "$app/MintMarket"
test -s "$app/MintMarket.pck"
lipo "$app/MintMarket" -verify_arch arm64
plutil -lint "$app/Info.plist"
test ! -e "$app/embedded.mobileprovision"
test ! -e "$app/_CodeSignature"
mkdir -p "$out/Payload"
ditto --norsrc "$app" "$out/Payload/MintMarket.app"
cd "$out"
ipa="MintMarket-5.0-unsigned.ipa"
/usr/bin/zip -q -r -y "$ipa" Payload
python3 "$CM_BUILD_DIR/ci/check.py" "$ipa"
shasum -a 256 "$ipa" > "$ipa.sha256"
