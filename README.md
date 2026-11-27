# TP N°1 — Cryptage symétrique avec OpenSSL

Travaux pratiques de l’Université Mundiapolis, AU 2026–2027, Pr. AGRIMA. Le dépôt contient les fichiers produits, les journaux des commandes, dix captures du terminal GNOME Ptyxis et le rapport français.

## Environnement et prérequis

Exécution vérifiée le 27 novembre 2026 sur Fedora 43, noyau `7.3.4-100.fc43.x86_64`, OpenSSL 3.5.9. Requis pour le script : Bash, OpenSSL, `xxd`, `cmp`, `sha256sum`.

## Exécuter

```bash
./run_lab.sh
```

`run_lab.sh` exécute les dix étapes dans l’ordre, écrit les sorties dans `evidence/step*.txt` et produit les fichiers de `files/`. Il peut être relancé ; les sels et le fichier `Key` changent, donc les empreintes et les fichiers chiffrés changent également. La commande `./clean.sh` efface les sorties générées, les journaux, les captures et le PDF.

Les captures ont été prises dans Ptyxis, commande par commande. Les PNG sont au format 1920 × 1080. Le rapport PDF est fourni dans `report/`.

## Résultats observés

| Variante | Fichier chiffré | Taille | Vérification |
|---|---|---:|---|
| Triple DES, binaire | `message.enc` | 136 octets | `cmp` et SHA-256 concordent |
| Triple DES, Base64 | `message_a.enc` | 187 octets | `cmp` concorde |
| RC4, binaire | `message_rc4.enc` | 132 octets | `cmp` et SHA-256 concordent |
| AES-256-CBC, binaire | `message_aes.enc` | 128 octets | `cmp` et SHA-256 concordent |

Le message source fait 116 octets. RC4 a fonctionné avec `-provider legacy -provider default` sur cette machine. Triple DES et RC4 sont conservés uniquement pour le TP ; AES-256 est le choix approprié parmi ces trois algorithmes pour un nouveau chiffrement. Pour un usage réel, choisir un mode authentifié et gérer correctement les IV.

## Précisions OpenSSL 3

- Les commandes à phrase secrète utilisent `-pbkdf2 -md sha256 -pass pass:...` pour éviter la dérivation historique et les invites interactives. La phrase secrète dans le script est une valeur de démonstration.
- `des-ede3-cbc` est disponible dans `openssl enc -list`.
- `-k` est une phrase secrète, pas un nom de fichier. `-pass file:Key` ou `-kfile Key` lit une phrase secrète, mais `Key` est binaire et peut contenir des retours à la ligne ou des octets NUL. Le TP AES utilise donc `-K` et `-iv` avec l’hexadécimal issu des octets de `Key`.
- `openssl rand -out files/Key 64` crée 64 **octets**, soit 512 bits. AES-256 utilise les 32 premiers octets comme clé et les 16 suivants comme IV dans cette démonstration.
- **`files/Key` est une clé jetable de laboratoire : ne jamais la réutiliser.**

## Structure

```text
files/          message, fichiers chiffrés/déchiffrés, Key
evidence/       sorties des dix étapes et vérification des fichiers
screenshots/    dix captures PNG de Ptyxis
report/         TP1_Rapport_OpenSSL.pdf
run_lab.sh      exécution reproductible du TP
clean.sh        suppression des sorties générées
```

Références : [OpenSSL enc](https://docs.openssl.org/3.5/man1/openssl-enc/), [fournisseur legacy OpenSSL](https://docs.openssl.org/3.5/man7/OSSL_PROVIDER-legacy/), [retrait du Triple DES par le NIST](https://csrc.nist.gov/pubs/sp/800/67/r2/final).
