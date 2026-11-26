# ผลการทดลองและเฉลยแบบฝึกหัด Activity 7: Secure Software / Simple Web Server
**วิชา Software Architecture / Computer Security: The Foundations**  
**อาจารย์ผู้สอน/หนังสืออ้างอิง: Krerk Piromsopa, Ph.D. (2026)**  
**บทที่ 7: Software Security (Secure by Design)**

---

## สารบัญแบบฝึกหัด (Table of Contents)
1. [Exercise 1: การทดลองและการปรับปรุงโค้ด Simple Web Server](#1-exercise-1-simplewebserver-experiments--hardening)
   - [1(a) Slowloris / Incomplete Request Denial of Service](#1a-ผลการทดลองข้อ-a-slowloris--connection-starvation)
   - [1(b) Infinite Stream DoS via `/dev/random` & Path Traversal](#1b-ผลการทดลองข้อ-b-การโจมตีผ่าน-devrandom-และการป้องกัน)
   - [1(c) การเพิ่มระบบบันทึกประวัติ (Logging) เพื่อ Non-repudiation](#1c-ผลการทดลองข้อ-c-การสร้างระบบ-logging)
   - [1(d) การรองรับ File Upload ผ่านคำสั่ง HTTP PUT และ Defacement Attack](#1d-ผลการทดลองข้อ-d-การรองรับ-put-file-upload-และการทำ-defacement-attack)
2. [Exercise 2: แนวทางการรักษาความปลอดภัยของ Web Server และ Web Application](#2-exercise-2-securing-a-new-web-server-and-web-application)
   - [2.1 การรักษาความปลอดภัยสำหรับ Web Server ใหม่ (Infrastructure & Server Level)](#21-ขั้นตอนสำคัญในการรักษาความปลอดภัยสำหรับ-web-server-ใหม่)
   - [2.2 การรักษาความปลอดภัยสำหรับ Web Application ใหม่ (Application & Code Level)](#22-ขั้นตอนสำคัญในการรักษาความปลอดภัยสำหรับ-web-application-ใหม่)
3. [Exercise 3: Cross-Site Scripting (XSS) และผลกระทบต่อ Server & Client](#3-exercise-3-cross-site-scripting-xss)
   - [3.1 ความหมายและประเภทของ XSS](#31-ความหมายและประเภทของ-xss)
   - [3.2 ผลกระทบด้านความมั่นคงปลอดภัยต่อฝั่ง Client](#32-ผลกระทบต่อฝั่ง-client-browser--user)
   - [3.3 ผลกระทบด้านความมั่นคงปลอดภัยต่อฝั่ง Server & องค์กร](#33-ผลกระทบต่อฝั่ง-server--organization)
   - [3.4 แนวทางและมาตรการป้องกัน XSS](#34-แนวทางและมาตรการป้องกัน-xss)
4. [Exercise 4: Phishing and Pharming และมาตรการรับมือ](#4-exercise-4-phishing-and-pharming)
   - [4.1 Phishing (ฟิชชิ่ง) และแนวทางป้องกัน](#41-phishing-ฟิชชิ่ง)
   - [4.2 Pharming (ฟาร์มมิ่ง) และแนวทางป้องกัน](#42-pharming-ฟาร์มมิ่ง)
5. [Exercise 5: สำรวจ OWASP (Web Browser Vulnerabilities & Denial of Service Attacks)](#5-exercise-5-การสำรวจ-owasp)
   - [5.1 ช่องโหว่ของ Web Browsers (Browser Vulnerabilities)](#51-ช่องโหว่และความเสี่ยงบน-web-browsers)
   - [5.2 รูปแบบการโจมตี Denial of Service (DoS/DDoS Modes) และมาตรการป้องกัน](#52-รูปแบบการโจมตี-denial-of-service-และมาตรการป้องกัน)
6. [สรุปภาพรวมหลักการ Secure by Design](#6-สรุปภาพรวมหลักการ-secure-by-design)

---

## 1. Exercise 1: SimpleWebServer Experiments & Hardening

### 1(a) ผลการทดลองข้อ (a): Slowloris / Connection Starvation

#### คำถาม:
> **What happens if a client connects to SimpleWebServer but never sends any data and never disconnects? Test this with `telnet localhost 8080` (and leave it open). What type of attack is this?**

#### ผลการทดลองและคำอธิบาย:
* **ผลลัพธ์ที่เกิดขึ้นจริง:**  
  เมื่อ Client ทำการเชื่อมต่อ TCP ไปยังเซิร์ฟเวอร์ด้วยคำสั่ง:
  ```bash
  telnet localhost 8080
  ```
  แล้วเปิดการเชื่อมต่อทิ้งไว้โดยไม่พิมพ์อะไรเลยและไม่ปิด Connection เซิร์ฟเวอร์จะค้างอยู่ที่คำสั่งอ่านข้อมูล:
  ```python
  data = conn.makefile('r').readline()
  ```
  เนื่องจากสถาปัตยกรรมดั้งเดิมของ `simple_web_server.py` เป็นแบบ **Single-threaded (Iterative Server)** ที่ใช้ Blocking I/O Socket ทำให้การทำงานทั้งหมดของเซิร์ฟเวอร์ถูกระงับ (Block) เพื่อรอข้อมูลจากไคลเอนต์รายนี้เพียงรายเดียว เมื่อผู้ใช้อื่นพยายามเข้าใช้งานเว็บผ่านเบราว์เซอร์หรือส่งคำขอใหม่ การเชื่อมต่อจะค้างอยู่ที่สถานะเชื่อมต่อแต่ไม่ได้รับการประมวลผล (หน้าเว็บหมุนค้างและ Time Out ในที่สุด)
* **ประเภทของการโจมตี:**  
  การโจมตีนี้คือ **Denial of Service (DoS)** โดยมีชื่อเฉพาะว่า **Slowloris Attack** หรือ **Connection/Worker Starvation Attack** ซึ่งผู้โจมตีใช้ทรัพยากรฝั่งตนเองน้อยมาก (เพียงแค่เปิด TCP socket ค้างไว้) แต่สามารถทำให้บริการหยุดชะงักได้อย่างสมบูรณ์

---

### 1(b) ผลการทดลองข้อ (b): การโจมตีผ่าน `/dev/random` และการป้องกัน

#### คำถาม:
> **Try the DoS attack described in class: attempt to download `/dev/random` (on Linux). Rewrite `serve_file()` to guard against this attack.**

#### ผลการทดลองและคำอธิบาย:
* **ผลลัพธ์เมื่อส่งคำขออ่าน `/dev/random`:**  
  ในระบบปฏิบัติการ Linux ไฟล์ `/dev/random` เป็น **Special Device File (Character Device File)** ที่ทำหน้าที่สร้างและส่งสตรีมของ Random Bytes อย่างไม่มีที่สิ้นสุด (Infinite Data Stream)  
  เมื่อเซิร์ฟเวอร์รันคำสั่ง `content = f.read()` ในฟังก์ชัน `serve_file()` ดั้งเดิม ฟังก์ชันจะพยายามอ่านข้อมูลไบต์ทั้งหมดเข้าสู่หน่วยความจำจนกว่าจะพบ EOF (End-of-File) ซึ่งบน `/dev/random` จะไม่มีวันพบ EOF ส่งผลให้:
  1. กระบวนการ Python ใช้ CPU และ Memory พุ่งสูง
  2. เซิร์ฟเวอร์ติดลูปอ่านข้อมูลและค้างอย่างถาวร
  3. เกิดภาวะ **Denial of Service (DoS)** โดยสมบูรณ์
  4. นอกจากนี้ยังแสดงถึงช่องโหว่ **Path Traversal (Directory Traversal)** ที่เซิร์ฟเวอร์ยอมให้อ่านไฟล์นอกไดเรกทอรีเว็บไซต์ผ่าน Path เช่น `/../../../../dev/random`

#### แนวทางและโค้ดการปรับปรุง `serve_file()` เพื่อป้องกัน:
1. แปลง Path เป็น **Canonical Absolute Path** ด้วย `os.path.realpath()` แล้วตรวจสอบว่ายังอยู่ใต้ไดเรกทอรีรากของเว็บ (`BASE_DIR`) หรือไม่ เพื่อป้องกัน Path Traversal
2. ตรวจสอบชนิดของไฟล์ด้วย `os.path.isfile()` เพื่ออนุญาตให้อ่านเฉพาะ **Regular Files** เท่านั้น ปฏิเสธ Device File, Named Pipe (FIFO), Socket และ Directory

```python
def serve_file(conn, pathname, addr, request_line):
    pathname = pathname.lstrip('/')
    if pathname == '':
        pathname = 'index.html'

    # หา Canonical Absolute Path
    safe_path = os.path.realpath(os.path.join(BASE_DIR, pathname))

    # Guard 1: ป้องกัน Path Traversal
    if not (safe_path == BASE_DIR or safe_path.startswith(BASE_DIR + os.sep)):
        conn.sendall(b"HTTP/1.0 403 Forbidden\r\n\r\n403 Forbidden: Access Denied\r\n")
        log_client(addr, request_line, 403)
        return

    # Guard 2: ป้องกัน Special Device Files (เช่น /dev/random)
    if not os.path.isfile(safe_path):
        conn.sendall(b"HTTP/1.0 404 Not Found\r\n\r\n404 Not Found\r\n")
        log_client(addr, request_line, 404)
        return

    try:
        with open(safe_path, 'rb') as f:
            content = f.read()
    except Exception:
        conn.sendall(b"HTTP/1.0 500 Internal Server Error\r\n\r\n")
        log_client(addr, request_line, 500)
        return

    conn.sendall(b"HTTP/1.0 200 OK\r\n\r\n")
    conn.sendall(content)
    log_client(addr, request_line, 200)
```

---

### 1(c) ผลการทดลองข้อ (c): การสร้างระบบ Logging

#### คำถาม:
> **Implement logging: for each connecting client, record client information in a log file.**

#### คำตอบและคำอธิบาย:
* **คุณค่าทางสถาปัตยกรรมความมั่นคงปลอดภัย:**
  * **Non-repudiation (การไม่สามารถปฏิเสธความรับผิดได้):** ยืนยันว่า IP และ Port ใด ส่งคำขอใดเข้ามา ณ วันเวลาใด
  * **Auditability & Forensics (การตรวจสอบย้อนหลัง):** เป็นข้อมูลปฐมภูมิสำหรับสืบสวนร่องรอยการโจมตีหรือข้อผิดพลาดของระบบ
* **ข้อมูลที่ทำการบันทึกใน `server.log`:**
  1. วันที่และเวลาในระดับวินาที (Timestamp)
  2. IP Address และ Client Port (จาก tuple `addr`)
  3. คำขอ HTTP Request Line (เช่น `GET /index.html HTTP/1.1`)
  4. รหัสสถานะ HTTP Response Status Code (เช่น 200, 201, 400, 403, 404, 413, 500)

#### โค้ดฟังก์ชัน `log_client()` ใน `simple_web_server.py`:
```python
LOG_FILE = os.path.join(BASE_DIR, 'server.log')

def log_client(addr, request_line, status_code):
    timestamp = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    client_ip = addr[0] if addr else 'Unknown'
    client_port = addr[1] if addr else 'Unknown'
    log_entry = f"[{timestamp}] Client {client_ip}:{client_port} - \"{request_line}\" - Status {status_code}\n"
    print(log_entry.strip())
    with open(LOG_FILE, 'a', encoding='utf-8') as f:
        f.write(log_entry)
```

---

### 1(d) ผลการทดลองข้อ (d): การรองรับ PUT File Upload และการทำ Defacement Attack

#### คำถาม:
> **HTTP supports file uploads via the PUT command.**
> - **What threats must you consider if SimpleWebServer supports file uploads?**
> - **For each threat, what security mechanisms are needed to mitigate it?**
> - **Implement upload capability with a `store_file()` function. Apply the security measures you identified.**
> - **Once logging and `store_file()` are implemented, launch a defacement attack: replace `index.html` with one you have created. (This is a common attack against high-profile websites.)**

#### 1.4.1 ตารางวิเคราะห์ภัยคุกคาม (Threats) และมาตรการป้องกัน (Mitigations)
| ลำดับ | ภัยคุกคาม (Threat) | ผลกระทบ (Impact) | มาตรการรักษาความปลอดภัย (Security Mechanisms) |
|---|---|---|---|
| 1 | **Arbitrary File Overwrite / Website Defacement** | ผู้โจมตีเขียนทับ `index.html` หรือโค้ดโปรแกรม ทำให้เว็บไซต์เสียชื่อเสียงหรือเผยแพร่ข้อมูลเท็จ | **Authentication & Authorization:** กำหนดสิทธิ์ให้เฉพาะ Admin อัปโหลดได้, และแยกโฟลเดอร์สำหรับเก็บไฟล์อัปโหลด (`/uploads`) ไม่ให้เขียนทับไฟล์ระบบ |
| 2 | **Path Traversal / Directory Traversal Write** | ผู้โจมตีส่ง `PUT /../../../../etc/passwd` หรือ `~/.ssh/authorized_keys` เพื่อยึดครองเซิร์ฟเวอร์ | **Path Canonicalization:** ใช้ `os.path.realpath` ตรวจสอบขอบเขตให้อยู่ใน Base Directory เท่านั้น และตัดอักขระ `../` ออก |
| 3 | **Malicious Executable Upload / Remote Code Execution (RCE)** | อัปโหลดไฟล์สคริปต์อันตราย (`.py`, `.php`, `.sh`, `.cgi`) แล้วสั่งให้เซิร์ฟเวอร์รันโค้ด | **File Type Whitelisting & NoExec:** ตรวจสอบนามสกุลและ Magic Bytes, ปิดสิทธิ์การ Execute ในโฟลเดอร์อัปโหลด |
| 4 | **Unbounded Upload Size / Disk Exhaustion (DoS)** | ผู้โจมตีส่งข้อมูลขนาดใหญ่หลายสิบกิกะไบต์ ทำให้พื้นที่ดิสก์เต็มและเซิร์ฟเวอร์ล่ม | **Content-Length & Payload Limit:** ตรวจสอบขนาดจาก Header และจำกัดขนาดสูงสุด (เช่น 2MB) หากเกินให้ตอบ `413 Payload Too Large` |
| 5 | **Stored Cross-Site Scripting (Stored XSS)** | อัปโหลดไฟล์ HTML หรือ SVG ที่ฝัง JavaScript หลอกให้ผู้ใช้อื่นเปิดดู | บังคับ Header `Content-Disposition: attachment` และกำหนด `Content-Type` ให้ปลอดภัยเมื่อเรียกดู |

#### 1.4.2 การพัฒนาฟังก์ชัน `store_file()` ใน `simple_web_server.py`:
```python
MAX_UPLOAD_SIZE = 2 * 1024 * 1024  # กำหนดขนาดอัปโหลดสูงสุดไม่เกิน 2 MB

def store_file(conn, pathname, addr, request_line, headers, rfile):
    pathname = pathname.lstrip('/')
    if pathname == '':
        conn.sendall(b"HTTP/1.0 400 Bad Request\r\n\r\nBad Request: Filename required\r\n")
        log_client(addr, request_line, 400)
        return

    safe_path = os.path.realpath(os.path.join(BASE_DIR, pathname))

    # Guard 1: ป้องกัน Path Traversal หลุดนอก BASE_DIR
    if not (safe_path == BASE_DIR or safe_path.startswith(BASE_DIR + os.sep)):
        conn.sendall(b"HTTP/1.0 403 Forbidden\r\n\r\n403 Forbidden: Access Denied\r\n")
        log_client(addr, request_line, 403)
        return

    # Guard 2: ตรวจสอบ Content-Length ป้องกัน Disk/Memory Exhaustion DoS
    try:
        content_length = int(headers.get('content-length', 0))
    except ValueError:
        content_length = 0

    if content_length > MAX_UPLOAD_SIZE:
        conn.sendall(b"HTTP/1.0 413 Payload Too Large\r\n\r\nPayload Too Large\r\n")
        log_client(addr, request_line, 413)
        return

    payload = rfile.read(content_length)

    try:
        file_existed = os.path.exists(safe_path)
        with open(safe_path, 'wb') as f:
            f.write(payload)

        status_code = 200 if file_existed else 201
        status_text = b"200 OK" if file_existed else b"201 Created"
        conn.sendall(b"HTTP/1.0 " + status_text + b"\r\n\r\nFile stored successfully\r\n")
        log_client(addr, request_line, status_code)
    except Exception as e:
        conn.sendall(b"HTTP/1.0 500 Internal Server Error\r\n\r\n")
        log_client(addr, request_line, 500)
```

#### 1.4.3 ผลการทดสอบ Defacement Attack:
1. ส่งคำขอ HTTP PUT เพื่อเขียนทับ `index.html`:
   ```bash
   curl -X PUT http://localhost:8080/index.html -d "<html><body><h1>HACKED! Website Defaced</h1><p>Activity 7 Exercise 1(d) Defacement Demonstration</p></body></html>"
   ```
2. ผลลัพธ์: เซิร์ฟเวอร์ตอบกลับ `HTTP/1.0 200 OK` และไฟล์ `index.html` ถูกเขียนทับ
3. เมื่อเปิด `http://localhost:8080/index.html` หน้าจอเว็บเปลี่ยนเป็นข้อความของแฮกเกอร์ แสดงถึงการโจมตี Defacement สำเร็จ
4. มีหลักฐานบันทึกในไฟล์ `server.log`:
   ```text
   [2026-11-02 02:56:02] Client 127.0.0.1:44406 - "PUT /index.html HTTP/1.1" - Status 200
   [2026-11-02 02:56:02] Client 127.0.0.1:44414 - "GET /index.html HTTP/1.1" - Status 200
   ```

---

## 2. Exercise 2: Securing a New Web Server and Web Application

### คำถาม:
> **What are the most important steps you would recommend for securing a new web server? A new web application?**

### 2.1 ขั้นตอนสำคัญในการรักษาความปลอดภัยสำหรับ Web Server ใหม่ (Infrastructure & Server Level)

การรักษาความปลอดภัยของตัว Web Server (เช่น Nginx, Apache, Caddy หรือ Host OS) ต้องมุ่งเน้นการลด **Attack Surface** และการควบคุมสิทธิ์อย่างเข้มงวด:

1. **OS Hardening & Patch Management (การอัปเดตระบบปฏิบัติการและซอฟต์แวร์):**
   - อัปเดต Kernel, OS Packages, และตัวโปรแกรม Web Server ให้เป็นเวอร์ชันล่าสุดที่มี Security Patch อยู่เสมอ
   - ถอดถอนซอฟต์แวร์, แพ็กเกจ และ Service ที่ไม่จำเป็นออกทั้งหมด (Minimal Installation)
2. **Principle of Least Privilege (หลักการสิทธิ์ขั้นต่ำ):**
   - รันโปรเซส Web Server ด้วย User/Group ที่ไม่มีสิทธิ์ผู้ดูแลระบบ (เช่น ผู้ใช้ `www-data` หรือ `nobody`) **ห้ามรันด้วย `root` หรือ `Administrator` โดยเด็ดขาด**
   - ใช้ Containerization (เช่น Docker แบบ Rootless / Read-only root filesystem) หรือ Chroot Jail เพื่อจำกัดความเสียหายหากถูกเจาะระบบ
3. **Network Security, Firewalls & Port Hardening:**
   - ติดตั้งและตั้งค่า Host Firewall (เช่น `ufw`, `iptables`, `firewalld`) โดยเปิดเฉพาะพอร์ตที่จำเป็นสำหรับการให้บริการเท่านั้น (เช่น TCP 80 สำหรับ HTTP และ 443 สำหรับ HTTPS)
   - ปิดพอร์ตอื่นๆ ที่ไม่ใช้งาน และจำกัดการเข้าถึง Management Port (เช่น SSH พอร์ต 22) ด้วย IP Whitelist หรือผ่าน VPN/Bastion Host
4. **Disabling Server Banners & Information Disclosure:**
   - ปิดการเปิดเผยข้อมูลเวอร์ชันของ Web Server และ OS ใน HTTP Response Headers (เช่น ปิด `ServerTokens Prod`, `ServerSignature Off` บน Apache หรือ `server_tokens off;` บน Nginx) เพื่อไม่ให้ผู้ไม่หวังดีทราบเวอร์ชันไปค้นหาช่องโหว่ (Zero-day / Known CVEs)
   - ปิด Directory Listing / Indexing เพื่อไม่ให้บุคคลภายนอกสามารถดูโครงสร้างโฟลเดอร์ไฟล์บนเซิร์ฟเวอร์ได้
5. **Enforce Strong TLS/HTTPS Configuration:**
   - ติดตั้งใบรับรอง SSL/TLS ที่ถูกต้องจาก Certificate Authority (CA) เช่น Let's Encrypt
   - ใช้งานเฉพาะโปรโตคอลที่ปลอดภัย เช่น **TLS 1.2 และ TLS 1.3** พร้อมทั้งปิดการใช้งาน SSLv2, SSLv3, TLS 1.0 และ TLS 1.1 อย่างถาวร
   - เปิดใช้งาน **HTTP Strict Transport Security (HSTS)** เพื่อบังคับให้ไคลเอนต์เชื่อมต่อผ่าน HTTPS เสมอ
6. **Centralized Logging, Monitoring & Intrusion Prevention:**
   - บันทึก Access Logs และ Error Logs พร้อมส่งต่อไปยังระบบศูนย์กลาง (Centralized Log Management / SIEM) เพื่อป้องกันผู้บุกรุกแอบลบ Log ในเครื่อง
   - ติดตั้งเครื่องมือตรวจจับและระงับการโจมตีอัตโนมัติ เช่น `Fail2ban` เพื่อบล็อก IP ที่พยายาม Brute-force หรือยิงคำขอผิดปกติซ้ำๆ

---

### 2.2 ขั้นตอนสำคัญในการรักษาความปลอดภัยสำหรับ Web Application ใหม่ (Application & Code Level)

การรักษาความปลอดภัยระดับ Application มุ่งเน้นการปฏิบัติตามแนวทาง **Secure Software Development Life Cycle (SSDLC)** และป้องกันช่องโหว่ตามมาตรฐาน **OWASP Top 10**:

1. **Secure by Design & Threat Modeling (การออกแบบความมั่นคงปลอดภัยตั้งแต่เริ่มต้น):**
   - ทำ Threat Modeling (เช่น โมเดล STRIDE) ตั้งแต่ขั้นตอนการออกแบบสถาปัตยกรรมระบบ เพื่อระบุจุดเสี่ยงและวางกลไกป้องกันตั้งแต่เนิ่นๆ
2. **Strict Input Validation & Context-Aware Output Encoding:**
   - **Input Validation:** ตรวจสอบข้อมูลนำเข้าทั้งหมดจากผู้ใช้ด้วยหลักการ **Allowlist (Whitelist)** ทั้งชนิดข้อมูล, ความยาว, รูปแบบ (Regex) และช่วงค่าที่ยอมรับได้
   - **Output Encoding:** ทำการ Encode ข้อมูลก่อนนำไปแสดงผลบนหน้าเว็บตามบริบท (HTML Context, Attribute, JavaScript) เพื่อป้องกันช่องโหว่ **Cross-Site Scripting (XSS)**
3. **Protection against Injection Attacks (ป้องกัน Injection):**
   - ใช้ **Prepared Statements / Parameterized Queries** หรือ ORM ที่มีมาตรฐานในการติดต่อฐานข้อมูลทุกครั้ง เพื่อป้องกันช่องโหว่ **SQL Injection**
   - ห้ามต่อสตริง (String Concatenation) เพื่อสร้างคำสั่ง SQL, Shell Command หรือ LDAP Query
4. **Robust Authentication & Session Management:**
   - บังคับใช้รหัสผ่านที่รัดกุม และจัดเก็บรหัสผ่านด้วยอัลกอริทึม Slow Hashing ที่ทนทานต่อการโจมตี เช่น **Argon2id** หรือ **bcrypt** พร้อม Salt
   - เปิดใช้งาน **Multi-Factor Authentication (MFA / 2FA)**
   - กำหนดค่า Security Flags บน Session Cookies: `Secure` (ส่งผ่าน HTTPS เท่านั้น), `HttpOnly` (ป้องกัน JavaScript เข้าถึงคุกกี้), และ `SameSite=Lax` หรือ `Strict` (ป้องกัน CSRF)
   - มีระบบจำกัดจำนวนครั้งการล็อกอิน (Rate Limiting / Account Lockout) ป้องกันการเดารหัสผ่าน
5. **Fine-Grained Authorization & Access Control (Broken Access Control Prevention):**
   - ตรวจสอบสิทธิ์การเข้าถึง (Authorization Check) ที่ฝั่ง Server-side ในทุกๆ API Endpoint และการเข้าถึงออบเจกต์ (ป้องกัน Insecure Direct Object References - IDOR)
   - ใช้หลักการ Deny by Default
6. **HTTP Security Headers:**
   - กำหนด Header ด้านความปลอดภัยที่สำคัญ ได้แก่:
     - `Content-Security-Policy (CSP)`: กำหนดแหล่งที่มาของสคริปต์และทรัพยากรที่อนุญาตให้โหลด
     - `X-Content-Type-Options: nosniff`: ป้องกัน MIME-sniffing
     - `X-Frame-Options: DENY` หรือ `SAMEORIGIN`: ป้องกัน Clickjacking
     - `Referrer-Policy: strict-origin-when-cross-origin`
7. **Third-Party Dependency & Supply Chain Management:**
   - ใช้เครื่องมือ Software Composition Analysis (SCA) เช่น `npm audit`, `pip-audit`, Dependabot หรือ Snyk สแกนหาช่องโหว่ของ Third-party Libraries/Frameworks อย่างสม่ำเสมอ
8. **Automated Security Testing (SAST / DAST):**
   - ผนวกการทดสอบ Static Application Security Testing (SAST) และ Dynamic Application Security Testing (DAST) ในกระบวนการ CI/CD Pipeline ก่อนปล่อยระบบขึ้นใช้งานจริง

---

## 3. Exercise 3: Cross-Site Scripting (XSS)

### คำถาม:
> **What is Cross-Site Scripting (XSS)? What is the potential security impact on servers and clients?**

### 3.1 ความหมายและประเภทของ XSS

**Cross-Site Scripting (XSS)** คือช่องโหว่ความมั่นคงปลอดภัยของเว็บแอปพลิเคชันที่เปิดโอกาสให้ผู้โจมตีสามารถ**แทรกโค้ดสคริปต์อันตราย (ส่วนใหญ่คือภาษา JavaScript)** เข้าไปในหน้าเว็บที่ผู้ใช้อื่นเปิดดู สาเหตุหลักเกิดจากการที่เว็บแอปพลิเคชันนำข้อมูลที่ได้รับจากภายนอก (User Input) ไปแสดงผลบนหน้าเว็บโดยไม่ได้ทำ Sanitize หรือ Context-aware Output Encoding เสียก่อน ทำให้เว็บเบราว์เซอร์ของเหยื่อเข้าใจผิดว่าสคริปต์นั้นเป็นส่วนหนึ่งของเว็บไซต์ที่น่าเชื่อถือ และสั่งรันโค้ดดังกล่าว

XSS แบ่งออกเป็น 3 ประเภทหลัก:
1. **Stored XSS (Persistent XSS):**  
   โค้ดอันตรายถูกบันทึกลงในฐานข้อมูลของเซิร์ฟเวอร์อย่างถาวร (เช่น ในช่องความคิดเห็น, ข้อมูลโปรไฟล์ผู้ใช้) เมื่อผู้ใช้คนใดเปิดดูหน้านั้น โค้ดจะถูกส่งไปรันบนเบราว์เซอร์ของเหยื่อทุกคน ถือเป็นระดับที่อันตรายที่สุด
2. **Reflected XSS (Non-Persistent XSS):**  
   โค้ดอันตรายถูกส่งผ่านคำขอของผู้ใช้ (เช่น ผ่านพารามิเตอร์ของ URL หรือฟอร์มค้นหา) และเซิร์ฟเวอร์นำข้อมูลนั้นมาแสดงผลกลับทันทีในหน้า Response โดยเหยื่อต้องถูกหลอกให้คลิกลิงก์ที่มีเพย์โหลดอันตราย
3. **DOM-based XSS:**  
   ช่องโหว่เกิดขึ้นที่โค้ด JavaScript ฝั่ง Client-side เอง โดยสคริปต์ในหน้าเว็บอ่านข้อมูลจาก Source ที่ไม่ปลอดภัย (เช่น `location.hash`, `location.search`) แล้วเขียนลงสู่ Sink ที่อันตราย (เช่น `element.innerHTML`, `document.write`) โดยไม่มีการกรองข้อมูล

---

### 3.2 ผลกระทบต่อฝั่ง Client (Browser & User)

เนื่องจากสคริปต์ทำงานภายใต้บริบท (Context) ของเว็บไซต์นั้นบนเครื่องของผู้ใช้ ผลกระทบจึงรุนแรงมาก:
1. **Session Hijacking & Token Theft (การขโมยเซสชัน):**  
   ผู้โจมตีสามารถใช้คำสั่ง `document.cookie` หรือเข้าถึง `localStorage`/`sessionStorage` เพื่อขโมย Session ID หรือ JWT Access Token แล้วส่งกลับไปยังเซิร์ฟเวอร์ของผู้โจมตี ทำให้ผู้โจมตีสามารถสวมรอยเป็นผู้ใช้ได้ทันที
2. **Credential Harvesting & Fake UI Injection (การขโมยรหัสผ่าน):**  
   ผู้โจมตีสามารถแก้ไขหน้าตาเว็บ (DOM Manipulation) สร้างแบบฟอร์มล็อกอินปลอม หรือกล่องข้อความแจ้งเตือนปลอมเพื่อหลอกให้ผู้ใช้กรอกรหัสผ่านใหม่หรือหมายเลขบัตรเครดิต
3. **Keystroke Logging (ดักจับการพิมพ์):**  
   ดักจับเหตุการณ์คีย์บอร์ด (`keydown`, `input`) บนหน้าเว็บเพื่อบันทึกข้อมูลสำคัญที่ผู้ใช้พิมพ์ส่งกลับไปให้ผู้โจมตี
4. **Unauthorized Actions on Behalf of Victim (กระทำการแทนเหยื่อ):**  
   สคริปต์สามารถสั่งส่งคำขอ HTTP (AJAX / Fetch) เพื่อทำธุรกรรม โอนเงิน เปลี่ยนรหัสผ่าน หรือเปลี่ยนอีเมลของบัญชีเหยื่อได้เสมือนเหยื่อทำเอง
5. **Malware Distribution & Browser Exploitation:**  
   เปลี่ยนทิศทาง (Redirect) เหยื่อไปยังเว็บไซต์อันตรายที่มี Exploit Kit หรือดาวน์โหลดมัลแวร์ลงเครื่องของเหยื่อ

---

### 3.3 ผลกระทบต่อฝั่ง Server & Organization

แม้ว่า XSS จะประมวลผลบนเบราว์เซอร์ของไคลเอนต์ แต่ผลกระทบทางอ้อมต่อเซิร์ฟเวอร์และองค์กรเจ้าของระบบมีความร้ายแรงสูง:
1. **Compromise of Administrative Accounts (การสูญเสียสิทธิ์ระดับผู้ดูแลระบบ):**  
   หากผู้ดูแลระบบ (Admin) เข้าไปดูข้อมูลที่ถูกฝัง Stored XSS ผู้โจมตีจะสามารถขโมย Session ของ Admin ได้ ส่งผลให้ผู้โจมตีเข้าถึงแผงควบคุมหลังบ้าน นำไปสู่การเข้าควบคุมเซิร์ฟเวอร์ (Server Takeover), ขโมยฐานข้อมูลทั้งหมด หรือติดตั้ง Web Shell
2. **Client-side Denial of Service / Distributed Flooding:**  
   ผู้โจมตีสามารถเขียนสคริปต์ XSS สั่งให้เบราว์เซอร์ของเหยื่อทุกคนที่เปิดเว็บส่งคำขอหนักๆ (Heavy Queries) ไปยังเซิร์ฟเวอร์พร้อมๆ กัน ก่อให้เกิดภาวะ DoS ต่อเซิร์ฟเวอร์ backend โดยใช้เครื่องของเหยื่อเป็น Botnet
3. **Data Breach & Regulatory Penalties (การรั่วไหลของข้อมูลและโทษทางกฎหมาย):**  
   การรั่วไหลของข้อมูลส่วนบุคคล (PII) ของผู้ใช้ นำไปสู่การละเมิดกฎหมายคุ้มครองข้อมูลส่วนบุคคล (เช่น PDPA ของไทย หรือ GDPR) ซึ่งมีบทลงโทษปรับทางการเงินมหาศาล
4. **Reputational Damage & Loss of Trust:**  
   สูญเสียความน่าเชื่อถือทางธุรกิจ ลูกค้าขาดความมั่นใจในการทำธุรกรรม และกระทบต่อภาพลักษณ์ขององค์กรอย่างรุนแรง

---

### 3.4 แนวทางและมาตรการป้องกัน XSS
* **Context-aware Output Encoding:** แปลงอักขระพิเศษ (เช่น `<`, `>`, `&`, `"`, `'`) เป็น HTML Entities ก่อนแสดงผล
* **Content Security Policy (CSP):** กำหนด HTTP Header `Content-Security-Policy: default-src 'self'` เพื่อห้ามรัน Inline Script และห้ามโหลดสคริปต์จากโดเมนภายนอกที่ไม่ได้รับอนุญาต
* **Use HttpOnly Flag on Cookies:** กำหนดแฟล็ก `HttpOnly` ให้คุกกี้เซสชัน เพื่อป้องกันไม่ให้ JavaScript เข้าถึงคุกกี้ผ่าน `document.cookie` ได้
* **Modern Web Frameworks:** เลือกใช้เฟรมเวิร์กสมัยใหม่ที่มีระบบ Auto-escaping โดยอัตโนมัติ เช่น React, Angular, Vue

---

## 4. Exercise 4: Phishing and Pharming

### คำถาม:
> **What are phishing and pharming? What countermeasures can protect against each?**

### 4.1 Phishing (ฟิชชิ่ง)

* **ความหมาย:**  
  เป็นการหลอกลวงผ่านเทคนิค **Social Engineering (วิศวกรรมสังคม)** โดยผู้โจมตีจะสร้างสถานการณ์และปลอมแปลงตนเองเป็นบุคคล สถาบัน หรือองค์กรที่มีความน่าเชื่อถือ (เช่น ธนาคาร, บริษัทเทคโนโลยี, หน่วยงานรัฐ) ผ่านสื่อสารต่างๆ เช่น อีเมล (Phishing), ข้อความ SMS (Smishing) หรือการโทรศัพท์ (Vishing) เพื่อหลอกล่อให้เหยื่อเกิดความตระหนก ตื่นเต้น หรือเร่งรีบ แล้วคลิกลิงก์เข้าไปยังเว็บไซต์ปลอมที่สร้างขึ้นเลียนแบบหน้าเว็บจริง เพื่อขโมยชื่อผู้ใช้, รหัสผ่าน, OTP หรือข้อมูลบัตรเครดิต
* **มาตรการป้องกัน (Countermeasures for Phishing):**
  1. **FIDO2 / WebAuthn Hardware Security Keys (Hardware MFA):**  
     การใช้กุญแจความปลอดภัยระดับฮาร์ดแวร์ (เช่น YubiKey) เป็นวิธีป้องกัน Phishing ที่มีประสิทธิภาพสูงสุด เนื่องจากมาตรฐาน FIDO2 มีการผูกคู่กุญแจเข้ารหัสเข้ากับ Domain Name ที่แท้จริง (Origin-bound) หากเหยื่อเข้าไปที่หน้าเว็บฟิชชิ่ง เบราว์เซอร์จะไม่ส่ง Token ยืนยันตัวตนให้เด็ดขาด
  2. **Email Authentication Protocols (SPF, DKIM, DMARC):**  
     องค์กรผู้ส่งต้องตั้งค่า SPF (Sender Policy Framework), DKIM (DomainKeys Identified Mail) และ DMARC เพื่อป้องกันผู้โจมตีจากการปลอมแปลงชื่อโดเมนอีเมลขององค์กร (Email Spoofing)
  3. **Security Awareness Training & Simulated Phishing:**  
     จัดอบรมให้บุคลากรตระหนักรู้ถึงพฤติกรรมการหลอกลวง รู้จักตรวจสอบ URL ของเว็บไซต์ สังเกตสิ่งผิดปกติในอีเมล และไม่กดลิงก์จากแหล่งที่ไม่น่าเชื่อถือ
  4. **Browser & Endpoint URL Filtering:**  
     ติดตั้งโปรแกรม Antivirus/EDR และเปิดใช้งานฟังก์ชันตรวจจับเว็บฟิชชิ่งบนเบราว์เซอร์ (เช่น Google Safe Browsing, Microsoft SmartScreen) เพื่อบล็อกการเข้าถึงเว็บไซต์อันตราย

---

### 4.2 Pharming (ฟาร์มมิ่ง)

* **ความหมาย:**  
  เป็นการโจมตีทางเทคนิคที่ทำการ**เปลี่ยนเส้นทางการรับส่งข้อมูล (Traffic Redirection)** เพื่อนำเหยื่อไปยังเว็บไซต์ปลอมของผู้โจมตี **โดยที่เหยื่อพิมพ์ URL ถูกต้องตามปกติ**  
  การโจมตีนี้แตกต่างจาก Phishing ตรงที่ไม่ได้อาศัยการหลอกล่อให้เหยื่อกดลิงก์แปลกปลอม แต่เป็นการโจมตีกลไกการแปลงชื่อโดเมนเป็นไอพี (DNS Resolution) หรือการแก้ไขการตั้งค่าเครือข่ายของระบบ
* **กลไกการโจมตี (Attack Vectors of Pharming):**
  1. **DNS Cache Poisoning / DNS Spoofing:** แอบส่งข้อมูล DNS ปลอมเข้าไปเก็บไว้ใน Cache ของ DNS Resolver (เช่น ของ ISP) ก่อนที่คำตอบจริงจะมาถึง ทำให้ผู้ใช้ทุกคนที่พึ่งพา Resolver นั้นถูกนำทางไปยัง IP ปลอม
  2. **Hosts File Modification:** มัลแวร์บนเครื่องเหยื่อเข้าไปแก้ไขไฟล์ `hosts` ของระบบปฏิบัติการ (เช่น `/etc/hosts` หรือ `C:\Windows\System32\drivers\etc\hosts`) เพื่อบังคับให้ชื่อโดเมนของธนาคารชี้ไปยัง IP ของแฮกเกอร์
  3. **Rogue DNS / Router Compromise:** เจาะระบบเราเตอร์ตามบ้านหรือสำนักงานที่ใช้รหัสผ่านเริ่มต้น (Default Password) แล้วเปลี่ยนการตั้งค่า DNS Server ให้แจกจ่าย IP ของเซิร์ฟเวอร์ DNS ปลอมผ่าน DHCP
* **มาตรการป้องกัน (Countermeasures for Pharming):**
  1. **DNSSEC (Domain Name System Security Extensions):**  
     การเพิ่ม Digital Signature กำกับข้อมูล DNS Records ทำให้ DNS Resolver สามารถตรวจสอบได้ว่าข้อมูลที่ได้รับมาจากเจ้าของโดเมนที่แท้จริงและไม่ได้ถูกดัดแปลงระหว่างทาง
  2. **Encrypted DNS (DNS over HTTPS - DoH / DNS over TLS - DoT):**  
     เข้ารหัสคำขอและคำตอบ DNS ระหว่างเครื่องไคลเอนต์กับ DNS Resolver เพื่อป้องกันการดักฟังและแอบสลับข้อมูลกลางทาง (Man-in-the-Middle)
  3. **Strict HTTPS Validation & HSTS:**  
     แม้ผู้โจมตีจะเปลี่ยนเส้นทางไปยัง IP ปลอมได้ แต่หากเว็บไซต์ปลายทางไม่มีใบรับรอง SSL/TLS Certificate ที่ถูกต้องและออกโดย CA ที่เชื่อถือได้ เบราว์เซอร์จะปฏิเสธการเชื่อมต่อและแสดงหน้าต่างเตือนความปลอดภัยทันที
  4. **Host Integrity & Network Device Hardening:**  
     ใช้ระบบรักษาความปลอดภัยระดับโฮสต์ (EDR/Antivirus) ป้องกันการแก้ไขไฟล์ `hosts`, เปลี่ยนรหัสผ่านของผู้ดูแลระบบเราเตอร์ทันที และปิดฟังก์ชัน Remote Management จากภายนอก

---

## 5. Exercise 5: การสำรวจ OWASP

### คำถาม:
> **Explore the OWASP website (https://owasp.org).**
> - **What are some vulnerabilities of web browsers?**
> - **What modes of attack are used for Denial of Service? What preventive measures can be implemented?**

### 5.1 ช่องโหว่และความเสี่ยงบน Web Browsers (Browser Vulnerabilities)

จากการสำรวจองค์ความรู้ของ **OWASP** เบราว์เซอร์ทำหน้าที่เป็นแพลตฟอร์มในการประมวลผลโค้ดที่ซับซ้อน (JavaScript Engine, Rendering Engine, Network Stack) จึงมีช่องโหว่และความเสี่ยงที่สำคัญดังนี้:

1. **Cross-Site Scripting (XSS) & DOM Vulnerabilities:**  
   เบราว์เซอร์ยอมประมวลผลโค้ด JavaScript ที่ไม่ได้รับการกรองอย่างเหมาะสม ทำให้ผู้โจมตีสามารถเข้าถึง DOM, ขโมยข้อมูลในคุกกี้ และควบคุม Session ได้
2. **Cross-Site Request Forgery (CSRF) & Cross-Origin State Leakage:**  
   พฤติกรรมดั้งเดิมของเบราว์เซอร์จะแนบ Credential (เช่น คุกกี้เซสชัน) ไปกับทุกคำขอข้ามโดเมน (Cross-origin Request) โดยอัตโนมัติ ทำให้เว็บอันตรายสามารถหลอกให้เบราว์เซอร์ส่งคำขอเพื่อทำรายการแทนผู้ใช้ได้
3. **Same-Origin Policy (SOP) Bypass & CORS Misconfiguration:**  
   ช่องโหว่ในการตรวจสอบขอบเขต Same-Origin Policy ของเบราว์เซอร์ หรือการตั้งค่า Header `Access-Control-Allow-Origin: *` อย่างหละหลวม ทำให้สคริปต์จากโดเมนไม่พึงประสงค์สามารถอ่านข้อมูลลับข้ามโดเมนได้
4. **Insecure Client-Side Storage:**  
   การเก็บข้อมูลความลับ (Sensitive Data) เช่น รหัสผ่าน, ข้อมูลส่วนบุคคล (PII), หรือ Authentication Tokens ไว้ใน `localStorage` หรือ `sessionStorage` ซึ่งไม่มีกลไกป้องกันการเข้าถึงจาก JavaScript (ไม่มีแฟล็ก `HttpOnly` เหมือนคุกกี้) ส่งผลให้ถูกขโมยได้ง่ายเมื่อเกิด XSS
5. **Clickjacking (UI Redressing Attacks):**  
   เว็บอันตรายนำเว็บจริงมาซ้อนทับในกรอบ `<iframe>` ที่โปร่งใส หลอกล่อให้ผู้ใช้คลิกปุ่มบนเว็บจริงโดยไม่รู้ตัว (เช่น ปุ่มกดโอนเงิน หรือปุ่มลบบัญชี)
6. **Malicious Browser Extensions & Plugins:**  
   ส่วนขยายเบราว์เซอร์ที่มีสิทธิ์สูงเกินจำเป็น (Over-privileged Extensions) สามารถดักฟังข้อมูลที่พิมพ์ลงในฟอร์ม, อ่านคุกกี้, หรือแทรกโฆษณาและสคริปต์อันตรายเข้าไปในหน้าเว็บทุกหน้าที่ผู้ใช้เปิด
7. **Memory Corruption & Engine Flaws (เช่น Use-After-Free, Heap Overflow):**  
   ช่องโหว่ระดับหน่วยความจำใน V8 Engine (Chrome) หรือ WebKit (Safari) ซึ่งเปิดทางให้ผู้โจมตีทำ **Remote Code Execution (RCE)** หรือ **Sandbox Escape** ออกมาควบคุมเครื่องคอมพิวเตอร์ของเหยื่อได้ผ่านการเปิดหน้าเว็บที่วางเพย์โหลดไว้
8. **Insecure SSL/TLS Certificate Handling & Mixed Content:**  
   เบราว์เซอร์ที่ยอมรับใบรับรองที่ไม่ถูกต้อง หรืออนุญาตให้โหลดสคริปต์/สไตล์ชีตผ่าน HTTP บนหน้าเว็บ HTTPS (Mixed Content) ทำให้เสี่ยงต่อการถูกดักฟังและดัดแปลงข้อมูล (Man-in-the-Middle)

---

### 5.2 รูปแบบการโจมตี Denial of Service (DoS/DDoS) และมาตรการป้องกัน

การโจมตีแบบ **Denial of Service (DoS)** หรือแบบกระจาย **(DDoS)** มุ่งเป้าทำให้บริการหยุดชะงักหรือไม่สามารถรองรับผู้ใช้งานปกติได้ โดย OWASP และสถาปัตยกรรมความมั่นคงปลอดภัยจำแนกรูปแบบการโจมตีออกเป็น 3 ระดับหลัก:

#### 1. รูปแบบการโจมตี Denial of Service (Modes of Attack)

| ระดับชั้น (Layer) | รูปแบบการโจมตี (Mode of Attack) | ลักษณะและกลไกการโจมตี |
|---|---|---|
| **Network & Transport Layer (L3/L4)** | **Volumetric Floods (UDP/ICMP Flood)** | ส่งปริมาณข้อมูลมหาศาลเพื่อทำให้แบนด์วิดท์ของระบบเครือข่ายเต็ม |
| | **Amplification / Reflection Attacks (DNS/NTP)** | ส่งคำขอขนาดเล็กโดยปลอม IP ต้นทางเป็นของเหยื่อ ไปยัง DNS/NTP Server เพื่อให้สะท้อนคำตอบขนาดใหญ่กลับไปถล่มเหยื่อ |
| | **SYN Flood** | ส่งแพ็กเก็ต TCP SYN อย่างต่อเนื่องโดยไม่ยอมส่ง ACK ยืนยัน ทำให้เซิร์ฟเวอร์ต้องจัดสรรหน่วยความจำคอยใน Backlog Queue จนทรัพยากรหมด |
| **State & Connection Exhaustion** | **Slowloris Attack** | เปิดการเชื่อมต่อ HTTP จำนวนมากแล้วส่ง Header หรือข้อมูลทีละนิดอย่างช้าๆ ทำให้ Connection Pool ของ Web Server เต็มและไม่รับลูกค้ารายใหม่ |
| | **R-U-Dead-Yet (R.U.D.Y.)** | ส่งข้อมูลผ่าน HTTP POST อย่างช้าๆ โดยกำหนด Content-Length สูงๆ เพื่อยึดเธรดของเซิร์ฟเวอร์ |
| **Application Layer (L7 DoS)** | **HTTP Request Flood (GET/POST Flood)** | ส่งคำขอ HTTP จำนวนมากตรงไปยัง URL ที่มีการประมวลผลหนัก เช่น ฟังก์ชันค้นหาฐานข้อมูลที่มีการ JOIN ซับซ้อน |
| | **ReDoS (Regular Expression DoS)** | ส่งสตริงที่กระตุ้นให้ Regex Engine ทำงานแบบ Catastrophic Backtracking จน CPU 100% |
| | **Hash Collision Attacks** | ส่งข้อมูล POST ที่แฮชแล้วเกิด Collision สูง ทำให้ Hash Table แปลงสภาพเป็น Linked List ส่งผลให้การค้นหาช้าลงอย่างมาก (O(n)) |
| | **XML Entity Expansion (Billion Laughs)** | ส่งไฟล์ XML ที่มี Nested Entity ซ้อนกันหลายชั้น เพื่อให้ Parser ขยายข้อมูลจนหน่วยความจำของเซิร์ฟเวอร์เต็มทันที |
| | **Resource / File Exhaustion** | ส่งคำขออ่านไฟล์สตรีมไม่สิ้นสุด (เช่น `/dev/random` ในข้อ 1b) หรือส่งไฟล์ขนาดใหญ่มากเกินไป (ในข้อ 1d) |

---

#### 2. มาตรการป้องกันและรับมือ (Preventive Measures)

1. **สถาปัตยกรรมเครือข่ายและระบบคลาวด์ (Cloud & Network Architecture):**
   - **DDoS Mitigation & Scrubbing Centers:** ใช้งานบริการ CDN และ DDoS Protection ระดับโลก (เช่น Cloudflare, AWS Shield, Akamai) เพื่อกระจายและกรอง Traffic ขยะก่อนถึง Origin Server
   - **Anycast Routing:** กระจายโหลด Traffic ไปยัง Data Center หลายแห่งทั่วโลก ลดผลกระทบของการรวมศูนย์การโจมตี
   - **Load Balancing & Horizontal Auto-Scaling:** กระจายคำขอไปยัง Web Server หลายเครื่อง และตั้งค่าให้ขยายขนาดอัตโนมัติเมื่อตรวจพบโหลดสูง
2. **การตั้งค่าระดับเครือข่ายและระบบปฏิบัติการ (Network & OS Hardening):**
   - **SYN Cookies:** เปิดใช้งาน TCP SYN Cookies เพื่อตอบสนองต่อ SYN Flood โดยไม่ต้องจัดสรรหน่วยความจำในตารางคิวสถานะ
   - **Connection & Rate Limiting:** กำหนดขีดจำกัดจำนวนการเชื่อมต่อต่อ IP (เช่น ด้วย `iptables`, `nftables` หรือโมดูล `limit_req` ของ Nginx)
   - **Ingress Filtering (BCP 38):** กรองแพ็กเก็ตที่มีการปลอมแปลง IP ต้นทาง (Anti-spoofing)
3. **การตั้งค่าระดับ Web Server และจัดการการเชื่อมต่อ (Server Configuration):**
   - **Timeout Constraints:** กำหนดค่า Request Timeout, Header Timeout และ Keep-Alive Timeout ให้สั้นลง (เช่น 5-10 วินาที) เพื่อตัดการเชื่อมต่อแบบ Slowloris โดยอัตโนมัติ
   - **Max Request / Payload Size:** กำหนดขนาดข้อมูลสูงสุดที่อนุญาตให้ส่งผ่านคำขอ (เช่น `client_max_body_size` บน Nginx หรือตัวแปร `MAX_UPLOAD_SIZE` ในข้อ 1d)
4. **การรักษาความปลอดภัยระดับ Application (Application Layer Protection):**
   - **Web Application Firewall (WAF):** ตรวจจับและสกัดกั้นเพย์โหลด L7 DoS, SQL Injection และ Bot Traffic ที่ผิดปกติ
   - **Safe Regular Expressions:** ตรวจสอบ Regex ไม่ให้มีโครงสร้างที่เกิด Catastrophic Backtracking และกำหนดขีดจำกัดเวลาประมวลผล (Regex Timeout)
   - **Query Optimization & Caching:** ออกแบบฐานข้อมูลให้มี Indexing ที่มีประสิทธิภาพ และใช้ In-memory Cache (เช่น Redis) เพื่อรองรับข้อมูลที่ถูกเรียกดูบ่อยๆ ไม่ให้กระทบฐานข้อมูลหลัก
   - **CAPTCHA & Proof of Work:** บังคับให้ผู้ใช้ยืนยันตัวตนด้วย CAPTCHA ในหน้าที่มีการคำนวณหนัก หรือมีการร้องขอซ้ำๆ ผิดปกติ

---

## 6. สรุปภาพรวมหลักการ Secure by Design

| ข้อแบบฝึกหัด | ประเด็นความมั่นคงปลอดภัย | ผลกระทบตามหลัก CIA Triad | กลไกการป้องกัน (Mitigation Mechanism) |
|---|---|---|---|
| **Ex 1(a)** | Slowloris / Incomplete Request | **Availability (A)** | ตั้งค่า Socket Timeout, สถาปัตยกรรม Asynchronous I/O หรือ Multi-threading |
| **Ex 1(b)** | Device Files (`/dev/random`) & Path Traversal | **Availability (A)**, **Confidentiality (C)** | `os.path.realpath` ป้องกัน Traversal, `os.path.isfile` กรองเฉพาะ Regular File |
| **Ex 1(c)** | ไม่มีบันทึก Audit Trail | **Non-repudiation**, **Traceability** | ฟังก์ชัน `log_client()` บันทึก Timestamp, Client IP/Port, Request และ Status ลง `server.log` |
| **Ex 1(d)** | Insecure PUT / File Upload / Defacement | **Integrity (I)**, **Confidentiality (C)**, **Availability (A)** | Canonical Path, ตรวจสอบ Content-Length, จำกัดขนาดไฟล์, กำหนดสิทธิ์ Authorization |
| **Ex 2** | Web Server & Web Application Hardening | **Confidentiality (C)**, **Integrity (I)**, **Availability (A)** | Least Privilege, Firewall, TLS 1.3, Input Validation, Prepared Statements, Security Headers |
| **Ex 3** | Cross-Site Scripting (XSS) | **Integrity (I)**, **Confidentiality (C)** | Output Encoding, Content Security Policy (CSP), คุกกี้แฟล็ก `HttpOnly`, `Secure` |
| **Ex 4** | Phishing & Pharming | **Confidentiality (C)**, **Integrity (I)** | FIDO2/WebAuthn Hardware MFA, SPF/DKIM/DMARC, DNSSEC, DoH/DoT, HTTPS/HSTS |
| **Ex 5** | Browser Flaws & Denial of Service (DoS) | **Availability (A)**, **Confidentiality (C)** | Cloud DDoS Scrubbing, WAF, Rate Limiting, SYN Cookies, Safe Regex, Caching |
