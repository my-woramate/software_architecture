# K6 Load Testing Tutorial - Lab Exercises

โฟลเดอร์นี้รวบรวมแบบฝึกหัดการทำ Load Testing ตามเอกสาร `docs.md` (Grafana k6):

## ไฟล์ในโฟลเดอร์นี้
- [`script.js`](file:///workspaces/software_architecture/testing_microservices/main/script.js): สคริปต์พื้นฐานตามหัวข้อ **Running k6**
- [`load_test.js`](file:///workspaces/software_architecture/testing_microservices/main/load_test.js): สคริปต์แบบกำหนด Options (10 VUs, 10s), Checks, และ Thresholds
- [`summary.json`](file:///workspaces/software_architecture/testing_microservices/main/summary.json): ผลลัพธ์การรันแบบ export ตามหัวข้อ **Results output**

---

## 1. คำสั่งรันสคริปต์พื้นฐาน (Running k6)
```bash
k6 run script.js
```
หรือรันแบบระบุ VUs และ Duration ผ่าน CLI:
```bash
k6 run --vus 10 --duration 10s script.js
```

---

## 2. การรันพร้อมตรวจสอบ Checks และ Thresholds
```bash
k6 run load_test.js
```

---

## 3. การ Export ผลลัพธ์ (Results Output)
Export สรุปผลลัพธ์เป็นไฟล์ JSON:
```bash
k6 run --summary-export=summary.json load_test.js
```
