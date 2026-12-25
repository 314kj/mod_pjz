# Cookie Slicer Helper — java agent ฝั่งผู้เล่น (ไม่บังคับ)

ตัวช่วยของม็อด **Cookie Slicer** ให้หน้าต่าง Slicer ในเกมเห็นสิ่งที่ Lua มองไม่เห็น + ปรับ RAM เกมแบบกดปุ่มเดียว
ไม่แก้ไฟล์เกมบนดิสก์ (ยกเว้น Setup กด 1 ซ่อม ProjectZomboid64.json แบบมี backup) · แก้คลาสเกมในหน่วยความจำ
(shader 1.1.0, กล่องหน้าโหลด 1.2.0, เร่งเกม 1.3.0: 5 คลาส, ขับรถลื่น / ซอมบี้ 3D 1.4.0: 2 คลาส, กันเด้งห้องเก่า 1.5.0: 1 คลาส) ถ้าเกมอัปเดตแล้วหาจุดไม่เจอ = คลาสนั้นใช้โค้ดเกมเดิม

## 1.8.0 (25 ธ.ค., ม็อด 1.10.0) เข้าเซิฟไวขึ้น

สวิตช์เดียวในหน้าต่าง ("เข้าเซิฟไวขึ้น") · ปิด: `join.txt` (`fast=0`) ข้าง jar หรือคำขอ `join=0` · มี Chad Optimizer = ของเราหลบ (`aside` มี `join`)

- **ไอเทม Workshop พร้อมกัน** (`JoinPatcher` / `JoinHooks`): `ConnectToServerState.WorkshopUpdate` เดินรายการจากบนลงล่างและหยุดที่ตัวแรกที่ยังไม่พร้อม
  Steam จึงถูกขอทีละตัว แต่ละตัวมีช่วงรอคงที่ก่อนเริ่มโหลดจริง · จุด `ArrayList.size()` 1 จุดในเมธอดนั้นถูกชี้มาที่เรา แล้วเราเรียก `update()`
  ของเกมเองให้ไอเทมถัดไปด้วย (รอ Steam พร้อมกันได้ไม่เกิน 6 ตัวนอกจากตัวของเกม) · ทุกตัวยังเดินขั้นของเกมครบ (subscribe → download → ตรวจเวอร์ชัน)
  ตัวที่กำลังโหลดไม่ถูกแตะ (Steam แจ้งตัวมันเอง) · มีตัวล้ม = หยุดแตะทั้งหมด เกมแสดง error ของมันเอง · ผิดคาด = ปิดตัวเองทั้งเกมนั้น
  - ไม่เจอจุดนั้นพอดี 1 ครั้ง = ไม่แตะคลาส
  - ที่ยังยืนยันไม่ได้นอกเกม: Steam ตัวจริงจะซ้อนช่วงรอของหลายไอเทมให้หรือไม่ (ถ้าไม่ซ้อน ผลคือเท่าเดิม ไม่ช้าลง: เทส R2)
- **อ่านไฟล์ม็อดรอไว้** (`Warm`): หลังเข้าเซิฟสำเร็จ จดโฟลเดอร์ของม็อดที่เซิฟใช้ (+ โฟลเดอร์เกม) ลง `warm.txt` · เปิดเกมครั้งหน้า พอถึงเมนูหลัก
  thread ความสำคัญต่ำ 2 ตัวอ่านไฟล์ข้อความเล็กของโฟลเดอร์เหล่านั้นทิ้ง 1 รอบ ตามลำดับที่เกมจะใช้ (`media/scripts`, `AnimSets`, `actiongroups`, `lua`;
  `.lua .txt .xml .json` ไม่เกิน 2 MB ต่อไฟล์ รวมไม่เกิน 1.5 GB) เพื่อให้ Windows มีไฟล์อยู่ในหน่วยความจำแล้วตอนเกมขอ · อ่านอย่างเดียว ไม่เก็บ ไม่แก้
- **จับเวลาเข้าเซิฟ** (`JoinTimer`, ป้อนจาก `ConsoleWatch`): ช่วง steam / workshop / scripts / files / lua / world / assets จากบรรทัด log ของเกมเอง
  → `Zomboid/Lua/CookieSlicer_join.txt` (รอบล่าสุด) + `CookieSlicer_joins.txt` (30 รอบล่าสุด บรรทัดละรอบ) · ระหว่างเข้าเซิฟ ช่วงที่อยู่ถูกเขียนลงไฟล์ diag
  (`stage`, `stage_t`) และกล่องหน้าโหลด "โหลดนานกว่าปกติ" บอกชื่อช่วง + กี่นาที
  - ไฟล์ pc: `join_hook`, `join_fast`, `join_warm`, `join_warm_files`
- เทส: `FastJoinTest` F1-F6 (ตัวจับเวลา, ประวัติ, ไอเทมจำลอง, อ่านรอไว้, จุดใน `ConnectToServerState` ตัวจริงเจอ 1 ครั้ง + ผ่าน bytecode check บน Java 25,
  DebugLog จริงของการเข้าเซิฟ: ผลรวมตรงกับเวลาใน log) · `RealJoinTest` R1-R5: โค้ดไอเทม Workshop ตัวจริงของเกม (`ConnectToServerState$WorkshopItem`)
  กับ Steam จำลอง (`test/real/zombie/core/znet/SteamWorkshop.java`): ผลสุดท้ายเหมือนวิธีของเกมทุกกรณี (พร้อมครบ / Steam ปฏิเสธ / โหลดล้ม / เวอร์ชันไม่ตรง),
  Steam ถูกขอไอเทมละครั้งเท่าเดิม, ไม่เกิน 7 ตัวพร้อมกัน · ยังไม่ได้ลองในเกมจริงกับ Steam จริง

