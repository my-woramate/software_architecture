# คู่มือเจาะลึก Offensive Web Security & CTF (Part B: Educational Deep Dive)

> **เป้าหมายของเอกสารฉบับนี้:**  
> จัดทำขึ้นควบคู่กับรายงานผล [`part_b_report.md`](file:///workspaces/software_architecture/security/final_term/part_b_report.md) เพื่ออธิบายทฤษฎี หลักการทำงานทางเทคนิคเบื้องลึก และกลไกของช่องโหว่ความมั่นคงปลอดภัยบนเว็บแอปพลิเคชันทั้ง 3 ข้อของระบบจำลอง Mango Server (`161.200.93.76`) พร้อมแนวคิดการออกแบบสถาปัตยกรรมที่ปลอดภัยในระดับ Production

---

## สารบัญ (Table of Contents)
1. [ภาพรวมสถาปัตยกรรมของเป้าหมาย (The Mango Server Architecture)](#1-ภาพรวมสถาปัตยกรรมของเป้าหมาย)
2. [Challenge 1: วิพากษ์ช่องโหว่ระดับโลก Apache 2.4.49 (CVE-2021-41773)](#2-challenge-1-apache-path-traversal--rce-cve-2021-41773)
3. [Challenge 2: SQL Injection บนสคริปต์ CGI และการดึงข้อมูลความลับ](#3-challenge-2-sql-injection-ในสคริปต์-cgi)
4. [Challenge 3a: สถาปัตยกรรมการควบคุมสิทธิ์ที่บกพร่อง (Broken Access Control)](#4-challenge-3a-broken-access-control-a01)
5. [Challenge 3b: Stored XSS และวงจรการขโมยข้อมูล (Data Exfiltration)](#5-challenge-3b-stored-xss--data-exfiltration)
6. [แนวคิด Secure Architecture สำหรับป้องกันทั้งระบบ (Defense-in-Depth)](#6-แนวคิด-secure-architecture-สำหรับป้องกันทั้งระบบ)

---

## 1. ภาพรวมสถาปัตยกรรมของเป้าหมาย

ระบบจำลองใน Part B ถูกออกแบบโดยใช้สถาปัตยกรรมเว็บแบบ **CGI (Common Gateway Interface)** ซึ่งเป็นเทคโนโลยียุคบุกเบิกของเว็บไดนามิก:

```
[ Web Browser ]
      │  HTTP Request
      ▼
[ Apache HTTP Server 2.4.49 ]
      │  (mod_cgi / mod_cgid)
      ▼
[ CGI Scripts: /cgi-bin/*.sh (Bash Shell) ]
      │
      ├───────────────────────┬───────────────────────┐
      ▼                       ▼                       ▼
[ Flat-file Logs ]      [ Database Engine ]     [ Admin Dashboard ]
(เช่น register.txt)       (เช่น SQLite3)          (admin.sh)
```

### จุดอ่อนเชิงโครงสร้างของ CGI Shell Scripts:
1. **การรันกระบวนการใหม่ทุกครั้ง (Fork Process):** ทุกคำขอจะเรียกรัน Subshell (`/bin/sh` หรือ `/bin/bash`) ขึ้นมาใหม่
2. **การส่งผ่านตัวแปรผ่าน Environment Variables:** พารามิเตอร์ของ HTTP (เช่น Query String, Headers) จะถูกแปลงเป็นตัวแปรแวดล้อม ทำให้ง่ายต่อการเกิดข้อผิดพลาดในการตรวจสอบสตริง
3. **ความเสี่ยงจากการต่อสตริง (String Concatenation):** ในภาษาเชลล์ การส่งค่าตัวแปรเข้าไปในคำสั่งภายนอกโดยไม่ใส่เครื่องหมายคำพูด (Quote) อย่างรัดกุม มักจะนำไปสู่ช่องโหว่ Command Injection หรือ SQL Injection ได้ง่ายมาก

---

## 2. Challenge 1: Apache Path Traversal & RCE (CVE-2021-41773)

### เบื้องหลังทางเทคนิค: Path Normalization Flaw
ก่อนที่เว็บเซิร์ฟเวอร์จะส่งไฟล์หรือรันสคริปต์ เซิร์ฟเวอร์จะต้อง "จัดระเบียบพาธ (Normalize Path)" เพื่อป้องกันไม่ให้ผู้ใช้ส่งเครื่องหมาย `../` ย้อนออกไปนอกโฟลเดอร์เว็บไซต์ (DocumentRoot)

ใน Apache เวอร์ชัน **2.4.49**:
* นักพัฒนาพยายามปรับปรุงฟังก์ชัน `ap_normalize_path()` ให้ทำงานเร็วขึ้น
* แต่มีจุดบกพร่องคือ **ฟังก์ชันตรวจสอบพาธก่อนที่จะทำการ URL-decode แบบสมบูรณ์**
* ผู้ส่งคำขอจึงสามารถส่งอักขระพิเศษในรูป:
  ```text
  .%2e/   หรือ   %2e%2e/
  ```
  *(โดย `%2e` คือรหัส Hexadecimal ของเครื่องหมายจุด `.`)*

เมื่อ Apache ตรวจสอบรอบแรก มันไม่เห็น `../` จึงยอมให้คำขอผ่าน แต่เมื่อส่งต่อไปยังขั้นตอนประมวลผลจริง ตัวอักษร `%2e` ถูกถอดรหัสกลายเป็นจุด `.` ส่งผลให้กลายเป็น `../` ที่หลุดออกนอกไดเรกทอรีเว็บไซต์ได้สำเร็จ!

### จาก Path Traversal สู่ Remote Code Execution (RCE)
หากในไฟล์ตั้งค่า `httpd.conf` มีการเปิด Alias ไปยังไดเรกทอรีที่มีการเปิดใช้งาน `mod_cgi` (เช่น `/icons/` หรือ `/cgi-bin/`) และตั้งค่า `Require all granted`:
* ผู้ใช้สามารถใช้ Path Traversal ย้อนกลับไปเรียกไบนารีระบบ เช่น `/bin/sh` หรือเรียกสคริปต์ภายในที่ไม่ได้เปิดเป็น Public URL
* เมื่อส่งคำขอแบบ HTTP `POST` ตัว Apache จะส่งข้อมูลใน Request Body ไปเป็น `stdin` ให้โปรแกรมนั้นประมวลผลทันที

### การป้องกัน (Remediation):
1. **อัปเกรดเวอร์ชัน:** อัปเกรดเป็น Apache 2.4.51 หรือเวอร์ชันล่าสุด
2. **ตั้งค่า Default Security Policy:**
   ```apache
   <Directory />
       AllowOverride None
       Require all denied
   </Directory>
   ```

---

## 3. Challenge 2: SQL Injection ในสคริปต์ CGI

### ปัญหาของการเขียน Shell Script เชื่อมต่อฐานข้อมูล
ในสคริปต์ CGI ที่เขียนด้วย Bash ตัวอย่างโค้ดที่มักพบช่องโหว่:
```bash
# ตัวอย่างโค้ดที่มีช่องโหว่ใน search.sh
ID=$(echo "$QUERY_STRING" | sed -n 's/^.*id=\([^&]*\).*$/\1/p')
sqlite3 /var/db/portal.db "SELECT name, status FROM students WHERE id = '$ID';"
```

### การแทรกแซงคำสั่ง (SQL Injection Mechanics):
เมื่อไม่มีการตรวจกรอง หากผู้ใช้ส่งค่าที่ประกอบด้วยเครื่องหมาย Single Quote (`'`) โครงสร้างของ SQL จะเปลี่ยนไปทันที:
* **UNION-Based SQLi:** การใช้คำสั่ง `UNION SELECT` เพื่อนำผลลัพธ์จากตารางอื่น (เช่น ตารางที่มี Secrets หรือ Tokens) มาต่อท้ายผลลัพธ์เดิม
* **Comment Injection (`--`):** ตัดส่วนที่เหลือของคำสั่งเดิมทิ้งไป เพื่อไม่ให้เกิด Syntax Error

### การป้องกัน (Remediation):
1. **ห้ามนำตัวแปรมาต่อสตริง SQL:** ในภาษา Shell หากจำเป็นต้องใช้ SQL ควรหลีกเลี่ยง หรือเปลี่ยนไปใช้ภาษาที่มี Library รองรับ Parameterized Queries เช่น Python (sqlite3 parameterized cursor) หรือ Node.js
2. **Whitelist Validation:** บังคับตรวจสอบว่าพารามิเตอร์ `id` ต้องเป็นตัวเลขเท่านั้นก่อนนำไปประมวลผล:
   ```bash
   if ! [[ "$ID" =~ ^[0-9]+$ ]]; then
       echo "Status: 400 Bad Request"
       exit 1
   fi
   ```

---

## 4. Challenge 3a: Broken Access Control (A01)

### แก่นแท้ของปัญหา: Authentication vs. Authorization
* **Authentication (AuthN):** คุณคือใคร? (การตรวจสอบ Username / Password)
* **Authorization (AuthZ):** คุณมีสิทธิ์ทำสิ่งนี้หรือไม่? (การตรวจสอบ Role และ Permission)

ในหน้า Admin Dashboard (`admin.sh`) หากเกิดช่องโหว่ **Broken Access Control** มักเกิดจาก 3 สาเหตุหลัก:
1. **การเชื่อข้อมูลจาก Client-side Headers:**  
   เช่น สคริปต์ตรวจสอบว่าคำขอมาจาก Localhost หรือไม่ โดยอ่านจาก `X-Forwarded-For` หรือ `Client-IP` ซึ่งเป็น Header ที่ผู้ส่งคำขอสามารถพิมพ์ขึ้นมาเองได้ทั้งหมด
2. **การขาด Session Validation:**  
   สคริปต์เช็คเพียงว่ามี Cookie หรือพารามิเตอร์บางอย่างส่งมาหรือไม่ แต่ไม่ได้นำค่า Session ID ไปค้นหาในหน่วยความจำของเซิร์ฟเวอร์ว่าได้ผ่านการล็อกอินอย่างถูกต้องจริงหรือไม่
3. **การพึ่งพา URL หรือพารามิเตอร์ลับ (Security through Obscurity):**  
   เช่น คิดว่าไม่มีใครรู้ URL หน้านี้ หรือใช้พารามิเตอร์ง่าย ๆ เช่น `?role=admin`

### การป้องกัน (Remediation):
* **Server-Side Enforcement:** การตัดสินใจให้สิทธิ์ต้องเกิดขึ้นบนเซิร์ฟเวอร์เท่านั้น
* **Deny by Default:** ปฏิเสธการเข้าถึงทุกหน้าที่เป็นระดับบริหาร ยกเว้นจะมี Session ที่ยืนยันตัวตนสำเร็จและมี Role เป็น Admin เท่านั้น

---

## 5. Challenge 3b: Stored XSS & Data Exfiltration

### วงจรการโจมตีของ Stored XSS (Attack Lifecycle):

```
[ 1. ผู้ทดสอบฝังโค้ด JS ลงในแบบฟอร์ม/Log ]
                 │
                 ▼
     [ 2. ข้อมูลถูกเก็บลงในเซิร์ฟเวอร์ ]
                 │
                 ▼
[ 3. แอดมินล็อกอินเข้ามาเปิดดูหน้า Dashboard ]
                 │
                 ▼
[ 4. เบราว์เซอร์ของแอดมินรันสคริปต์ที่ฝังไว้ ]
                 │
                 ▼ (อ่าน Cookie / ข้อมูลลับในหน้าเว็บ)
[ 5. ส่งข้อมูลลับกลับมาที่ /cgi-bin/collect.sh ]
```

### ทำไม Stored XSS จึงอันตรายสูงสุดในบรรดา XSS?
1. **ไม่ต้องการการหลอกเหยื่อ (Zero Interaction on Delivery):** ผู้ทดสอบไม่ต้องส่งลิงก์หลอกล่อให้แอดมินกด เพียงแค่รอให้แอดมินเข้ามาตรวจงานตามหน้าที่ปกติ
2. **ทำงานในบริบทของเหยื่อระดับสูง (High-Privilege Context):** สคริปต์ที่รันจะได้รับสิทธิ์เท่ากับที่เบราว์เซอร์ของแอดมินมีในขณะนั้น ทั้ง Session Cookie, Token ใน LocalStorage หรือสิทธิ์ในการกดปุ่มตั้งค่าระบบ

### การป้องกัน (Remediation):
1. **Context-Aware Output Encoding:** แปลงอักขระพิเศษของ HTML ทุกครั้งก่อนแสดงผล:
   - `<` เป็น `&lt;`
   - `>` เป็น `&gt;`
   - `"` เป็น `&quot;`
   - `'` เป็น `&#x27;`
2. **HttpOnly Flag on Cookies:** กำหนด `Set-Cookie: session=...; HttpOnly; Secure` เพื่อไม่ให้โค้ด JavaScript ในเบราว์เซอร์สามารถอ่านค่า `document.cookie` ได้
3. **Content Security Policy (CSP):** กำหนดนโยบายให้เบราว์เซอร์ปฏิเสธการรันสคริปต์ที่อยู่นอก Whitelist หรือ Inline Script

---

## 6. แนวคิด Secure Architecture สำหรับป้องกันทั้งระบบ

| ชั้นของระบบ (Layer) | มาตรการป้องกันที่ต้องมี (Control) | ผลลัพธ์ |
| :--- | :--- | :--- |
| **Web Server (Apache)** | อัปเดตแพตช์ล่าสุด + ปิด directory listing + deny root directory | ป้องกัน CVE-2021-41773 & Path Traversal |
| **Data Layer (Database)** | ใช้ Prepared Statements + Least Privilege DB User | ป้องกัน SQL Injection โดยสมบูรณ์ |
| **Application Layer** | Server-side Session Management + Role-based Access Control | ป้องกัน Broken Access Control |
| **Presentation Layer** | HTML Output Encoding + HttpOnly Cookies + CSP Header | ป้องกัน XSS และการรั่วไหลของ Session |
