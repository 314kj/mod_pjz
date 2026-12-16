"""Pack src/ into MemeSquadSurvivors.rbxlx (open it in Roblox Studio). No Rojo needed.

Usage: python build.py
"""
from pathlib import Path

ROOT = Path(__file__).parent
SRC = ROOT / "src"
OUT = ROOT / "MemeSquadSurvivors.rbxlx"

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


def container(cls, name, folder: Path, children_extra=""):
    kids = "".join(script_item(p) for p in sorted(folder.glob("*.luau"))) if folder.exists() else ""
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties><string name="Name">{name}</string></Properties>'
        f"{kids}{children_extra}</Item>"
    )


def main():
    body = [
        container("ReplicatedStorage", "ReplicatedStorage", SRC / "ReplicatedStorage"),
        container("ServerScriptService", "ServerScriptService", SRC / "ServerScriptService"),
        container(
            "StarterPlayer",
            "StarterPlayer",
            SRC / "StarterPlayer" / "_none",
            container("StarterPlayerScripts", "StarterPlayerScripts", SRC / "StarterPlayer" / "StarterPlayerScripts"),
        ),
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