## 1.7.0 (22 ธ.ค., ม็อด 1.7.0)

- **ข้ามหน้าโลโก้** (`LogoPatcher` / `LogoHook`): `TISLogoState.update` ถาม `Mouse.isLeftDown()` ทุกเฟรม (ผู้เล่นคลิก = ออกจากหน้าโลโก้)
  จุดนั้น 1 จุดถูกชี้มาที่เรา ตอบ "คลิกแล้ว" ทันที เกมจึงออกทางเดิมของมันเอง · ไม่เจอจุดนั้นพอดี 1 ครั้ง = ไม่แตะคลาส
  - ปิด: `logo.txt` (`logo=0`) ข้าง jar หรือคำขอ `logo=0` · มี Chad Optimizer (ข้ามโลโก้เองอยู่แล้ว) = ของเราหลบ (`aside` มี `logo`)
  - ไฟล์ pc: `logo_skip` (on / off / aside / wait / failed: …), `boot_ms` (ตัวช่วยเริ่ม → ถึงหน้าโลโก้ = เวลาที่เกมใช้เปิดตัวเอง)
  - ส่วนที่เหลือของ "เปิดเกมเร็วขึ้น" (cache ของ Lua / texture) ไม่ได้ทำ: ต้องแก้การโหลดของเกมลึก และยังไม่มีตัวเลขว่าเวลาไปอยู่ตรงไหน
    `boot_ms` คือตัวเลขแรกที่จะบอก
- **ตัวเก็บกวาด RAM (GC) เลือกได้** (`GcChoice`, `run.ps1`, `run.sh`): เกมบน Windows 10+ ใช้ ZGC (ใน `ProjectZomboid64.json`)
  สวิตช์ในหน้า Speed Slicer เขียน `gc.txt` (`gc=g1`) · เปิดเกมครั้งหน้า start script เติม `-XX:-UseZGC -XX:+UseG1GC -XX:MaxGCPauseMillis=40`
  - ต้องมี `-XX:-UseZGC` นำหน้า: `+UseG1GC` เฉยๆ คู่กับ `+UseZGC` ของเกม = Java ไม่ยอมเริ่ม ("Multiple garbage collectors selected")
  - กันเกมเปิดไม่ขึ้น: script วาง `gc_try.txt` ก่อนเปิดด้วย G1 ตัวช่วยลบทิ้งทันทีที่เริ่ม (= Java เริ่มได้) · ครั้งถัดไปถ้าไฟล์ยังอยู่
    = ครั้งก่อนเปิดไม่ขึ้น → กลับเป็นของเกมเอง เขียน `gc=default` + `note=failed` (หน้า Slicer บอกผู้เล่น) · ใช้เฉพาะตอนมีตัวช่วย
  - ค่าเริ่มต้น = ของเกมเอง (ZGC): `RamTune` ของเราทำงานกับ ZGC เท่านั้น · G1 = ใช้ CPU / RAM น้อยกว่า แต่หยุดเกมแวบหนึ่งทุกรอบ
    เหมาะกับเครื่อง 4 คอร์ลงมา ยังไม่มีตัวเลขเทียบจากเครื่องผู้เล่นจริง
  - ไฟล์ pc: `gc` (ที่ใช้อยู่), `gc_next`, `gc_start_note`, `gc_ms_per_min` (มีอยู่เดิม)
- เทส: `BootTest` G1-G7, L1-L3 (ไม่ต้องมีเกม) · P1-P3 จุดใน `TISLogoState` ตัวจริงเจอ 1 ครั้ง เปลี่ยน 1 byte · R1-R3 บน Java 25:
  คลาสที่แก้แล้วผ่าน bytecode check และ `update()` 1 ครั้งออกจากหน้าโลโก้ทางเดียวกับการคลิก · start script Linux รันจริงกับ Java 25
  (json มี `+UseZGC` → ได้ G1, ครั้งที่ไฟล์ try ค้าง → กลับของเกมเอง) · `run.ps1` ไม่ได้รัน (ไม่มี PowerShell ในเครื่องเทส) อ่านเทียบกับ run.sh เท่านั้น

## 1.6.0 (22 ธ.ค., ม็อด 1.6.0)

หน้า **Speed Slicer** มีบล็อกใหม่ "สุขภาพเกม" (ทุกคนเห็น) · ไม่มีคลาสเกมถูกแก้เพิ่ม · เทสกับ `projectzomboid.jar` 42.23.0

