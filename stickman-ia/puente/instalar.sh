#!/data/data/com.termux/files/usr/bin/bash
# Instala Node.js en Termux y arranca el puente de AvA Stickman IA.
set -e
cd "$(dirname "$0")"
if ! command -v node >/dev/null 2>&1; then
  echo "Instalando Node.js…"
  pkg update -y && pkg install -y nodejs
fi
node puente.js
