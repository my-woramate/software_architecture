#!/usr/bin/env bash
set -euo pipefail

# Script to generate encrypted Part C submission for Computer Security
# Instructor: Krerk Piromsopa, Ph.D.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PUBKEY_FILE="${SCRIPT_DIR}/krerk_pubkey.asc"

if [ $# -lt 2 ]; then
    echo "Usage: $0 <STUDENT_ID> <FULL_NAME_ENGLISH>"
    echo "Example: $0 6632123421 \"SOMCHAI JAIDEE\""
    echo ""
    read -rp "Enter Student ID (e.g. 6632123421): " STUDENT_ID
    read -rp "Enter Student Full Name (in English, e.g. SOMCHAI JAIDEE): " STUDENT_NAME
else
    STUDENT_ID="$1"
    STUDENT_NAME="$2"
fi

if [ -z "$STUDENT_ID" ] || [ -z "$STUDENT_NAME" ]; then
    echo "[!] Error: Student ID and Student Name cannot be empty."
    exit 1
fi

PLAIN_FILE="${SCRIPT_DIR}/${STUDENT_ID}_plain.txt"
ENC_FILE="${SCRIPT_DIR}/${STUDENT_ID}.asc"

echo "[*] Step 1: Importing Instructor's Public Key..."
gpg --import "${PUBKEY_FILE}"

echo "[*] Step 2: Creating formatted plaintext file..."
# Strict formatting: exactly 3 lines, no extraneous lines or trailing blank lines
cat << EOF > "${PLAIN_FILE}"
COMPUTER SECURITY
ID: ${STUDENT_ID}
NAME: ${STUDENT_NAME}
EOF

echo "--- Plaintext Preview ---"
cat "${PLAIN_FILE}"
echo "-------------------------"

echo "[*] Step 3: Encrypting with GnuPG (Armor mode, Encrypt only, No signature)..."
gpg --batch --yes --trust-model always \
    --armor \
    --encrypt \
    --recipient "krerk.p@chula.ac.th" \
    --output "${ENC_FILE}" \
    "${PLAIN_FILE}"

echo "[+] Successfully generated: ${ENC_FILE}"

echo "[*] Step 4: Verification checks..."
echo " - Grep check (Header):"
grep "BEGIN PGP MESSAGE" "${ENC_FILE}" || (echo "[!] Grep failed!" && exit 1)

echo " - Grep check (Footer):"
grep "END PGP MESSAGE" "${ENC_FILE}" || (echo "[!] Grep failed!" && exit 1)

echo " - Packet structure check (Ensuring NO signature packet):"
gpg --list-packets "${ENC_FILE}" 2>&1 | grep -E "tag 1|tag 18|pubkey enc packet|encrypted data packet"

echo ""
echo "=========================================================="
echo " [SUCCESS] File ready for submission to classDeeDee:"
echo " ${ENC_FILE}"
echo "=========================================================="