- **`StallWatch`** ใครทำเกมค้าง: เธรดของเราเองอ่านตัวนับเฟรมของเกม (`IsoCamera.frameState.frameCount`, เกมเพิ่มใน
  `GameWindow.render` / `frameStep`) ทุก 50 ms · นิ่ง ≥ 0.5 วิ ตอนอยู่ในโลก → ดูเธรดหลัก (Java stack + Lua ที่กำลังรัน:
  `LuaManager.thread.currentCoroutine` → call frame → `Prototype.origin` (ไฟล์ / mod id) + บรรทัดจาก `lines[pc-1]`)
  ทุก 250 ms ไม่เกิน 12 ครั้ง จนภาพขยับ → 1 รายการ: นานเท่าไหร่, ม็อด, `ไฟล์:บรรทัด < ผู้เรียก`, ส่วนของเกม
  - เกมลื่น = อ่านเลข 1 ตัว 20 ครั้งต่อวิ บนเธรดของเรา ไม่แตะเธรดหลักเลย
  - ไม่นับ: เมนู / จอโหลด, 120 เฟรมแรกหลังเข้าโลก, นิ่งเกิน 2 นาที (เครื่องหลับ / ออกจากเกม), จบนอกโลก
  - อ่าน Lua จากอีกเธรดโดยไม่หยุดเกม: ทุกการอ่านมี try/catch อ่านพลาด = รายการนั้นไม่มีชื่อม็อด (มีแต่ส่วนของเกม)
  - ไฟล์ `Zomboid/Lua/CookieSlicer_stalls.txt` (40 ครั้งล่าสุด ใหม่สุดก่อน; ชื่อไฟล์เริ่มที่ `media/lua/` ไม่มีโฟลเดอร์ผู้ใช้)
    · ไฟล์ pc: `stall_watch` (on / wait / off / failed: …), `stalls`, `stall_worst_ms`, `stall_total_ms`, `stall_last_ms`,
    `stall_last_mod`, `stall_top` (`ชื่อ:ครั้ง:ms,...`) · log เกม 30 บรรทัดแรก `[CookieSlicerHelper] freeze …`
  - ปิด: `stall=0` ใน `stall.txt` ข้าง jar หรือคำขอ `stall=0` · เกมอัปเดตแล้ว field หาย = ปิดตัวเอง (`failed: …`) เกมเล่นปกติ
  - ข้อจำกัด: ทั้ง JVM หยุด (เก็บกวาด RAM นาน) เธรดเราก็หยุดด้วย → ได้ดูแค่ครั้งเดียวตอนกลับมา (`n=1` = เชื่อได้น้อย)
- **`Others`** มีตัวเร่งอื่นในเกมเดียวกัน: ดูชื่อ jar ของ `-javaagent` ทุกตัว (JVM arguments + `JAVA_TOOL_OPTIONS`) และคลาส
  `chad.boot.*` / `chad.agent.*` (ตอนเริ่ม + 20 วิ + 90 วิ สำหรับตัวที่ถูกโหลดทางอื่น) · อ่านแค่ชื่อ ไม่อ่าน / ไม่แก้ของเขา
  - Chad Optimizer → ของเราหลบ `speed` (event, error ซ้ำ, รายการ entity), `smooth` (แมพต่อเฟรม, ซอมบี้ 3D), `loadbox` (กล่องจอโหลด)
  - PZ4CPU → หลบ `smooth` (เขาแก้คิวที่ตัวจำกัดเวลาแมพของเราอ่าน)
  - เจอตอนเริ่ม = ไม่แก้คลาสส่วนนั้นเลย · เจอทีหลัง = สลับเป็นวิธีของเกมทันที (hook เดิมยังอยู่) · ที่เหลือ (ตัวเลข, RAM, shader,
    กันเด้งห้อง, ตัวจับเกมค้าง) ทำงานปกติ
  - ผู้เล่นเลือก "ให้ทำงานคู่กัน" ได้: คำขอ `keep_mine=1` → `others.txt` (`keep=1`) ข้าง jar
  - ไฟล์ pc: `other_agents`, `others` (chad / pz4cpu), `others_keep`, `aside`
- เทส: StallTest (ไม่ต้องมีเกม: การนับ, ไฟล์, เธรดจริงที่หยุดจริง 0.9 วิ, สวิตช์, ตัวเร่งอื่น / ใครหลบ / keep) + กับคลาสจริงบน Java 25:
  field ที่อ่านมีอยู่, ม็อด Lua ที่ค้างบน Kahlua จริงถูกบอกชื่อพร้อมไฟล์และบรรทัด (ทั้งแบบมี mod id และจาก path), ครบวงจร 1 รายการ
  · เปิด jar จริงเป็น `-javaagent` คู่กับ agent จำลองชื่อ `ChadBoot.jar` (คลาสเปล่าของเราเอง): หลบครบ 3 ส่วน, เดี่ยวๆ = ทำงานปกติ
- ยังไม่ได้เทสในเกมจริง และยังไม่เคยรันคู่กับ Chad Optimizer / PZ4CPU ตัวจริง

## run.ps1 แก้ (15 พ.ย., ม็อด 1.4.2, helper ยัง 1.5.0)

เกมไม่เปิด (PowerShell แวบแล้ว Steam กลับเป็น "เล่น") สำหรับคนที่ไม่มี launch option ของตัวเอง:
Steam ส่งมาแค่ path ของ exe ตัวเดียว → `Get-RawArgs` คืนรายการ 1 ตัว แล้ว PowerShell คลายเป็นข้อความเฉยๆ
→ `$cmd[0]` = ตัวอักษรแรก (`C`) → `& 'C'` ไม่ใช่โปรแกรม (เป็นตั้งแต่ run.ps1 ของ 14 พ.ย. เช้า ใครกด Setup 1 หลังจากนั้นโดน)
· แก้: `return ,@(...)` ให้เป็นรายการเสมอ
· เทส `test/run_ps1_test.ps1` (Windows PowerShell 5.1 แบบที่ Steam เปิด): exe ตัวเดียว / path มีช่องว่าง / มี option
(`-agentlib:zbNative` ต้องถึงเกมทั้งก้อน) / exit code / มี jar = `-javaagent=client` + RAM savers / ไม่มี jar = ไม่มี agent
· ตัวเก่า FAIL 3 (ทุกเคส exe ตัวเดียว) ตัวใหม่ผ่าน 8/8 · ผู้เล่นที่โดน: อัพม็อดแล้วกด Setup 1 อีกครั้ง (copy run.ps1 ใหม่)

