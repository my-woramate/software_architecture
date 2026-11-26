# Computer Security — Term Project (Part C)
## Applied Cryptography: Secure Identification via GnuPG Asymmetric Encryption

> **Course:** Computer Security  
> **Instructor:** Krerk Piromsopa, Ph.D.  
> **Department:** Department of Computer Engineering, Chulalongkorn University  
> **Topic:** Public-Key Cryptography, OpenPGP Standards, and ASCII-Armored Data Delivery  
> **Weight:** 20%  
> **Due Date:** November 28, 2026  

---

## 📋 1. ภาพรวมและข้อกำหนดของโครงการ (Project Overview & Requirements)

ในส่วน **Part C** มีเป้าหมายเพื่อฝึกฝนและประเมินทักษะด้าน **Applied Cryptography** โดยการใช้งานเครื่องมือเข้ารหัสระดับมาตรฐานสากล **GnuPG (GNU Privacy Guard)** ในการปกป้องความลับของข้อมูลระบุตัวตนนายทะเบียนนิสิต (Student Credentials) ส่งตรงถึงผู้สอนอย่างปลอดภัย

### ข้อกำหนดบังคับตามโจทย์ (Strict Constraints):
1. **Encrypt only. Do NOT sign (เข้ารหัสอย่างเดียว ห้ามเซ็นลายเซ็นดิจิทัล):**
   - ผู้สอนไม่มี Public Key ของนิสิต หากมีการ Sign จะทำให้ผู้รับไม่สามารถ Verify Signature ได้ หรือเกิด Warning ในระบบอัตโนมัติ
2. **ASCII-Armored Format Only (`.asc`):**
   - ข้อความที่เข้ารหัสต้องอยู่ในรูป Text Base64/Radix-64 ที่มี Header `-----BEGIN PGP MESSAGE-----` และ Footer `-----END PGP MESSAGE-----`
3. **Parseable by GPG and UNIX `grep`:**
   - ไฟล์ผลลัพธ์ต้องสามารถตรวจสอบและกรองด้วยคำสั่ง `grep` บนระบบปฏิบัติการแบบ *NIX ได้โดยตรง
4. **Raw Armored Text Submission:**
   - **ห้าม** แนบไฟล์ลงในเอกสาร PDF หรือฝังใน Word — ให้อัปโหลดไฟล์ Raw Armored Text (`.asc`) ขึ้นระบบ **classDeeDee** โดยตรง
5. **Strict Template Formatting:**
   - ข้อมูล Plaintext ต้องตรงตามรูปแบบด้านล่างเป๊ะ ๆ โดยไม่มีบรรทัดคั่นอื่น:
     ```text
     COMPUTER SECURITY
     ID: <STUDENT_ID>
     NAME: <STUDENT_NAME>
     ```

---

## 🔑 2. ข้อมูล Public Key ของผู้สอน (Recipient Public Key)

* **Key UID:** `Krerk Piromsopa (Security class) <krerk.p@chula.ac.th>`
* **Primary Key:** `ed25519` (Signing & Certification)
* **Subkey:** `cv25519` (Encryption)
* **Fingerprint:** `2EDC FD8C CAB4 C80C 7A6A  C933 5D79 9F73 4EFC 0488`
* **Raw Public Key Block:**
  ```text
  -----BEGIN PGP PUBLIC KEY BLOCK-----

  mDMEaRLM7BYJKwYBBAHaRw8BAQdA2LoNsBzMecVOmu7tXed+TM3qzmlFrxzh+s1a
  K8UhdtG0NktyZXJrIFBpcm9tc29wYSAoU2VjdXJpdHkgY2xhc3MpIDxrcmVyay5w
  QGNodWxhLmFjLnRoPoiWBBMWCgA+FiEELtz9jMq0yAx6askzXXmfc078BIgFAmkS
  zOwCGwMFCQHhM4AFCwkIBwIGFQoJCAsCBBYCAwECHgECF4AACgkQXXmfc078BIg4
  fQEA9lbj4iVvZnz2Q3U7s/tYD+dA3GBJRaCYG8eC3hx+iE8A/35e7yVZHYUnzLOQ
  fqU7Pb0gZ7r3U1PN+U3fJzQ5/lEDuDgEaRLM7BIKKwYBBAGXVQEFAQEHQI8gmkQi
  /stJ7VvSkQk/acMaQolkkanLkrQxHkWhui9CAwEIB4h+BBgWCgAmFiEELtz9jMq0
  yAx6askzXXmfc078BIgFAmkSzOwCGwwFCQHhM4AACgkQXXmfc078BIjObgEA9Zyj
  j5UUTk+GNrZSRC6hh5fmo4f1VNU8TFTFs96y8UIBAI4AuNqUOhQRFo/yWAZyE1+j
  lrFQt0/krmWlgfCf9nsJ
  =FQ3j
  -----END PGP PUBLIC KEY BLOCK-----
  ```

