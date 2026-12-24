# Fabrique LavageDomicile.rbxlx à partir des scripts de src/ :
#   python3 outils/make_place.py src LavageDomicile.rbxlx
import sys, os, glob, xml.dom.minidom
src, out = sys.argv[1], sys.argv[2]
ref = [0]
def r():
    ref[0] += 1
    return "RBX%d" % ref[0]
def script(cls, path):
    name = os.path.basename(path).split(".")[0]
    code = open(path, encoding="utf-8").read()
    assert "]]>" not in code
    return ('<Item class="%s" referent="%s"><Properties><string name="Name">%s</string>'
            '<ProtectedString name="Source"><![CDATA[%s]]></ProtectedString></Properties></Item>') % (cls, r(), name, code)
def item(cls, children):
    return '<Item class="%s" referent="%s"><Properties><string name="Name">%s</string></Properties>%s</Item>' % (cls, r(), cls, "".join(children))
mods = [script("ModuleScript", p) for p in sorted(glob.glob(os.path.join(src, "ReplicatedStorage", "*.luau")))]
srv = [script("Script", p) for p in sorted(glob.glob(os.path.join(src, "ServerScriptService", "*.server.luau")))]
srv += [script("ModuleScript", p) for p in sorted(glob.glob(os.path.join(src, "ServerScriptService", "*.luau"))) if not p.endswith(".server.luau")]
cli = [script("LocalScript", p) for p in sorted(glob.glob(os.path.join(src, "StarterPlayerScripts", "*.client.luau")))]
data = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
        # Éclairage « Future » (ombres et reflets réalistes) : ne se règle pas par script
        + ('<Item class="Workspace" referent="RBXWORKSPACE"><Properties><string name="Name">Workspace</string><bool name="StreamingEnabled">true</bool><int name="StreamingMinRadius">192</int><int name="StreamingTargetRadius">448</int><token name="StreamOutBehavior">2</token><token name="ModelStreamingBehavior">2</token></Properties></Item><Item class="Lighting" referent="%s"><Properties><string name="Name">Lighting</string>'
           '<token name="Technology">4</token><token name="LightingStyle">0</token><bool name="PrioritizeLightingQuality">false</bool><bool name="GlobalShadows">true</bool></Properties></Item>') % r()
        # Matières modernes de Roblox (cuir, tissu, métal, brique... en relief) : ne se règle pas par script non plus
        + '<Item class="MaterialService" referent="%s"><Properties><string name="Name">MaterialService</string><bool name="Use2022MaterialsXml">true</bool></Properties></Item>' % r()
        + item("ReplicatedStorage", mods) + item("ServerScriptService", srv)
        + item("StarterPlayer", [item("StarterPlayerScripts", cli)]) + '</roblox>')
xml.dom.minidom.parseString(data.encode("utf-8"))
open(out, "w", encoding="utf-8").write(data)
print("OK", out, len(data), "octets,", len(mods) + len(srv) + len(cli), "scripts")
