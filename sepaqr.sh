#!/usr/bin/env bash
# Generate an EPC SEPA Credit Transfer QR code with qrencode.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: sepaqr.sh -n NAME -i IBAN [options]

Required:
  -n NAME          Beneficiary name (1-70 characters)
  -i IBAN          Beneficiary IBAN (1-34 characters)

Options:
  -b BIC           Beneficiary BIC (required for version 001; max 11 chars)
  -a AMOUNT        Euro amount (positive, up to 999999999.99)
  -p PURPOSE       Purpose code (max 4 characters)
  -r REFERENCE     Creditor reference (max 35 characters)
  -m REMITTANCE    Unstructured remittance information (max 140 characters)
  -I INFORMATION   Additional information (max 70 characters)
  -v VERSION       EPC format version: 001 (default) or 002
  -c CHARSET       EPC charset number: 1-8 (default: 1 / UTF-8)
  -o FILE          Output image (default: sepa-transfer.png)
  -h               Show this help

Reference and remittance information are mutually exclusive. Requires qrencode.
EOF
}

fail() {
  printf 'sepaqr: %s\n' "$1" >&2
  exit 2
}

name=''
iban=''
bic=''
amount=''
purpose=''
reference=''
remittance=''
information=''
version=001
charset=1
output='sepa-transfer.png'

while getopts ':n:i:b:a:p:r:m:I:v:c:o:h' opt; do
  case "$opt" in
    n) name=$OPTARG ;;
    i) iban=$OPTARG ;;
    b) bic=$OPTARG ;;
    a) amount=$OPTARG ;;
    p) purpose=$OPTARG ;;
    r) reference=$OPTARG ;;
    m) remittance=$OPTARG ;;
    I) information=$OPTARG ;;
    v) version=$OPTARG ;;
    c) charset=$OPTARG ;;
    o) output=$OPTARG ;;
    h) usage; exit 0 ;;
    :) fail "option -$OPTARG requires an argument" ;;
    \?) fail "unknown option: -$OPTARG" ;;
  esac
done
shift $((OPTIND - 1))
(( $# == 0 )) || fail 'unexpected positional arguments (see -h)'

command -v qrencode >/dev/null 2>&1 || fail 'qrencode is required but was not found in PATH'
[[ -n $name ]] || fail 'beneficiary name (-n) is required'
[[ -n $iban ]] || fail 'IBAN (-i) is required'
[[ $version == 001 || $version == 002 ]] || fail 'version must be 001 or 002'
[[ $charset =~ ^[1-8]$ ]] || fail 'charset must be a number from 1 to 8'
[[ $version == 002 || -n $bic ]] || fail 'BIC (-b) is required for version 001'
[[ -z $reference || -z $remittance ]] || fail 'use either -r or -m, not both'

char_count() {
  printf '%s' "$1" | wc -m | tr -d '[:space:]'
}

check_length() {
  local label=$1 value=$2 max=$3 count
  count=$(char_count "$value")
  (( count <= max )) || fail "$label must be at most $max characters"
}

for value in "$name" "$iban" "$bic" "$amount" "$purpose" "$reference" "$remittance" "$information"; do
  case "$value" in
    *$'\n'*) fail 'field values must not contain newline characters' ;;
  esac
done

check_length 'beneficiary name' "$name" 70
check_length 'IBAN' "$iban" 34
check_length 'BIC' "$bic" 11
check_length 'purpose' "$purpose" 4
check_length 'creditor reference' "$reference" 35
check_length 'remittance information' "$remittance" 140
check_length 'additional information' "$information" 70

if [[ -n $amount ]]; then
  [[ $amount =~ ^[0-9]+([.][0-9]{1,2})?$ ]] || fail 'amount must be a positive euro amount with at most two decimal places'
  awk -v amount="$amount" 'BEGIN { if (amount <= 0 || amount > 999999999.99) exit 1 }' || fail 'amount must be greater than zero and at most 999999999.99'
fi

# Field order follows EPC069-12 and the original library's prepareQRText().
fields=(BCD "$version" "$charset" SCT "$bic" "$name" "$iban" "EUR$amount" "$purpose" "$reference" "$remittance" "$information")
last=0
for i in "${!fields[@]}"; do
  [[ -n ${fields[$i]} ]] && last=$i
done
payload=$(printf '%s\n' "${fields[@]:0:$((last + 1))}")
byte_count=$(printf '%s' "$payload" | wc -c | tr -d '[:space:]')
(( byte_count <= 328 )) || fail "payload is $byte_count bytes; maximum supported length is 328 bytes"

printf '%s' "$payload" | qrencode -t PNG -o "$output"
printf 'Wrote %s\n' "$output" >&2
