#!/usr/bin/env bash
set -euo pipefail

# Verifica que nenhuma cor literal (Color(0x...) ou Colors.*) existe fora de
# lib/design/theme/t20_palette.dart.
MATCHES=$(grep -rnE 'Color\(0x|Colors\.' lib/ \
  --exclude='t20_palette.dart' \
  --exclude='main.dart' || true)

if [[ -n "$MATCHES" ]]; then
  echo "ERRO: cores literais encontradas fora de lib/design/theme/t20_palette.dart:"
  echo "$MATCHES"
  exit 1
fi

echo "OK"