## 1.5.0 (14 พ.ย.)

กันเกมเด้งกลับเมนู `IsoRoom.hasLightSwitches` "this.def is null" ตอนมีคนสร้าง / รื้อของใกล้ๆ (เปิดตลอด ไม่มีสวิตช์)

- ต้นเหตุ (โค้ดเกม 42.22): มีคนสร้าง / รื้อในเซลล์ → client สร้างห้องของตึกที่ผู้เล่นสร้างทั้งเซลล์ใหม่
  (`WorldRegionToMetaGrid.clientProcessBuildings`, ตึกที่ paste ด้วย Building Clipboard นับด้วย) ห้องเก่าถูกล้าง (def = null)
  แมพชิ้นที่กำลังโหลดตอนนั้นยังชี้ช่องไปที่ห้องเก่า → `IsoChunk.loadInMainThread` → `IsoLightSwitch.chunkLoaded`
  ถาม `hasLightSwitches()` ทุกช่องที่มีห้อง → อ่าน def → เด้ง (Lua `LoadGridsquare` มาทีหลังจุดนี้ ม็อดแก้ไม่ทัน)
- **`RoomPatcher` / `RoomHooks`**: `IsoLightSwitch.chunkLoaded`: `IsoGridSquare.getRoom()` ×1 → `RoomHooks.lightsRoom`
  (ต้องเจอครบ ไม่งั้นใช้โค้ดเกมเดิม + ไฟล์ pc `room_failed`)
  - ห้องปกติ / ไม่มีห้อง: คำตอบเดิมของเกม ไม่แตะช่อง
  - ห้อง def = null: ชี้ช่องไปห้องที่แมพมีตรงนั้นตอนนี้แบบ `IsoChunk.assignRoom` ของเกม (`setRoomID` จาก `getRoomAt(x, y, z)`)
    + `addSquare` แบบตอนโหลด · ไม่มีห้องแล้ว = ไม่มีห้อง (id -1) · ซ่อมพัง = ข้ามไฟห้องของช่องนั้น (โค้ดเกมจะเด้งอยู่แล้ว)
  - ไม่ recalc ช่องข้างๆ (เกมเพิ่งทำตอนโหลดชิ้นนั้น)
  - log เกม 20 บรรทัดแรก `[CookieSlicerHelper] room fix: cleared room at x,y,z -> ...`
  - ไฟล์ pc: `room_classes` (1/1), `rooms_fixed`, `rooms_gone`, `rooms_fix_failed`
- เทส: RoomTest (คลาสจริง: เจอ 1 จุด, เปลี่ยน 3 ไบต์, ของเดิมหาย) · RealRoomTest (Java 25 ของเกม: ผ่าน verifier;
  `chunkLoaded` บน IsoChunk / IsoGridSquare / IsoRoom / IsoMetaGrid จริง: โค้ดเกมเด้ง NPE "this.def is null" เหมือนในเกม,
  ตัวที่ patch ไม่เด้ง + ช่องชี้ห้องจริง + chunk ได้ไฟห้อง; ห้องที่เกมยังไม่ได้สร้าง = เกมสร้างให้ (IsoRoom + IsoBuilding + ไฟ);
  ห้องหายจากแมพ = ไม่มีห้อง; ห้องปกติ / ไม่มีห้อง = ผลเท่าเกม)
- ข้อจำกัด: ผู้เล่นที่ไม่ลงตัวช่วยยังเด้งได้ · ห้องที่ถูกซ่อม สวิตช์ไฟยังผูกกับห้องเก่า (กดสวิตช์หนึ่งแล้วสวิตช์อื่นในห้องเดียวกันอาจไม่ตาม
  จนโหลดใหม่ ไม่เด้ง) · ช่องที่ห้องหายไปแล้วอาจนับเป็นในร่มจนเกม recalc ช่องนั้น · ยังไม่ได้เทสในเกมจริง

## 1.4.0 (13 พ.ย.)

หน้า **Speed Slicer** มีเพิ่ม 2 อย่าง