---

## 🛠️ 3. ขั้นตอนการปฏิบัติการจริงและการตรวจสอบ (Execution & Verification)

### ขั้นตอนที่ 1: การนำเข้าและตรวจสอบ Public Key (Key Import & Fingerprint Check)
บันทึก Public Key ลงไฟล์ `krerk_pubkey.asc` แล้วนำเข้าสู่ GPG Keyring:
```bash
gpg --import krerk_pubkey.asc
```
**ผลลัพธ์ใน Terminal:**
```text
gpg: directory '/home/codespace/.gnupg' created
gpg: keybox '/home/codespace/.gnupg/pubring.kbx' created
gpg: /home/codespace/.gnupg/trustdb.gpg: trustdb created
gpg: key 5D799F734EFC0488: public key "Krerk Piromsopa (Security class) <krerk.p@chula.ac.th>" imported
gpg: Total number processed: 1
gpg:               imported: 1
```

ตรวจสอบความถูกต้องของ Fingerprint:
```bash
gpg --fingerprint krerk.p@chula.ac.th
```
**ผลลัพธ์ใน Terminal:**
```text
pub   ed25519 2025-11-11 [SC] [expires: 2026-11-11]
      2EDC FD8C CAB4 C80C 7A6A  C933 5D79 9F73 4EFC 0488
uid           [ unknown] Krerk Piromsopa (Security class) <krerk.p@chula.ac.th>
sub   cv25519 2025-11-11 [E] [expires: 2026-11-11]
```
> [!NOTE]
> ค่า Fingerprint ตรงกับที่อาจารย์ประกาศไว้แบบ 100% ทุกตัวอักษร: `2EDC FD8C CAB4 C80C 7A6A  C933 5D79 9F73 4EFC 0488`

---

### ขั้นตอนที่ 2: การสร้างไฟล์ข้อความ Plaintext ตามแบบฟอร์มกำหนด
สร้างไฟล์ข้อความชื่อ `<STUDENT_ID>_plain.txt` โดยจัดรูปแบบให้มี 3 บรรทัดพอดี ไม่มีบรรทัดว่างส่วนเกิน:
```bash
cat << 'EOF' > input_plain.txt
COMPUTER SECURITY
ID: <STUDENT_ID>
NAME: <STUDENT_NAME>
EOF
```

---

### ขั้นตอนที่ 3: การเข้ารหัสด้วย GnuPG (ASCII-Armored, Encrypt Only)
ทำการเข้ารหัสข้อมูลโดยส่งถึง Public Key ของอาจารย์:
```bash
gpg --batch --yes --trust-model always \
    --armor \
    --encrypt \
    --recipient "krerk.p@chula.ac.th" \
    --output "<STUDENT_ID>.asc" \
    input_plain.txt
```

**ความหมายของแต่ละพารามิเตอร์:**
* `--armor` (หรือ `-a`): สั่งให้แปลงไบนารีที่เข้ารหัสแล้วเป็น **Radix-64 / ASCII-Armored**
* `--encrypt` (หรือ `-e`): สั่งเข้ารหัสข้อมูล (Encryption)
* `--recipient "krerk.p@chula.ac.th"` (หรือ `-r`): ระบุผู้รับเป็นกุญแจของ อ.เกริก
* `--trust-model always`: สั่งไม่ให้ GPG หยุดถามการยืนยัน Trust DB กรณีที่เป็นกุญแจที่ไม่เคยมี Sign รับรองใน Local Keyring
* **(สำคัญ)** ไม่มีการใส่พารามิเตอร์ `--sign` (หรือ `-s`) เพื่อให้เป็นไปตามเงื่อนไข *“Encrypt only. Do NOT sign”*

---

### ขั้นตอนที่ 4: การตรวจสอบผลลัพธ์ตามเกณฑ์การตรวจข้อสอบ

#### 1) การทดสอบด้วยคำสั่ง UNIX `grep`
ผู้สอนระบุว่าระบบตรวจต้องสามารถ `grep` อ่านค่า Header และ Footer ได้โดยตรง:
```bash
grep "BEGIN PGP MESSAGE" <STUDENT_ID>.asc
grep "END PGP MESSAGE" <STUDENT_ID>.asc
```
**ผลลัพธ์:**
```text
-----BEGIN PGP MESSAGE-----
-----END PGP MESSAGE-----
```
*(ผ่านการทดสอบคำสั่ง grep สมบูรณ์)*

