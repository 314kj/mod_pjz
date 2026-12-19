#!/bin/bash
# round.sh <scene.luau> <ox> <oy> <oz> <mapid> <out.jpg>
S="C:/Users/User/AppData/Local/Temp/claude/f3f69bb46725f13f/92ef3a75-0eef-4df9-9d79-5c5257f84fd6/scratchpad"; cd "$S"
python - "$1" <<'PY'
import sys
s=open(sys.argv[1],encoding="utf-8").read().replace("__KIT__",open("scenekit.luau",encoding="utf-8").read()).replace("__PRESET__",open("preset.luau",encoding="utf-8").read()).replace("__LOAD__",open("loadscene.luau",encoding="utf-8").read()).replace("__PATCH__",open("scenepatch.luau",encoding="utf-8").read())
open("_scene.luau","w",encoding="utf-8").write(s)
PY
printf 'O, MAPID = Vector3.new(%s,%s,%s), "%s"\n' $2 $3 $4 $5 > _cast.luau; cat preview_cast.luau >> _cast.luau
PYTHONIOENCODING=utf-8 python lua.py Edit _scene.luau Edit _cast.luau | grep -v "^===" 
PYTHONIOENCODING=utf-8 python cap.py $2 $3 $4 "$6" $7 $8
