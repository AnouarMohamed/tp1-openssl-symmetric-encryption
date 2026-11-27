#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p files evidence screenshots
PASS='tp1-mundiapolis-2026-throwaway'
LOG=''

step() {
  local n="$1" title="$2"
  LOG="evidence/step${n}_${title}.txt"
  : > "$LOG"
  printf 'TP N°1 — Étape %s : %s\n' "$n" "$title" | tee -a "$LOG"
  printf 'Répertoire : %s\n\n' "$PWD" | tee -a "$LOG"
}

run() {
  printf '$' | tee -a "$LOG"
  printf ' %q' "$@" | tee -a "$LOG"
  printf '\n' | tee -a "$LOG"
  "$@" 2>&1 | tee -a "$LOG"
  local status=${PIPESTATUS[0]}
  printf '\n' | tee -a "$LOG"
  return "$status"
}

note() { printf '%s\n' "$*" | tee -a "$LOG"; }

step 01 version
run cat /etc/fedora-release
run uname -r
run openssl version -a

step 02 create_message
run bash -c "printf '%s\\n' 'Bonjour tout le monde !' 'Ce document est utilisé pour tester le chiffrement/déchiffrement symétrique' 'avec OpenSSL' > files/message"
run cat files/message
run ls -l files/message
run wc -c files/message

step 03 des3_encrypt
run bash -c "openssl enc -list | grep -E '(^|[[:space:]])-(des-ede3-cbc|des3)([[:space:]]|$)'"
run openssl enc -des-ede3-cbc -e -pbkdf2 -md sha256 -pass "pass:$PASS" -in files/message -out files/message.enc
run ls -l files/message.enc
run xxd -l 48 files/message.enc
run openssl enc -des-ede3-cbc -e -pbkdf2 -md sha256 -pass "pass:$PASS" -in files/message -out files/message_again.enc
if cmp -s files/message.enc files/message_again.enc; then
  note 'ERREUR : deux chiffrements DES3 identiques'
  exit 1
else
  note '$ cmp -s files/message.enc files/message_again.enc'
  note 'Résultat : fichiers différents (sel aléatoire)'
fi
run sha256sum files/message.enc files/message_again.enc

step 04 des3_decrypt
run openssl enc -des-ede3-cbc -d -pbkdf2 -md sha256 -pass "pass:$PASS" -in files/message.enc -out files/message.dec
run cat files/message.dec
run ls -l files/message.dec

step 05 des3_verify
run diff files/message files/message.dec
run cmp files/message files/message.dec
run sha256sum files/message files/message.dec

step 06 binary_display
note '$ cat files/message.enc > evidence/step06_cat_raw.bin'
cat files/message.enc > evidence/step06_cat_raw.bin
note 'Sortie binaire brute conservée dans evidence/step06_cat_raw.bin.'
run bash -c 'cat -v files/message.enc'
run xxd files/message.enc

step 07 base64
run openssl enc -des-ede3-cbc -e -a -pbkdf2 -md sha256 -pass "pass:$PASS" -in files/message -out files/message_a.enc
run cat files/message_a.enc
run openssl enc -des-ede3-cbc -d -a -pbkdf2 -md sha256 -pass "pass:$PASS" -in files/message_a.enc -out files/message_a.dec
run cmp files/message files/message_a.dec
run sha256sum files/message files/message_a.dec
run wc -c files/message.enc files/message_a.enc

step 08 rc4
run bash -c "openssl enc -list -provider legacy -provider default | grep -E '(^|[[:space:]])-rc4([[:space:]]|$)'" || note 'RC4 absent de la liste des chiffrements.'
if run openssl enc -rc4 -provider legacy -provider default -e -pbkdf2 -md sha256 -pass "pass:$PASS" -in files/message -out files/message_rc4.enc; then
  cipher=rc4
elif run openssl enc -rc4-40 -provider legacy -provider default -e -pbkdf2 -md sha256 -pass "pass:$PASS" -in files/message -out files/message_rc4.enc; then
  cipher=rc4-40
else
  note 'RC4 et RC4-40 indisponibles : erreur réelle ci-dessus.'
  printf 'unavailable\n' > evidence/rc4_status.txt
  cipher=''
fi
if [[ -n "$cipher" ]]; then
  printf '%s\n' "$cipher" > evidence/rc4_status.txt
  run openssl enc "-$cipher" -provider legacy -provider default -d -pbkdf2 -md sha256 -pass "pass:$PASS" -in files/message_rc4.enc -out files/message_rc4.dec
  run cmp files/message files/message_rc4.dec
  run sha256sum files/message files/message_rc4.dec
  run wc -c files/message_rc4.enc
fi

step 09 generate_key
run openssl rand -out files/Key 64
run wc -c files/Key
run bash -c "printf 'Taille en bits : '; expr \$(wc -c < files/Key) \\* 8"
run sha256sum files/Key

step 10 aes_key_file
material="$(xxd -p -c 256 files/Key)"
key_hex="${material:0:64}"
iv_hex="${material:64:32}"
note '$ xxd -p -c 256 files/Key  # 32 premiers octets = clé, 16 suivants = IV'
note 'Clé AES-256 et IV dérivés des octets du fichier Key.'
run openssl enc -aes-256-cbc -e -nosalt -K "$key_hex" -iv "$iv_hex" -in files/message -out files/message_aes.enc
run openssl enc -aes-256-cbc -d -nosalt -K "$key_hex" -iv "$iv_hex" -in files/message_aes.enc -out files/message_aes.dec
run cmp files/message files/message_aes.dec
run sha256sum files/message files/message_aes.dec
run wc -c files/message_aes.enc
run xxd -l 32 files/message_aes.enc

printf '\nToutes les étapes exécutées.\n'
