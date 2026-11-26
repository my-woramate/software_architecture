# คู่มือเจาะลึก Applied Cryptography & GnuPG (Part C: Educational Deep Dive)

> **เป้าหมายของเอกสารฉบับนี้:**  
> จัดทำขึ้นควบคู่กับรายงานผล [`part_c_report.md`](file:///workspaces/software_architecture/security/final_term/part_c_report.md) เพื่ออธิบายเบื้องหลังการทำงานทางคณิตศาสตร์และวิทยาการรหัสลับ (Cryptography) ของ GnuPG, โครงสร้างโปรโตคอล OpenPGP, และเหตุผลที่ข้อกำหนดแต่ละข้อของอาจารย์มีความสำคัญอย่างยิ่งในแง่ของระบบรักษาความปลอดภัยจริง

---

## สารบัญ (Table of Contents)
1. [แก่นแท้ของระบบรหัสลับ: Symmetric, Asymmetric และ Hybrid Encryption](#1-แก่นแท้ของระบบรหัสลับ-hybrid-encryption)
2. [เจาะลึก Modern Elliptic Curve: Ed25519 และ Curve25519](#2-เจาะลึก-modern-elliptic-curve)
3. [ทำไมอาจารย์ถึงสั่ง "Encrypt Only. Do NOT Sign"?](#3-ทำไมอาจารย์ถึงสั่ง-encrypt-only-do-not-sign)
4. [กายวิภาคของ ASCII Armor: Radix-64 และตัวเลขปริศนาท้ายไฟล์](#4-กายวิภาคของ-ascii-armor)
5. [ถอดรหัสโครงสร้าง OpenPGP Packet Architecture (RFC 4880 / RFC 9580)](#5-ถอดรหัสโครงสร้าง-openpgp-packet-architecture)
6. [วิเคราะห์คำสั่ง GPG ทุก Flag อย่างละเอียด](#6-วิเคราะห์คำสั่ง-gpg-ทุก-flag)
7. [สรุปกรอบความคิดด้าน Security สำหรับเตรียมสอบและการทำงาน](#7-สรุปกรอบความคิด-cia--security-triad)

---

## 1. แก่นแท้ของระบบรหัสลับ: Hybrid Encryption

หลายคนมักเข้าใจผิดว่าคำสั่ง:
```bash
gpg --encrypt --recipient "krerk.p@chula.ac.th" file.txt
```
เป็นการนำ Public Key ของอาจารย์มา "บด" หรือคำนวณเข้ารหัสตัวเนื้อหาไฟล์ `file.txt` โดยตรง **ซึ่งในทางปฏิบัติจริงไม่ใช่แบบนั้นเลย!**

### ปัญหาของ Asymmetric Encryption เพียว ๆ
กุญแจสาธารณะ (Asymmetric Cipher เช่น RSA, ElGamal, ECC) มีข้อจำกัดร้ายแรง 2 ประการ:
1. **ความเร็วต่ำมาก (Computational Overhead):** ช้ากว่า Symmetric Cipher (เช่น AES) ถึง 1,000 เท่า
2. **จำกัดขนาดข้อมูล (Payload Size Limit):** ไม่สามารถเข้ารหัสข้อมูลที่มีขนาดใหญ่กว่าขนาดของ Key ได้

### สถาปัตยกรรม Hybrid Cryptography ใน OpenPGP
GnuPG จึงใช้แนวคิด **Hybrid Encryption** เสมอ:

```
[ ข้อมูลต้นฉบับ: file.txt ]
           │
           ▼
[ สุ่ม Symmetric Session Key ขึ้นมาชั่วคราว (เช่น AES-256) ] ──► ใช้ AES-256 เข้ารหัสข้อมูลก้อนใหญ่ (เร็วมาก)
           │                                                              │
           ▼                                                              ▼
[ นำ Session Key ไปเข้ารหัสด้วย Public Key ของอาจารย์ ]         [ ข้อมูลที่เข้ารหัสแล้ว (Ciphertext) ]
           │                                                              │
           └──────────────────────────┬───────────────────────────────────┘
                                      ▼
                        [ ส่งมอบรวมกันใน OpenPGP Message ]
```

1. **GPG สร้าง Session Key สุ่ม:** สุ่มกุญแจสมมาตร (Symmetric Key ขนาด 128 หรือ 256 บิต) ขึ้นมาใช้เพียงครั้งเดียวแล้วทิ้ง (Ephemeral)
2. **เข้ารหัสก้อนข้อมูลใหญ่ด้วย Session Key:** ใช้ Symmetric Algorithm (เช่น AES) ซึ่งทำงานได้เร็วมาก
3. **เข้ารหัสเฉพาะ Session Key ด้วย Public Key ของผู้รับ:** ทำให้ข้อมูลกุญแจมีขนาดเล็กนิดเดียว และมีเฉพาะคนถือ Private Key ของอาจารย์เท่านั้นที่จะเปิดอ่าน Session Key ได้
4. **นำมามัดรวมกัน:** ผู้รับจะใช้ Private Key ปลดล็อก Session Key ก่อน แล้วจึงนำ Session Key นั้นไปถอดรหัสเนื้อหาไฟล์จริงอีกที

---

## 2. เจาะลึก Modern Elliptic Curve

หากสังเกตผลลัพธ์ของคำสั่ง `gpg --fingerprint krerk.p@chula.ac.th` จะพบคู่กุญแจที่น่าสนใจมาก:
```text
pub   ed25519 2025-11-11 [SC]
uid   Krerk Piromsopa (Security class) <krerk.p@chula.ac.th>
sub   cv25519 2025-11-11 [E]
```

### ทำไมถึงมี 2 อัลกอริทึม (`ed25519` และ `cv25519`)?
อาจารย์ใช้เทคโนโลยีการเข้ารหัสแบบ **Elliptic Curve Cryptography (ECC)** ยุคใหม่ ซึ่งแยกฟังก์ชันการทำงานอย่างชัดเจน:

| สัญลักษณ์ | กุญแจ | ประเภท Curve | หน้าที่ตามมาตรฐาน |
| :---: | :---: | :--- | :--- |
| **`[SC]`** | `ed25519` | Twisted Edwards Curve (`Curve25519` ในรูป Edwards) | **Sign** (เซ็นลายเซ็น) และ **Certify** (ออก/รับรอง Subkeys) |
| **`[E]`** | `cv25519` | Montgomery Curve (`Curve25519`) | **Encrypt** (เข้ารหัสผ่านกระบวนการ ECDH - Elliptic Curve Diffie-Hellman) |

### ทำไมระบบสมัยใหม่ถึงทิ้ง RSA แล้วหันมาใช้ Curve25519?
1. **ขนาดกุญแจเล็กกว่ามหาศาล:** กุญแจ ECC ขนาดเพียง 256 บิต ให้ความแข็งแกร่งด้านความปลอดภัยเทียบเท่ากับ RSA ขนาดถึง 3072 บิต!
2. **ป้องกัน Side-Channel Attack:** การคำนวณบน Curve25519 ออกแบบโดย Dan J. Bernstein (DJB) ทำงานแบบ **Constant-time execution** จึงป้องกันการถูกจับเวลา (Timing attack) และ Cache-based attack ได้โดยสมบูรณ์
3. **ประสิทธิภาพสูง:** การคำนวณ Point Multiplication บนเส้นโค้งทำได้เร็วกว่าการทำ Modular Exponentiation ก้อนยักษ์ของ RSA หลายเท่าตัว

---

## 3. ทำไมอาจารย์ถึงสั่ง "Encrypt Only. Do NOT Sign"?

ในชีวิตจริงของการส่งอีเมลด้วย PGP เรามักจะติดนิสัยเลือก *“Sign & Encrypt”* ควบคู่กันไปเสมอ (เพื่อยืนยันว่าฉันเป็นคนส่งจริง และไม่มีใครแอบอ่าน) แต่ในโจทย์นี้ **อาจารย์สั่งห้าม Sign อย่างเด็ดขาด** เพราะเหตุผลด้าน Cryptographic Protocol ดังนี้:

### กระบวนการของการ Sign (Digital Signature)
เมื่อเราสั่ง Sign (`gpg -s` หรือ `--sign`):
1. โปรแกรม GPG ของนิสิตจะสร้าง Hash จาก Plaintext
2. นำ Hash ไปเข้ารหัสด้วย **Private Key ของตัวนิสิตเอง**
3. แปะ Signature Packet (`tag 2`) พ่วงไปกับข้อความที่ส่งให้อาจารย์

### สิ่งที่จะเกิดขึ้นฝั่งอาจารย์ถ้าเราเผลอ Sign:
เมื่ออาจารย์พยายามถอดรหัสไฟล์:
```bash
gpg --decrypt 6632xxxx21.asc
```
ระบบ GPG ของอาจารย์จะฟ้องทันที:
> `gpg: Can't check signature: No public key`  
> `gpg: BAD signature from [Unknown User]`

เนื่องจาก **อาจารย์ไม่ได้มี Public Key ของนิสิตแต่ละคนอยู่ใน Keyring ของท่าน** สคริปต์ตรวจข้อสอบอัตโนมัติที่เช็ค Return Code (`$?`) จะได้รับ Error/Warning ทำให้การประมวลผลล้มเหลวทันที!

> [!IMPORTANT]
> **แก่นความคิด:** การ Sign จะมีประโยชน์ก็ต่อเมื่อ "ผู้รับมี Public Key ที่เชื่อถือได้ของผู้ส่งอยู่แล้ว" (Mutual Public Key Infrastructure) หากผู้รับไม่มี Public Key ของเรา การ Sign จะกลายเป็นขยะข้อมูลที่ทำให้ระบบตรวจจับความผิดพลาด

---

## 4. กายวิภาคของ ASCII Armor

เมื่อเราเปิดไฟล์ `.asc` ด้วย Text Editor เราจะพบรูปแบบดังนี้:
```text
-----BEGIN PGP MESSAGE-----

hF4Da/Y9078zsfMSAQdAyyGB/A2GqouzQUoK4XRkoMStEBD+lEjGnmGUDDNaXh0w
...
Sl7wLT8ZHO/mUezsn7WYwCQFJ6SuEjHmD9duqehPyw==
=An3U
-----END PGP MESSAGE-----
```

### ทำไมต้องแปลงเป็น ASCII Armor (Radix-64)?
ไฟล์ที่เข้ารหัสจริง ๆ มีโครงสร้างเป็นข้อมูลฐานสอง (Binary Bytes 8 บิต) ซึ่งอาจประกอบไปด้วยไบต์พิเศษ เช่น `0x00` (Null Byte), `0x0A` (LF), `0x0D` (CR), หรืออักขระควบคุม (Control Characters)

หากเรานำ Binary Bytes เหล่านี้ไป:
- แปะใน Web Form
- ส่งผ่าน Email Gateways ยุคเก่า (7-bit ASCII transport)
- เปิดข้ามระบบปฏิบัติการที่มีการแปลงบรรทัด (Windows CRLF vs Linux LF)

ไบต์จะถูกบิดเบือน เสียรูป และทำให้ถอดรหัสไม่ได้ทันที! **ASCII Armor** คือการนำไบนารีมา Encode ด้วย Base64 ทำให้อยู่ในรูปตัวอักษร A-Z, a-z, 0-9, `+`, `/` ซึ่งปลอดภัยต่อการส่งผ่านทุกตัวกลางบนโลกอินเทอร์เน็ต

### ตัวเลขปริศนาท้ายไฟล์คืออะไร? (`=An3U`)
หลายคนอาจนึกว่าเป็นส่วนหนึ่งของ Base64 แต่สังเกตดูจะพบเครื่องหมาย `=` นำหน้าตัวอักษร 4 ตัวเสมอ:
* ค่านี้คือ **CRC-24 (Cyclic Redundancy Check 24-bit)**
* มันถูกคำนวณมาจากข้อมูล Binary ทั้งหมดก่อนแปลงเป็น Armor
* ทำหน้าที่เป็น **Checksum ชั้นนอกสุด** หากตัวอักษรตัวใดตัวหนึ่งในก้อน Base64 พิมพ์ตกหรือขาดหายไปตอน Copy-Paste โปรแกรม GPG จะตรวจพบความเสียหายได้ทันทีตั้งแต่ก่อนจะเริ่มถอดรหัส!

---

## 5. ถอดรหัสโครงสร้าง OpenPGP Packet Architecture

เมื่อเราใช้คำสั่ง `gpg --list-packets` ตรวจสอบไฟล์ `.asc`:
```text
# off=0 ctb=84 tag=1 hlen=2 plen=94
:pubkey enc packet: version 3, algo 18, keyid 6BF63DD3BF33B1F3
# off=96 ctb=d2 tag=18 hlen=2 plen=125 new-ctb
:encrypted data packet:
	length: 125
	mdc_method: 2
```

มาตรฐาน OpenPGP (RFC 4880) ออกแบบข้อมูลเป็นชั้น ๆ เรียกว่า **Packets**:

### 1. `tag=1` (Public-Key Encrypted Session Key Packet)
* คือ "ซองจดหมายชั้นใน" ที่บรรจุกุญแจสมมาตร (Session Key)
* ระบุ `keyid 6BF63DD3BF33B1F3` (เป็น Subkey cv25519 ของ อ.เกริก)
* `algo 18` หมายถึง ECDH (Elliptic Curve Diffie-Hellman)

### 2. `tag=18` (Symmetrically Encrypted and Integrity Protected Data Packet)
* บรรจุเนื้อหาไฟล์ของจริง (`COMPUTER SECURITY...`) ที่ถูกเข้ารหัสด้วย Symmetric Cipher
* มีฟิลด์สำคัญคือ **`mdc_method: 2` (Modification Detection Code)**
  * ในอดีต OpenPGP เคยมีปัญหาถูกโจมตีด้วยเทคนิค *Chosen-Ciphertext Attack (Efail attack)* ซึ่งแฮกเกอร์สามารถแอบสลับหรือพลิกบิตใน Ciphertext ได้โดยที่ตัวโปรแกรมไม่รู้
  * มาตรฐานจึงเพิ่ม MDC ซึ่งเป็นการแปะ SHA-1 Hash ของ Plaintext ไว้ด้านในของก้อนข้อมูลที่เข้ารหัส เพื่อการันตี **Data Integrity** ว่าข้อความไม่ถูกดัดแปลงแม้แต่บิตเดียว

---

## 6. วิเคราะห์คำสั่ง GPG ทุก Flag

```bash
gpg --batch --yes --trust-model always \
    --armor \
    --encrypt \
    --recipient "krerk.p@chula.ac.th" \
    --output "student_id.asc" \
    plain.txt
```

| Flag / Option | ความหมายเชิงลึกทางเทคนิค |
| :--- | :--- |
| `--armor` (`-a`) | สร้างผลลัพธ์เป็น ASCII text (RFC 4880 Radix-64) มี Header/Footer ชัดเจน |
| `--encrypt` (`-e`) | ระบุเป้าหมายการทำงานว่าเป็นการเข้ารหัสข้อมูล (Confidentiality) |
| `--recipient` (`-r`) | ระบุเจ้าของ Public Key ที่เราต้องการส่งให้ (ค้นหาตาม Key ID หรือ Email ใน Keyring) |
| `--trust-model always` | **สำคัญมาก:** ปกติ GPG จะมีระบบ "Web of Trust" ถ้าเราไม่เคยกดเซ็นรับรอง (Sign Key) ให้กุญแจของอาจารย์ GPG จะหยุดถามว่า *"คุณแน่ใจหรือไม่ว่ากุญแจนี้เป็นของตัวจริง?"* ธงนี้จะสั่งให้ข้ามการถามและเชื่อเหนือกุญแจทันที เหมาะกับงาน Automation Script |
| `--batch` | ปิดระบบ Interactive TTY ทั้งหมด (ไม่ให้เด้ง UI ถามคำถาม) |
| `--yes` | อนุญาตให้เขียนทับไฟล์เก่า (Overwrite) ได้ทันทีหากไฟล์ชื่อซ้ำ |
| `--output` (`-o`) | ระบุพาธและชื่อไฟล์ผลลัพธ์ปลายทาง |

---

## 7. สรุปกรอบความคิด CIA & Security Triad สำหรับนำไปใช้จริง

| มิติความมั่นคงปลอดภัย | สิ่งที่ Part C นำมาประยุกต์ใช้ |
| :--- | :--- |
| **Confidentiality (การรักษาความลับ)** | บรรลุผลสำเร็จโดย **Asymmetric Hybrid Encryption** (มีเฉพาะเจ้าของ Private Key คืออาจารย์เท่านั้นที่ถอดรหัสดูชื่อและรหัสนิสิตได้) |
| **Integrity (ความถูกต้องสมบูรณ์ของข้อมูล)** | บรรลุผลสำเร็จโดย **MDC (Modification Detection Code)** ภายใน OpenPGP Packet และ CRC-24 ใน ASCII Armor |
| **Authentication (การพิสูจน์ตัวตน)** | ในบริบทนี้โจทย์ไม่ได้ให้ Sign จึงไม่ได้ใช้กุญแจพิสูจน์ตัวตน แต่ใช้ระบบ Access Control ของ classDeeDee ในการระบุตัวผู้ส่งไฟล์ |
