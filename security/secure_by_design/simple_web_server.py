#!/usr/bin/env python3
"""
simple_web_server.py -- Activity 7, Chapter 7 (Software Security)
"Computer Security: The Foundations", Krerk Piromsopa, Ph.D.
https://www.cp.eng.chula.ac.th/~krerk/books/ComputerSecurity/

This server is DELIBERATELY INSECURE.  It is the starting point for the
activity, not a finished program: a single connection blocks all others
(denial of service), there is no access control (path traversal, information
disclosure, tampering), and nothing is logged (no non-repudiation).  Hardening
it is the exercise.

Do not deploy this on a network you do not control, and never in production.

Run it with:  python3 simple_web_server.py
then place an index.html beside it and open http://localhost:8080/index.html
"""

import os
import socket
from datetime import datetime

PORT = 8080
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
LOG_FILE = os.path.join(BASE_DIR, 'server.log')
MAX_UPLOAD_SIZE = 2 * 1024 * 1024  # จำกัดขนาดอัปโหลด 2 MB เพื่อป้องกัน Disk/Memory Exhaustion DoS

def log_client(addr, request_line, status_code):
    """
    Exercise 1(c): บันทึกข้อมูล client เมื่อมีการเชื่อมต่อลงใน log file
    เพื่อตอบสนองคุณสมบัติ Non-repudiation และ Auditability
    """
    timestamp = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    client_ip = addr[0] if addr else 'Unknown'
    client_port = addr[1] if addr else 'Unknown'
    log_entry = f"[{timestamp}] Client {client_ip}:{client_port} - \"{request_line}\" - Status {status_code}\n"
    print(log_entry.strip())
    with open(LOG_FILE, 'a', encoding='utf-8') as f:
        f.write(log_entry)

def serve_file(conn, pathname, addr, request_line):
    # ปรับ path โดยตัด slash ข้างหน้าทั้งหมดออก และถ้าไม่มีชื่อไฟล์ให้เป็น index.html
    pathname = pathname.lstrip('/')
    if pathname == '':
        pathname = 'index.html'

    # หา Canonical Absolute Path ที่แท้จริงของไฟล์
    safe_path = os.path.realpath(os.path.join(BASE_DIR, pathname))

    # Guard 1: ป้องกัน Path Traversal / หลุดออกไปนอกโฟลเดอร์เว็บ
    if not (safe_path == BASE_DIR or safe_path.startswith(BASE_DIR + os.sep)):
        conn.sendall(b"HTTP/1.0 403 Forbidden\r\n\r\n403 Forbidden: Access Denied\r\n")
        log_client(addr, request_line, 403)
        return

    # Guard 2 (ข้อ b): ป้องกัน Special Device Files เช่น /dev/random (ต้องเป็น regular file เท่านั้น)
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

def store_file(conn, pathname, addr, request_line, headers, rfile):
    """
    Exercise 1(d): รองรับการอัปโหลดไฟล์ผ่าน HTTP PUT
    - ป้องกัน Path Traversal
    - ตรวจสอบ Content-Length และจำกัดขนาดเพื่อป้องกัน DoS
    """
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

    # Guard 2: ตรวจสอบขนาด Content-Length เพื่อป้องกัน Memory/Disk Exhaustion (DoS)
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

def process_request(conn, addr):
    try:
        rfile = conn.makefile('rb')
        first_line = rfile.readline().decode('utf-8', errors='replace')
        if not first_line:
            log_client(addr, "-", 400)
            conn.close()
            return

        request_line = first_line.strip()
        parts = request_line.split()
        if len(parts) < 2:
            conn.sendall(b"HTTP/1.0 400 Bad Request\r\n\r\n")
            log_client(addr, request_line, 400)
            conn.close()
            return

        command = parts[0].upper()
        pathname = parts[1]

        # อ่าน HTTP Headers
        headers = {}
        while True:
            line = rfile.readline().decode('utf-8', errors='replace')
            if not line or line in ('\r\n', '\n', ''):
                break
            if ':' in line:
                k, v = line.split(':', 1)
                headers[k.strip().lower()] = v.strip()

        if command == 'GET':
            serve_file(conn, pathname, addr, request_line)
        elif command == 'PUT':
            store_file(conn, pathname, addr, request_line, headers, rfile)
        else:
            conn.sendall(b"HTTP/1.0 501 Not Implemented\r\n\r\n")
            log_client(addr, request_line, 501)
    except Exception as e:
        log_client(addr, f"Error: {e}", 500)
    finally:
        conn.close()

def run():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as server:
        server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        server.bind(('', PORT))
        server.listen(5)
        print(f"Server started on port {PORT}. Logging to {LOG_FILE}...")
        while True:
            conn, addr = server.accept()
            process_request(conn, addr)

if __name__ == '__main__':
    run()
