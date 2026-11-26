# Computer Security — Term Project

> **Course:** Computer Security  
> **Instructor:** Krerk Piromsopa, Ph.D.  
> **Department:** Department of Computer Engineering, Chulalongkorn University  
> **Updated:** October 26, 2026  
> **Due Date:** November 28, 2026  
> **Source URL:** [http://mango.cp.eng.chula.ac.th/](http://mango.cp.eng.chula.ac.th/) (หรือ `http://161.200.93.76/`)  
> *(หมายเหตุ: เข้าถึงได้เฉพาะเครือข่ายภายในมหาวิทยาลัย / Campus Network เท่านั้น: `161.200.0.0/16` หรือ `10.0.0.0/8`)*

---

## 📋 ภาพรวมโครงการ (Project Overview)

โครงการนี้แบ่งออกเป็น 3 ส่วนหลัก (น้ำหนักคะแนนรวม 100%):

| Part | Theme | Skill | Weight | Description |
| :---: | :--- | :--- | :---: | :--- |
| **A** | Fix a vulnerable application (DVWA) | Defensive / secure coding | **60%** | หาช่องโหว่และแก้ไขโค้ดให้ปลอดภัยบน DVWA |
| **B** | Attack a vulnerable application (CTF) | Offensive / exploitation | **20%** | โจมตีระบบทดสอบและชิง Flag (CTF) บนเซิร์ฟเวอร์ Mango |
| **C** | Encrypt a file with GnuPG | Applied cryptography | **20%** | เข้ารหัสไฟล์ข้อมูลนักศึกษาด้วย GnuPG (Public Key ของอาจารย์) |

---

## ⚠️ กฎและข้อบังคับ (Rules of Engagement)
- เครื่องเซิร์ฟเวอร์ทุกเครื่องในโปรเจกต์นี้ถูกจัดทำขึ้นโดยมีช่องโหว่โดยเจตนาเพื่อการศึกษาในรายวิชานี้เท่านั้น
- โจมตีได้เฉพาะโฮสต์ที่ระบุไว้ในคำสั่งนี้เท่านั้น
- การทำ Part B (CTF) ต้องทำผ่าน **Campus Network เท่านั้น** (หากต่อนอกเครือข่ายจะติด `403 Forbidden`)
- ห้ามนำเทคนิคเหล่านี้ไปใช้กับระบบอื่นที่ไม่ได้รับอนุญาตเป็นลายลักษณ์อักษรโดยเด็ดขาด

---

## 🛡️ Part A — Secure Coding: Fix the Vulnerable Application (60%)

เป้าหมายคือการเรียนรู้พื้นฐานความมั่นคงปลอดภัยของเว็บแอปพลิเคชัน (Secure Coding) ผ่านการ **ค้นหาและแก้ไขโค้ด (Fix)** แอปพลิเคชันที่มีช่องโหว่

- **Repository DVWA:** [https://github.com/digininja/DVWA](https://github.com/digininja/DVWA)
- **โจทย์:** ค้นหาช่องโหว่/ภัยคุกคามใน DVWA อย่างน้อย **8 จุด** (ทำเพิ่มเป็นคะแนนพิเศษได้สูงสุด **12 จุด**)

### สิ่งที่ต้องทำสำหรับแต่ละช่องโหว่:
1. **Document it (บันทึกข้อมูลช่องโหว่):**
   - URL endpoint
   - HTTP Method (เช่น GET, POST)
   - รายละเอียดคำอธิบายของช่องโหว่หรือภัยคุกคามนั้น
2. **Score the risk (ประเมินระดับความเสี่ยงตามแนวทาง OWASP Top 10):**
   - ประเมิน 4 ปัจจัย:
     1. **Exploitability** (ความง่ายในการโจมตี)
     2. **Weakness Prevalence** (ความแพร่หลายของช่องโหว่)
     3. **Weakness Detectability** (ความง่ายในการตรวจพบ)
     4. **Technical Impact** (ผลกระทบทางเทคนิค)
   - ให้คะแนนแต่ละปัจจัย: `1 (Low)` / `2 (Medium)` / `3 (High)`
   - คำนวณ Risk Score จากค่าเฉลี่ยของทั้ง 4 ปัจจัย พร้อมอธิบายเหตุผลสั้น ๆ
3. **Fix or mitigate it (การแก้ไขหรือบรรเทาผลกระทบ):**
   - แสดงตัวอย่างการแก้ไขโค้ดจริง (Concrete code fix) และอธิบายหลักการทำงานให้ชัดเจน
   - หากเป็นภัยคุกคามที่ไม่สามารถแก้ที่โค้ดได้โดยตรง ให้เสนอแนวทางการบรรเทา (Mitigation methodology)

> **💡 คำแนะนำ (Tip):** DVWA มีระดับความปลอดภัยให้ปรับ (*Low → Medium → High → Impossible*) โดยระดับ **Impossible** คือตัวอย่างโค้ดที่ปลอดภัย (Secure reference implementation) สามารถศึกษาแนวทางได้ แต่รายงานต้องอธิบายหลักการและเหตุผลด้วยตนเอง ห้ามแค่คัดลอกโค้ดมาแปะ

### เกณฑ์การให้คะแนน (Grading)
- ตรวจแบบ **Peer-review โดยเพื่อนร่วมชั้น 3 คน แล้วนำคะแนนมาเฉลี่ยกัน**
- แต่ละช่องโหว่มีคะแนนเต็ม **5 คะแนน**:
  - รายละเอียด (URL endpoint, method, description): **2 คะแนน**
  - Risk score (4 OWASP factors): **1 คะแนน**
  - Fix / mitigation method: **2 คะแนน**
- ต้องทำอย่างน้อย **8 ช่องโหว่** (40 คะแนน) ส่วนที่เกินจาก 8 จนถึง 12 ช่องโหว่จะเป็น **คะแนนโบนัส** (สูงสุด 60 คะแนน)

---

## 🚩 Part B — Capture the Flag: Break the Application (20%)

ทดสอบการเจาะระบบ (Offensive security) บนเว็บเซิร์ฟเวอร์ทดสอบของวิชา

- **Target URL:** `http://mango.cp.eng.chula.ac.th/` หรือ `http://161.200.93.76/`
- **Network Requirement:** เข้าได้เฉพาะผ่าน Campus network (`161.200.0.0/16` หรือ `10.0.0.0/8`)
- **กำหนดส่ง (Deadline):** 28 พฤศจิกายน 2026

### ตารางสรุป Challenges และคะแนน:

| # | Vulnerability Class (OWASP) | Flag Format | คะแนน (Pts) |
| :-: | :--- | :---: | :-: |
| **1** | Path traversal → CGI execution (CVE-2021-41773) | log evidence ใน `/register.txt` | 5 |
| **2** | SQL injection (A03) | `SQLI{...}` | 5 |
| **3a** | Broken access control (A01) | `BAC{...}` | 4 |
| **3b** | Stored XSS (A03) | `XSS{...}` | 6 |

> **⚠️ ข้อสำคัญ:** Flag ของข้อ 2 และ 3a จะเป็น **Per-Student Flag** (ผูกกับรหัสนิสิตเฉพาะบุคคล) นำของเพื่อนมาส่งไม่ได้

### รายละเอียดแต่ละ Challenge (จาก `/part-b.html`):

#### บริบทของระบบ (Scenario)
เซิร์ฟเวอร์นี้จำลองระบบ **Student Registration Portal** ซึ่งประกอบไปด้วยหน้าสาธารณะ และเครื่องมือสำหรับเจ้าหน้าที่ (Staff tools):
- โปรแกรมบันทึกการลงทะเบียนลง Log
- บริการตรวจสอบข้อมูลการลงทะเบียน (Lookup service)
- แดชบอร์ดของผู้ดูแลระบบ (Internal admin dashboard) ที่ผู้ดูแลจะเข้ามาเปิดดูข้อมูลเป็นระยะ

---

#### Challenge 1 — Get on the list (5 คะแนน)
- **โจทย์:** โปรแกรมที่ใช้เขียน log การลงทะเบียนไม่มี URL ที่เรียกตรงๆ ได้ ให้หาวิธีสั่งให้เซิร์ฟเวอร์รันโปรแกรมนั้น และบันทึกข้อมูลที่มี **รหัสนิสิตของคุณเอง** เข้าไปใน log
- **ช่องโหว่:** Path traversal → CGI execution (CVE-2021-41773 ใน Apache 2.4.49)
- **หลักฐานที่ส่ง:** รหัสนิสิตของคุณปรากฏอยู่ในหน้า `http://mango.cp.eng.chula.ac.th/register.txt`

---

#### Challenge 2 — Make it talk (5 คะแนน)
- **โจทย์:** บริการค้นหาข้อมูลนักศึกษาทำงานผ่านการคิวรีฐานข้อมูล ให้โจมตีเพื่อให้ระบบส่งข้อมูลความลับที่ไม่ควรเปิดเผยออกมา
- **Target URL:** `/cgi-bin/search.sh` (รับพารามิเตอร์ `id`)
- **วิธีรับ Flag:**
  1. ดึง **Unlock token** ออกมาจากฐานข้อมูลด้วยเทคนิค SQL Injection
  2. นำ token ไปแลก Flag ส่วนตัวของคุณที่ URL:  
     `/cgi-bin/search.sh?sid=<your student id>&claim=<unlock token>`
  3. ระบบจะบันทึกผลและคืนค่า Flag ในรูปแบบ `SQLI{...}`

---

#### Challenge 3 — Become staff, then reach them (10 คะแนน)
- **(a) Broken Access Control (4 คะแนน):**
  - เข้าหน้า Admin Dashboard โดย **ไม่ต้องใช้รหัสผ่าน (Credentials)**
  - **Target:** `/cgi-bin/admin.sh`
  - เมื่อเข้าได้แล้ว ให้ใส่พารามิเตอร์ `?sid=<your student id>` เพื่อบันทึกการเข้าถึงและรับ Flag: `BAC{...}`
- **(b) Stored XSS (6 คะแนน):**
  - เนื่องจาก Administrator จะเข้ามาตรวจดูรายการลงทะเบียนในหน้า Dashboard เป็นระยะ
  - ให้ทำการฝังโค้ด (Stored XSS) เพื่อให้โค้ดทำงานใน Browser ของ Admin เมื่อ Admin เข้ามาดู
  - ขโมยข้อมูลลับที่เห็นได้เฉพาะ Admin ออกมา (เช่น Cookie/Secret)
  - **Data Collector:** ส่งข้อมูลที่ขโมยมาได้ไปที่ `/cgi-bin/collect.sh` พร้อมระบุ `who=<your student ID>`  
    เช่น: `/cgi-bin/collect.sh?who=6632134521&c=...`  
    *(สามารถเข้าไปตรวจสอบข้อมูลที่เก็บได้โดยเข้า `/cgi-bin/collect.sh` โดยไม่ใส่พารามิเตอร์)*
  - Flag ที่ได้รับ: `XSS{...}`

### สิ่งที่ต้องส่งใน Part B (Deliverable):
- ส่งรายงานฉบับย่อ (Short report) สำหรับแต่ละ Challenge ประกอบด้วย:
  1. การทำ Reconnaissance (การสำรวจระบบ)
  2. ช่องโหว่ที่พบ (ระบุชื่อ) และอธิบายว่าทำไมถึงโจมตีได้
  3. Request / Payload จริงที่ใช้
  4. ผลลัพธ์หรือ Flag ที่ได้รับ
  5. ข้อเสนอแนะในการแก้ไข/ป้องกัน (Remediation) ในมุมมองของผู้ดูแลระบบ
- ส่ง Flags ผ่านระบบ CTF / classDeeDee

---

## 🔐 Part C — Encrypt a File with GnuPG (20%)

ใช้ **GnuPG (GPG)** ในการเข้ารหัสไฟล์ข้อความด้วย **Public Key ของผู้สอน (Dr. Krerk Piromsopa)**

### ข้อกำหนดเนื้อหาไฟล์ (Template):
ต้องใช้ข้อความตามรูปแบบนี้เป๊ะ ๆ โดยแก้ไข ID และ NAME เป็นของตนเอง (ห้ามมีบรรทัดคั่นอื่น):
```text
COMPUTER SECURITY
ID: 4123456789
NAME: GOOD STUDENT
```

### ข้อกำหนดการเข้ารหัส (Requirements):
1. **Encrypt only. Do NOT sign** (เข้ารหัสอย่างเดียว **ห้าม Sign** เพราะผู้สอนไม่มี Public Key ของคุณ)
2. ผลลัพธ์ต้องเป็นรูปแบบ **ASCII-armored** เท่านั้น (`.asc` หรือ text armored)
3. ไฟล์ที่ได้ต้องสามารถถอดรหัส/อ่านได้ด้วยคำสั่ง `gpg` และคำสั่ง `grep` ของ *NIX ได้โดยตรง
4. **ห้าม** แนบไฟล์ลงใน PDF หรือฝังใน Word — ให้อัปโหลด Raw Armored Text ไฟล์ขึ้นระบบ **classDeeDee**

### ขั้นตอนการทำ (Steps):
1. Import Public Key ของอาจารย์เข้า GnuPG Keyring
2. สร้างไฟล์ข้อความตาม Template ด้านบน
3. ทำการ Encrypt ด้วย GPG แบบ ASCII-armored (`-a` หรือ `--armor`) ส่งถึง Public Key อาจารย์ โดยไม่ Sign
4. ตรวจสอบไฟล์ผลลัพธ์ (ต้องขึ้นต้นด้วย `-----BEGIN PGP MESSAGE-----`) และทดสอบว่า grep ได้
5. อัปโหลดไฟล์ขึ้นระบบ **classDeeDee**

---

### Public Key ของผู้สอน (Instructor's Public Key)

- **User ID:** `Krerk Piromsopa (Security class) <krerk.p@chula.ac.th>`
- **Fingerprint:** `2EDC FD8C CAB4 C80C 7A6A  C933 5D79 9F73 4EFC 0488`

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
