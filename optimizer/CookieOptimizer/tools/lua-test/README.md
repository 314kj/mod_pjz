# เทส Lua ของม็อด Cookie Slicer นอกเกม

```
pip install lupa
python3 -I run.py
```

- เช็คคงที่: ทุกไฟล์ Lua ของม็อด compile เป็น Lua 5.1, key ข้อความ (`UI_CookieSlicer_*`) ที่ Lua เรียกมีครบทั้ง EN / TH,
  สองภาษามี key และ `%1 %2 …` ตรงกัน, sandbox option ทุกตัวมีชื่อ + tooltip และถูกอ่านใน Lua
- `test_minute*.lua` Cookie Minute Spread · `test_errors.lua` ตัวเตือน error รัว + ข้อความ "สุขภาพเกม" (รัน 2 รอบ: EN, TH)
- `prelude.lua` ตัวแทนของเกม (Events, นาฬิกา, ไฟล์ใน Zomboid/Lua, getText จากไฟล์แปลจริง)

รันชุดเดียวกันบน Lua ของเกมเอง (Kahlua ใน `projectzomboid.jar`) + ให้ compiler ของเกม compile ทุกไฟล์:

```
PZ_JAR=<projectzomboid.jar ที่ลบลายเซ็นแล้ว> PZ_COMPILE_JAR=<ดู client-helper/build.sh> \
JAVA25=<java 25> PZ_STDLIB_DIR=<โฟลเดอร์ที่มี stdlib.lua ของเกม> python3 -I run.py
```