- **`SmoothPatcher` / `SmoothHooks`** (ต้องเจอครบตามจำนวน ไม่งั้นคลาสนั้นใช้โค้ดเกมเดิม + ไฟล์ pc `smooth_failed`):
  - `IsoChunkMap.updateInternal`: `IsoChunk.loadGridSquare.size()` ×1 / `.poll()` ×1 → **ขับรถลื่น**
    เกมทำแมพชิ้นที่มาถึงแล้ว `1 + 3 × รอ / ความกว้างแมพ` ชิ้นต่อเฟรม ไม่ดูเวลา → ขับเร็วได้ ~14 ชิ้นในเฟรมเดียว
    ตอนนี้ทำครบ `chunk_ms` (ค่าเริ่ม 4 ms) แล้วคิวตอบ "ว่าง" ที่เหลือของเฟรม: ชิ้นที่เหลือรอเฟรมถัดไป ลำดับเดิม
    · อย่างน้อย 1 ชิ้นต่อเฟรม ไม่เกินจำนวนที่เกมทำ · คิวเกมไม่มีเพดาน (Integer.MAX_VALUE) ไม่มีชิ้นหาย
    · ชิ้นที่ unload ระหว่างรอ เกมเอาออกจากคิวเอง (`removeFromWorld`) · หน้าโหลด (ไม่ใช่ IngameState) = วิธีเกม
  - `IsoWorld.sceneCullZombies`: `sipush 510; if_icmpge` ×1 → **ซอมบี้ 3D** (510 ค่าเกม / 300 / 200 / 150)
    เกมเรียงซอมบี้บนจอตามความสำคัญ (ใกล้สุดก่อน) ตัวที่เกินจำนวนถูกถอดโมเดล 3D แล้ว `IsoGameCharacter.render`
    วาดเป็นภาพแบน (`renderTextureInsteadOfModel`) ไม่ได้หายจากจอ · AI / ตำแหน่ง / เซิฟ ไม่แตะ
  - `ClassPatch` เพิ่มการแก้แบบ `sipush n` → `invokestatic ()I` (3 ไบต์เท่ากัน) เฉพาะเมื่อ opcode ถัดไปตรง
  - เปลี่ยนในหน้าต่าง → มีผลทันที + จำใน `smooth.txt` ข้าง jar (`chunk_ms=0` = วิธีเกม)
  - ไฟล์ pc: `smooth_classes` (2/2), `chunk_ms`, `zombies3d`, `chunks_done`, `chunks_waited`, `chunk_frames_cut`, `smooth_note`
- คำขอใหม่ใน `CookieSlicer_request.txt`: `chunk_ms=0|2..16`, `zombies3d=510|300|200|150`
- เทส: SmoothTest (ลูปเดียวกับเกม ชิ้นละ 3 ms: เฟรมยาวสุด 42 → ~6 ms, ครบ 60 ชิ้นลำดับเดิม, ไม่เกินจำนวนเกม,
  หน้าโหลด / ปิด = เท่าเกม; คลาสจริง: เจอครบ, เปลี่ยน 6 + 3 ไบต์, ของเดิมหายหมด) · RealSmoothTest (Java 25 ของเกม
  โหลด IsoChunkMap / IsoWorld ที่ patch แล้วผ่าน verifier)
- ยังไม่ได้เทสในเกมจริง

## 1.3.0 (12 พ.ย.)

ของเดียวกับที่เซิฟใช้ (Cookie Slicer v5/v6) มาไว้ที่เครื่องผู้เล่น + ปุ่มอัดการทำงาน — หน้าใหม่ **Speed Slicer** ในหน้าต่าง

- **`SpeedPatcher` / `SpeedHooks`** ชี้การเรียกในเกม 10 จุด 5 คลาส (ต้องเจอครบตามจำนวน ไม่งั้นคลาสนั้นใช้โค้ดเกมเดิม + ไฟล์ pc `speed_failed`):
  - `Event.trigger` get ×2 / contains ×2 → `FastEvents`: ดูช่องที่เพิ่งเรียกก่อนไล่หาทั้งรายการ (คำตอบเหมือน `contains` เสมอ)
  - `KahluaThread.flushErrorMessage` + `ExceptionLogger.logException` → `LogThrottle`: error เดิมพิมพ์เต็ม 3 ครั้ง แล้วบรรทัดสั้นทุก 100
    (ตัวนับ error / popup ของเกมไม่แตะ)
  - `EntityBucket.updateMembership` + `EngineEntityManager.add/removeEntityInternal` → `EntityIndex`: หาตำแหน่ง entity ได้ทันที
    ใช้ได้เฉพาะเธรดหลักของเกม: เธรดชื่อ `MainThread` ตัวแรกที่ยิง Lua event (ก่อนเจอ / เธรดอื่น = วิธีของเกม)
  - เปิด/ปิดในหน้าต่าง → มีผลทันที (ฝั่ง entity สลับบนเธรดหลัก) + จำใน `speed.txt` ข้าง jar · ปิดตอนเปิดเกม = ไม่แก้คลาสเลย
  - ไฟล์ pc: `speed_now`, `speed_next`, `speed_classes` (5/5), `speed_main`, `speed_ev_fast` / `speed_ev_searched`, `speed_err_cut`,
    `speed_ent_fast` / `speed_ent_slow` (รวมตั้งแต่เปิดเกม; เธรดหลักเก็บตัวเลขทุก 2 วิ)
- **`Recorder`** (ปุ่ม "อัด 3 นาที"): Java Flight Recorder ผ่าน DiagnosticCommand `jfrStart` (settings=profile)
  → `Zomboid/cookie_rec_<วัน>-<เวลา>.jfr` เก็บแค่ 3 ไฟล์ล่าสุด (ลบเฉพาะ `cookie_rec_*.jfr` ของเราเอง) · ไฟล์ pc `rec` (idle / running / done / failed: …),
  `rec_left_s`, `rec_file`, `rec_mb` · เริ่มอัดเกมอาจสะดุด ~1 วิ (JFR เริ่มครั้งแรก) · ระหว่างอัดกิน ~1–2%