#### 2) การตรวจสอบโครงสร้าง OpenPGP Packet (`gpg --list-packets`)
คำสั่งนี้ใช้พิสูจน์โครงสร้างไส้ในของไฟล์ที่เข้ารหัสว่าถูกต้องตามมาตรฐาน OpenPGP (RFC 4880 / RFC 9580) หรือไม่:
```bash
gpg --list-packets <STUDENT_ID>.asc
```
**ผลลัพธ์ที่ได้จากการตรวจสอบ:**
```text
gpg: encrypted with cv25519 key, ID 6BF63DD3BF33B1F3, created 2025-11-11
      "Krerk Piromsopa (Security class) <krerk.p@chula.ac.th>"
# off=0 ctb=84 tag=1 hlen=2 plen=94
:pubkey enc packet: version 3, algo 18, keyid 6BF63DD3BF33B1F3
	data: [263 bits]
	data: [392 bits]
# off=96 ctb=d2 tag=18 hlen=2 plen=125 new-ctb
:encrypted data packet:
	length: 125
	mdc_method: 2
```

**บทวิเคราะห์โครงสร้าง Packet:**
1. **`tag=1` (`pubkey enc packet`):** เป็น Packet กุญแจสาธารณะระบุ `algo 18` (Curve25519 / ECDH) และ `keyid 6BF63DD3BF33B1F3` ซึ่งตรงกับ Subkey สำหรับ Encryption ของอาจารย์
2. **`tag=18` (`encrypted data packet` with MDC):** ข้อมูลจริงถูกเข้ารหัสด้วย Symmetric Cipher พร้อม Modification Detection Code (MDC) เพื่อป้องกันการโจมตีประเภท Bit-flipping
3. **ไม่มี `tag=2` (Signature Packet) หรือ `tag=4` (One-Pass Signature Packet):** ยืนยันว่าไม่มีการใส่ลายเซ็นดิจิทัลใด ๆ ปนไปในไฟล์ ตรงตามข้อกำหนด "Encrypt only. Do NOT sign" 100%

---

## 🤖 4. สคริปต์ช่วยสร้างไฟล์อัตโนมัติ (Automation Tool)

ในไดเรกทอรี `part_c/` ได้มีการสร้างสคริปต์ [`generate_part_c.sh`](file:///workspaces/software_architecture/security/final_term/part_c/generate_part_c.sh) ไว้ให้เรียบร้อยแล้ว นิสิตสามารถรันคำสั่งเพียงบรรทัดเดียว:

```bash
/workspaces/software_architecture/security/final_term/part_c/generate_part_c.sh <รหัสนิสิต> "<ชื่อ-นามสกุลภาษาอังกฤษ>"
```

**ตัวอย่างการรันจริง:**
```bash
/workspaces/software_architecture/security/final_term/part_c/generate_part_c.sh 6632000021 "SOMCHAI JAIDEE"
```
สคริปต์จะทำการ:
1. นำเข้ากุญแจของอาจารย์โดยอัตโนมัติ
2. จัดฟอร์แมต Plaintext ให้ถูกหลักโดยไม่มีบรรทัดเว้นวรรคแปลกปลอม
3. เข้ารหัสเป็นไฟล์ `<รหัสนิสิต>.asc`
4. รัน `grep` และ `gpg --list-packets` ตรวจสอบความถูกต้องให้ทันที

---

## 📦 5. Checklist สิ่งที่ต้องส่งบน classDeeDee

| รายการตรวจสอบ | สถานะ | รายละเอียด |
| :--- | :---: | :--- |
| **ชื่อไฟล์ที่ส่ง** | ✅ | ตั้งชื่อตามรหัสนิสิต เช่น `6632xxxx21.asc` |
| **ชนิดของไฟล์** | ✅ | Raw ASCII-armored text file (ห้ามฝังใน Word หรือ PDF) |
| **เนื้อหาก่อนเข้ารหัส** | ✅ | มี 3 บรรทัด: `COMPUTER SECURITY`, `ID: ...`, `NAME: ...` |
| **ผู้รับ (Recipient)** | ✅ | `Krerk Piromsopa (Security class) <krerk.p@chula.ac.th>` |
| **เงื่อนไข No Sign** | ✅ | Encrypt only ปราศจาก Signature Packet |
| **ความเข้ากันได้** | ✅ | ตรวจสอบผ่านคำสั่ง `grep` และ `gpg` เรียบร้อย |
