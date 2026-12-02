"""Build the installable Studio plugin with an optional public Worker origin."""
import argparse
import re
from pathlib import Path
from xml.etree import ElementTree as ET

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("origin", nargs="?", default="", help="Deployed HTTPS Worker origin (no token or path)")
parser.add_argument("--out", type=Path, default=Path("PosePilot.rbxmx"))
args = parser.parse_args()
origin = args.origin.rstrip("/")
if origin and not re.fullmatch(r"https://[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+", origin):
    parser.error("Expected an HTTPS hostname, without credentials, path or query")
source = Path(__file__).with_name("PosePilot.lua").read_text(encoding="utf-8")
marker = 'local releaseOrigin = ""'
if source.count(marker) != 1:
    raise SystemExit("Missing or ambiguous release origin marker")
source = source.replace(marker, f'local releaseOrigin = "{origin}"')
root = ET.Element("roblox", version="4")
props = ET.SubElement(ET.SubElement(root, "Item", {"class": "Script", "referent": "RBX0"}), "Properties")
ET.SubElement(props, "string", name="Name").text = "PosePilot"
ET.SubElement(props, "ProtectedString", name="Source").text = source
ET.ElementTree(root).write(args.out, encoding="utf-8", xml_declaration=True)
print(args.out)