- คำขอใหม่ใน `CookieSlicer_request.txt`: `speed=0|1`, `record=<วินาที>` (30–300)
- เทส: RealSpeedTest (คลาสจริงของเกมที่ patch แบบเดียวกับตอนเปิดเกม: ผ่าน verifier ทั้ง 5, event จริง ~2.6 ล้านครั้งลำดับเดียวกัน 95% ไม่ต้องไล่หา,
  EntityBucket จริงรายการเหมือนกัน ลบเร็ว 7,625 / ไล่หา 0, error Lua + Java 250 ครั้ง → ไม่พิมพ์ 245 ตัวนับของเกมครบ 250, ปิด = เหมือนเกมทุกอย่าง,
  เธรดที่ไม่ใช่ MainThread ไม่ถูกนับเป็นเธรดหลัก) · RecTest (อัดจริง 3 วิ ในโฟลเดอร์ที่มีช่องว่าง, เก็บ 3 ไฟล์, คำขอจากหน้าต่าง)
- checksum ตอน join ไม่เกี่ยว: เกมเทียบเฉพาะไฟล์ Lua/script (LuaManager / ScriptManager → NetChecksum) ไม่ใช่คลาส Java

## 1.2.1 (11 พ.ย. ค่ำ)

ปัญหา (Pie 19:00): ตั้ง RAM เกม 16 GB → เกมใช้จริง ~5 GB แต่ Java จองไว้ 12–16 GB (Task Manager ช่อง Memory โชว์น้อยกว่าจริง
เพราะ ZGC จองเป็น section, ช่อง Working set ในแท็บ Details ตรงกว่า) · ผู้เล่นส่วนมากมี RAM ว่าง < 10 GB → RAM เครื่องหมด → ค้าง / checksum เตะ

- **`RamTune`** (ทุก 2 วิ, เฉพาะ ZGC + เปิดตัวประหยัด RAM): ตั้ง `SoftMaxHeapSize` ระหว่างเกมรัน (flag นี้ manageable บน JDK 25)
  = ใช้จริงหลังเก็บกวาด × 1.5 + 1 GB (≤ 4 คอร์: × 1.8 + 1.5 GB) ไม่ต่ำกว่า 4 GB (หรือครึ่งเพดาน) ไม่เกิน 85% ของเพดาน
  · ขึ้นทันที, ลงทีละ ≤ 2 GB ห่างกัน ≥ 30 วิ และไม่ลงตอน CPU ทั้งเครื่อง > 85% (เก็บกวาดถี่ = กิน CPU)
  · RAM เครื่องว่าง < 2 GB → บีบทันที (ใช้จริง × 1.15 + 0.5 GB) ค้าง 1 นาทีและจนว่าง ≥ 3 GB (ไม่แกว่ง) → ไฟล์ pc `ram_guard=1`
  · `-Xmx` ยังเป็นเพดานจริง: เกมต้องการมากกว่าก็โตเกินเพดานนุ่มได้ทันที ไม่ OOM
  · ไฟล์ pc: `ramtune` (off / on / err: …), `soft_max_mb`
- **RAM แนะนำจากการใช้จริง**: helper จำค่าใช้จริงสูงสุดของ 5 รอบเล่นล่าสุดใน `heapstats.txt` (`peaks=`)
  → `heap_recommend_mb` = สูงสุด × 1.5 + 1.5 GB (≥ 6 GB; ยังไม่มีข้อมูล = 8 GB) ปัดขึ้นเป็นขนาดมาตรฐาน 3 4 6 8 10 12 16 GB
  ถ้าเกิน `heap_safe_mb` = ขนาดมาตรฐานใหญ่สุดที่ไม่เกิน
  · `heap_safe_mb` = RAM เครื่อง ≥ 16 GB: min(16 GB, RAM − 6 GB) · น้อยกว่า: RAM − 4 GB (≥ 3 GB) · ไฟล์ pc เพิ่ม `heap_peak_mb`
- **หน้าต่าง (Version Slicer)**: เลือก RAM เกมเป็นปุ่มขนาดมาตรฐาน 3 4 6 8 10 12 16 GB (เฉพาะที่ ≤ RAM เครื่อง − 2 GB)
  ใต้ปุ่มบอก แนะนำ / เกินไป (เกิน `heap_safe_mb`) / น้อยไป (< ใช้จริง × 1.2) + บอกว่าค่าแนะนำมาจากอะไร + เตือนถ้าค่าที่เลือกเกิน/ต่ำไป · แถบ RAM เกม 2 ชั้น (เข้ม = ใช้จริง, จาง = Java จองไว้)
- **แผงก่อนเข้าเซิฟ**: RAM เกมเกิน `heap_safe_mb` → เตือน + ปุ่ม "ลดเหลือ N GB" · `ram_guard=1` → บอกว่าตัวช่วยกำลังคืน RAM + ปิดโปรแกรมอื่น
- **Setup กด 1**: ถ้า RAM เกมที่เลือกไว้เกินที่เครื่องไหว → ลดเป็นค่าแนะนำ (อ่าน `heapstats.txt`) · ไม่งั้นเก็บค่าเดิม แล้วบอกค่าแนะนำ

## 1.2.0 (11 พ.ย.)

- **ประหยัด RAM ระดับ Java** (`run.ps1` / `run.sh`, ไม่แตะไฟล์เกม): `_JAVA_OPTIONS` = `-Xmx` จาก heap.txt +
  `-XX:+IgnoreUnrecognizedVMOptions -XX:+UseCompactObjectHeaders -XX:+UseStringDeduplication -XX:ZUncommitDelay=60 -XX:SoftMaxHeapSize=<4/5 ของ Xmx>m`
  (หัว object 12→8 byte, String ซ้ำเก็บชุดเดียว, ZGC พยายามอยู่ใต้ 4/5 (ไม่ต่ำกว่านี้: ถ้าข้อมูลจริงเกินเพดานนุ่ม ZGC จะเก็บกวาดถี่ = กิน CPU) และคืน RAM ที่ไม่ใช้ให้ Windows ใน 60 วิ; flag ที่ Java ไม่รู้จัก = ข้าม)
  ปิดได้จากหน้าต่าง (Version Slicer) → helper เขียน `ramsave.txt` (`ramsave=0`) มีผลตอนเปิดเกมครั้งหน้า
  เทสกับ JDK 25: ZGC + compact headers เปิดพร้อมกันได้ · LWJGL/JOML ใช้ Unsafe แบบคำนวณ offset (ไม่ hard-code) = ใช้กับ compact headers ได้
