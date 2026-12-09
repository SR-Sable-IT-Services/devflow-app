#!/usr/bin/env bash
# One command from a logo to every icon and splash image:
#   tools/apply_branding.sh path/to/logo.png
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# -eq 1 ] || { echo "usage: $0 path/to/logo.png"; exit 1; }

python3 tools/make_brand_assets.py "$1"
dart run flutter_launcher_icons
dart run flutter_native_splash:create

# flutter_launcher_icons overwrites this Xcode setting with "AppIcon", which is
# not a valid value. Put the Flutter default back.
sed -i 's/ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = AppIcon;/ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;/' \
  ios/Runner.xcodeproj/project.pbxproj
echo "Done. Review with: git status"
