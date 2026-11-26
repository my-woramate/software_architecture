import http from 'k6/http';
import { check, sleep } from 'k6';

// 1. กำหนด Options: จำนวน Virtual Users (VUs) และระยะเวลาทดสอบ
export const options = {
  vus: 10,
  duration: '10s',
  thresholds: {
    // 95% ของ request ต้องตอบกลับภายใน 2000ms
    http_req_duration: ['p(95)<2000'],
    // อัตราการเกิด error ต้องน้อยกว่า 1%
    http_req_failed: ['rate<0.01'],
  },
};

export default function () {
  // ยิง HTTP GET request ไปยัง endpoint ทดสอบ
  const res = http.get('https://test.k6.io');

  // ตรวจสอบผลลัพธ์ (Checks)
  check(res, {
    'status is 200': (r) => r.status === 200,
    'body size > 0': (r) => r.body.length > 0,
  });

  sleep(1);
}