- **อะไรกิน RAM**: ปุ่มในหน้าต่าง → `HeapReport` เรียก DiagnosticCommand `gcClassHistogram` (เกมหยุด 1–3 วิ) → `Zomboid/Lua/CookieSlicer_heap.txt`
  (40 คลาสใหญ่สุด `c<i>=bytes|count|class` + 15 กลุ่ม package `g<i>=bytes|group`) → ให้ผู้เล่นส่งไฟล์มา แล้วค่อย patch ส่วนที่กินจริง
- ไฟล์ pc เพิ่ม: `heap_committed_mb` (ที่ Windows เห็น), `nonheap_mb`, `ramsave_now` / `ramsave_next`, `gc`, `heap_report` / `heap_report_t`,
  `json_file` / `json_xmx_mb` / `json_issue` (pzopt, aot, agent:<ชื่อ>, broken), `load_box`
- **เข้าเซิฟไม่ได้**: `ConsoleWatch` อ่าน `console.txt` ทุก 1 วิ (อ่านอย่างเดียว) จับ ram / pzopt / workshop / modmissing / map / files /
  version / banned / already / access / full / ping / net / luamod → `Zomboid/Lua/CookieSlicer_diag.txt` (ของรอบก่อน = `_diag_prev.txt`)
  · "ConnectToServerState: Start" = เริ่มรอบใหม่
- **กล่องวิธีแก้บนจอโหลด**: `LoadPatcher` ชี้ `Core.EndFrameUI()` 4 จุดใน `GameLoadingState.render` ไปที่ `LoadHook` → ขึ้นกล่อง
  เมื่อเกมขึ้น error / โดนเตะ / log มีปัญหาที่ทำให้เข้าไม่ได้ / โหลดเกิน 3 นาที · ข้อความจาก Translate ของม็อด (`UI_CookieSlicer_Fix_*`)
- **Setup กด 1** เช็ค + ซ่อม `ProjectZomboid64.json`: ลบของ PZ Optimization (classpath pzopt, AOTCache / SharedArchiveFile),
  -Xmx ที่เกิน RAM เครื่อง; backup `ProjectZomboid64.json.cookieslicer-backup` ครั้งแรกครั้งเดียว, รักษา tab/CRLF เดิม
  · กด 2 คืน backup เฉพาะถ้าแก้แค่ RAM (ถ้าเคยมี PZ Optimization ไม่คืน เพราะเกมจะพังอีก) · กด 3 บอกสถานะไฟล์

## ทำอะไร

ทุก 2 วิ เขียน `Zomboid\Lua\CookieSlicer_pc.txt`:

| ค่า | มาจาก |
|---|---|
| `cpu_total` / `cpu_game` | CPU ทั้งเครื่อง / ของเกม (%) — OperatingSystemMXBean |
| `main_thread` + `busiest_thread` | เธรดของเกมที่ใช้ CPU มากสุด (% ของ 1 คอร์) = ตัวที่ทำให้ FPS ตัน |
| `ram_total_mb` / `ram_free_mb` | RAM เครื่อง / RAM ว่าง |
| `heap_used_mb` / `heap_live_mb` / `heap_max_mb` | RAM เกมตอนนี้ / หลังเก็บกวาดครั้งล่าสุด / เพดาน (-Xmx) |
| `heap_recommend_mb` / `heap_safe_mb` / `heap_peak_mb` | RAM เกมที่แนะนำ (จากการใช้จริง, 1.2.1) / ที่เครื่องไหว / ใช้จริงสูงสุด 5 รอบล่าสุด |
| `gc_ms_per_min` | เวลาที่เกมหยุดเก็บกวาด RAM ต่อนาที |

ผู้เล่นกดปุ่ม "ให้ RAM เกม N GB" ในหน้าต่าง → ม็อดเขียน `CookieSlicer_request.txt` → helper เขียน `heap.txt`
ข้าง jar (รับเฉพาะ 2 GB ถึง RAM เครื่อง − 2 GB, ไม่เกิน 32 GB) → ตอนเปิดเกมครั้งหน้า `run.ps1` ส่ง `_JAVA_OPTIONS=-Xmx…`
(เทส 10 พ.ย. เช้า: `_JAVA_OPTIONS` ชนะ -Xmx ใน json) **ไม่แก้ไฟล์เกมเลย**

## ทำไมต้องผ่าน Steam launch option (ไม่ใส่ -javaagent ใน ProjectZomboid64.json)

