from pathlib import Path
import xml.etree.ElementTree as ET

manifest = Path('android/app/src/main/AndroidManifest.xml')
if not manifest.exists():
    raise SystemExit('AndroidManifest.xml was not generated')
ET.register_namespace('android', 'http://schemas.android.com/apk/res/android')
root = ET.parse(manifest).getroot()
app = root.find('application')
if app is None:
    raise SystemExit('Android application element missing')
ns = '{http://schemas.android.com/apk/res/android}'
app.set(ns + 'usesCleartextTraffic', 'true')
app.set(ns + 'label', 'YUTA BR GLORY')
ET.indent(ET.ElementTree(root), space='    ')
ET.ElementTree(root).write(manifest, encoding='utf-8', xml_declaration=True)
