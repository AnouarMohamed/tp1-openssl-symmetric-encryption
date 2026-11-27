#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
rm -f files/* evidence/* screenshots/* report/TP1_Rapport_OpenSSL.pdf
printf 'Fichiers générés supprimés.\n'
