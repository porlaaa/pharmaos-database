# PharmaOS PostgreSQL

ติดตั้งด้วย `npm.cmd ci --ignore-scripts` แล้วรัน `npm.cmd test` บน Windows x64 ด้วย Node 22.18 จากราก repo นี้ ดู [ERD](docs/database-erd.md) และ [พจนานุกรมข้อมูล](docs/database-dictionary.md)

[ตรวจ RDS จาก EC2](https://github.com/porlaaa/pharmaos/blob/main/docs/database-security.md) · [การทดสอบ](https://github.com/porlaaa/pharmaos/blob/main/docs/database-testing.md) · [แผนเปลี่ยนระบบ](https://github.com/porlaaa/pharmaos/blob/main/docs/database-migration-plan.md)

schema.sql คือแบบเป้าหมายสำหรับฐานเปล่าเท่านั้น แก้ scripts/model.txt และ SQL ใน functions, triggers, views แล้วรัน python scripts/build.py จากรากของ repo ฐานข้อมูล ตามด้วย npm.cmd test เพื่อสร้างเอกสารจาก catalog จริงในเครื่อง ห้ามรันไฟล์ bootstrap, migrations/local หรือ seeds กับ RDS

inspect.sql ใช้ psql และต้องวาง catalog.sql ในโฟลเดอร์เดียวกัน สคริปต์จำกัดเวลา lock 2 วินาทีและ statement 20 วินาที ใช้ REPEATABLE READ READ ONLY แล้ว ROLLBACK หากขาดข้อความ Inspection complete ให้ถือว่าไม่สำเร็จ

estimated_rows เป็นค่าสถิติ อาจล้าสมัยหรือว่าง ตัวเลือก exact_counts=on อ่านแต่ละตารางจริงแยก partition โดยไม่รวมแถวลูกซ้ำ ข้าม foreign tables และตารางที่ไม่มีสิทธิ์ ค่าขึ้นกับ RLS การอ่านทุกตารางใช้ I/O และถือ ACCESS SHARE จนจบ transaction จึงควรใช้ช่วงงานเบา จำนวนแถวไม่ได้แยกข้อมูลทดสอบจากข้อมูลจริง

รายงานอยู่ใน reports ซึ่งถูกละเว้นจาก Git ห้ามส่งนิยาม check หรือ index ดิบสู่ภายนอกเพราะอาจมีค่าภายใน