`ProjectZomboid64.exe` โหลด jvm.dll เอง ไม่ผ่าน java.exe → `instrument.dll` (ตัวโหลด agent) หา `jli.dll` ไม่เจอ
→ JVM ไม่ขึ้น = เกมเปิดไม่ได้ (launch test 10 พ.ย. T1: "Can't find dependent libraries"; T2: ใส่ `jre64\bin` หน้า PATH แล้วผ่าน)
→ `run.ps1` ตั้ง PATH + `JAVA_TOOL_OPTIONS=-javaagent` ให้เฉพาะ process เกม แล้วเปิด exe เดิมที่ Steam ส่งมา (`%command%`)
ใช้ Java ของเกมเวอร์ชันปัจจุบันเสมอ (Steam อัปเดตเกมแล้วยังใช้ได้) · ไม่มี jar = เกมเปิดแบบปกติ

## ติดตั้ง / อัปเดต / ถอด (สำหรับผู้เล่น)

1. เข้าเซิฟ Cookie Cheetah สักครั้ง (Steam โหลดม็อด Cookie Slicer ที่มี `helper\CookieSlicerHelper.jar` + `run.ps1`) แล้วปิดเกม
2. ดับเบิลคลิก `CookieSlicer-Setup.bat` (แจกทาง Discord) → กด `1`
3. ครั้งแรกครั้งเดียว: Steam > Project Zomboid > Properties > Launch Options → Ctrl+A, Ctrl+V (setup ก๊อปให้แล้ว
   อ่าน launch options เดิมจาก Steam มาต่อท้ายให้ด้วย เช่น `-cachedir=...`) → เปิดเกม
- อัปเดต helper = รัน Setup กด 1 อีกที (ไม่ต้องแก้ Steam ซ้ำ) · ไม่อัปเดตเอง: helper มีสิทธิ์เต็มในเครื่อง จึงให้ผู้เล่นกดเอง
- ถอด = กด 2: ลบ jar + heap.txt + ไฟล์ใน Zomboid\Lua, ก๊อป launch options เดิมให้วางกลับ (`run.ps1` ยังอยู่ → ถ้ายังไม่แก้ Steam เกมก็ยังเปิดได้)
- เช็ค = กด 3: มีไฟล์ไหม, Steam launch option ตั้งแล้วไหม, RAM ที่เลือกไว้
- Linux: `bash cookieslicer-setup.sh` (เขียน run.sh เอง, บอก launch option `bash ".../run.sh" %command%`)
- .bat/.sh อัปขึ้น Workshop ไม่ได้ (เกมห้าม .bat .sh .exe .dll .so .zip) → แจกทาง Discord · .jar/.ps1 อยู่ในม็อดได้
- Windows อาจเตือนไฟล์จากเน็ต: More info → Run anyway

## Build / test

```
PZ_COMPILE_JAR=... sh build.sh      # JDK 21+, คอมไพล์กับสำเนา projectzomboid.jar (ดู build.sh)
PZ_JAR=... JAVA25=... CONSOLE_TXT=... sh test/run.sh
#   HelperTest, JoinTest (log -> ปัญหา, ไฟล์ diag, json, patch หน้าโหลดกับคลาสเกมจริง), RamTest (histogram, สวิตช์, ไฟล์ pc), ShaderTest,
#   RecTest, RealSpeedTest (PZ_STDLIB=<stdlib.lua ของเกม>; ใช้ตัวขับเทสของ ../server-agent/test/real)
```
ทดสอบ 11 พ.ย. (1.2.1): Java ผ่านหมด (RamTest R5/R6: เพดานนุ่มตั้งได้จริงบน JDK 25, บีบตอน RAM เครื่องหมด, ไม่แกว่ง, ค่าแนะนำขนาดมาตรฐาน/peaks)
· Setup `Get-RamPlan` ตรงกับ helper 110 กรณีใน pwsh 7 · UI Lua ใน lupa TH/EN (ปุ่มขนาด RAM, ป้ายแนะนำ/เกิน/น้อย, ปุ่มลด, แถบ 2 ชั้น, 1366x768) · ยังไม่ได้ลองกับเกมจริง
ทดสอบ 11 พ.ย. (1.2.0): Java ผ่านหมด (JoinTest กับ console.txt จริงของ Pie = ไม่มีปัญหาค้าง, RamTest ทั้งมี/ไม่มี flag)
· run.ps1 ใน pwsh 7 + JVM 25 จริง: flag ครบ, ramsave=0 ปิดได้, heap ผิดช่วง = ไม่ใส่ -Xmx · json ของ Setup เทส 5 ชุดใน pwsh 7
(สะอาด = ไม่แตะ, 16 GB บนเครื่อง 16 GB → 8 GB, PZ Optimization → ลบ + uninstall ไม่คืน, ไฟล์เสีย, agent อื่น) · UI Lua เทสใน lupa (TH/EN)
ยังไม่ได้ลองกับเกมจริง
ทดสอบ 10 พ.ย.: เทส Java ผ่านหมด · โหลดเป็น `-javaagent` บน JDK 25 ได้ (เขียนไฟล์ทุก 2 วิ, ไม่ใช่เกม = ไม่ทำอะไร)
· run.ps1 / run.sh เทสกับ JVM 25: agent โหลดได้ (path มีช่องว่าง), -Xmx จาก heap.txt, argument เดิมครบ, ไม่มี jar = เปิดปกติ
· Setup.bat (ส่วน PowerShell) เทสใน pwsh 7 กับ Steam ปลอม: อ่าน launch options เดิม (มี \" และ \\) ต่อท้ายถูก, อัปเดตไม่ถามซ้ำ, ถอดแล้วคืนค่าเดิม · .sh เทสกับ Steam ปลอม
ยังไม่ได้ลองกับเกมจริง (ต้องให้ Pie ลอง)
