#!/bin/zsh
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_ROOT"

# Pass an existing archive as the first argument to skip compilation.
if (( $# > 0 )); then
    ARCHIVE_PATH="$1"
    if [[ ! -d "$ARCHIVE_PATH/Products/Applications/SimpleMD.app" ]]; then
        echo "Archive inválido: $ARCHIVE_PATH" >&2
        exit 1
    fi
    OUTPUT_PATH="$(dirname "$ARCHIVE_PATH")"
else
    OUTPUT_PATH="$PROJECT_ROOT/Build/AppStore-$(date +%Y%m%d-%H%M%S)"
    ARCHIVE_PATH="$OUTPUT_PATH/SimpleMD.xcarchive"
    mkdir -p "$OUTPUT_PATH"
    xcodebuild -project SimpleMD.xcodeproj -scheme SimpleMD \
        -configuration Release -destination 'generic/platform=macOS' \
        -archivePath "$ARCHIVE_PATH" archive \
        2>&1 | tee "$OUTPUT_PATH/archive.log"
fi

xcodebuild -exportArchive -archivePath "$ARCHIVE_PATH" \
    -exportPath "$OUTPUT_PATH/Export" \
    -exportOptionsPlist "$PROJECT_ROOT/ExportOptions.plist" \
    2>&1 | tee "$OUTPUT_PATH/export.log"

echo "Pacote para o Transporter: $OUTPUT_PATH/Export"
