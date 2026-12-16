"""Pack src/ into HamsterHavoc.rbxlx (open it in Roblox Studio). No Rojo needed.
Folders inside src/<Service>/ become Folder instances.
  *.server.luau -> Script, *.client.luau -> LocalScript, *.luau -> ModuleScript

Usage: python build.py
"""
from pathlib import Path

ROOT = Path(__file__).parent
SRC = ROOT / "src"
OUT = ROOT / "HamsterHavoc.rbxlx"

_ref = 0


def ref():
    global _ref
    _ref += 1
    return f"RBX{_ref}"


def cdata(text):
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def script_item(path: Path):
    name = path.name
    if name.endswith(".server.luau"):
        cls, name = "Script", name[: -len(".server.luau")]
    elif name.endswith(".client.luau"):
        cls, name = "LocalScript", name[: -len(".client.luau")]
    else:
        cls, name = "ModuleScript", path.stem
    src = path.read_text(encoding="utf-8")
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{name}</string>'
        f'<ProtectedString name="Source">{cdata(src)}</ProtectedString>'
        f"</Properties></Item>"
    )


def children(folder: Path):
    out = []
    for p in sorted(folder.iterdir()):
        if p.is_dir():
            out.append(item("Folder", p.name, children(p)))
        elif p.suffix == ".luau":
            out.append(script_item(p))
    return "".join(out)


def item(cls, name, inner=""):
    return f'<Item class="{cls}" referent="{ref()}"><Properties><string name="Name">{name}</string></Properties>{inner}</Item>'


def main():
    body = [
        item("ReplicatedStorage", "ReplicatedStorage", children(SRC / "ReplicatedStorage")),
        item("ServerScriptService", "ServerScriptService", children(SRC / "ServerScriptService")),
        item("StarterPlayer", "StarterPlayer", item("StarterPlayerScripts", "StarterPlayerScripts", children(SRC / "StarterPlayer" / "StarterPlayerScripts"))),
    ]
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
        + "".join(body)
        + "</roblox>"
    )
    OUT.write_text(xml, encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
