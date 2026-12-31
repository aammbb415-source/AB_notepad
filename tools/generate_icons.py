from pathlib import Path
import subprocess
from PIL import Image

root = Path(__file__).resolve().parents[1]
source = root / "assets" / "branding" / "ab_notepad.svg"
out = root / "build" / "branding"
out.mkdir(parents=True, exist_ok=True)
png = out / "ab_notepad.png"

# resvg ships prebuilt native binaries for Windows and Linux, avoiding Cairo DLLs.
subprocess.run(["node", str(root / "tools" / "render_icon.mjs"), str(source), str(png)], check=True)
image = Image.open(png).convert("RGBA")
image.save(out / "app_icon.ico", sizes=[(256,256),(128,128),(64,64),(48,48),(32,32),(16,16)])
android = root / "android" / "app" / "src" / "main" / "res"
for density, size in {"mdpi":48,"hdpi":72,"xhdpi":96,"xxhdpi":144,"xxxhdpi":192}.items():
    folder = android / f"mipmap-{density}"
    folder.mkdir(parents=True, exist_ok=True)
    image.resize((size,size), Image.Resampling.LANCZOS).save(folder / "ic_launcher.png", optimize=True)

manifest = android / "AndroidManifest.xml"
if manifest.exists():
    content = manifest.read_text(encoding="utf-8")
    content = content.replace('android:label="ab_notepad"', 'android:label="AB Notepad"')
    manifest.write_text(content, encoding="utf-8")

windows_main = root / "windows" / "runner" / "main.cpp"
if windows_main.exists():
    content = windows_main.read_text(encoding="utf-8")
    content = content.replace('L"ab_notepad"', 'L"AB Notepad"')
    windows_main.write_text(content, encoding="utf-8")
