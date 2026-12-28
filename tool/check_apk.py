#!/usr/bin/env python3
"""What Google Play refuses, found before uploading: python3 tool/check_apk.py app.apk

- built for an older Android than Play accepts
- native code that does not load on phones with 16 KB memory pages
- a permission that has to be explained to Play, or that the app has no use for
"""
import os
import re
import struct
import subprocess
import sys
import zipfile

TARGET_SDK = 36
PAGE = 16 * 1024
EXPLAIN = re.compile(
    r"AD_ID|READ_MEDIA|EXTERNAL_STORAGE|LOCATION|CONTACTS|QUERY_ALL_PACKAGES|"
    r"READ_PHONE|SMS|CALL_LOG|RECORD_AUDIO|SCHEDULE_EXACT_ALARM|FULL_SCREEN_INTENT"
)


def tool(name):
    versions = os.path.join(os.environ["ANDROID_HOME"], "build-tools")
    newest = max(os.listdir(versions), key=lambda v: [int(n) for n in re.findall(r"\d+", v)])
    return os.path.join(versions, newest, name)


def smallest_alignment(elf):
    """Of the parts of a 64-bit library that are loaded into memory."""
    offset, = struct.unpack_from("<Q", elf, 0x20)
    size, count = struct.unpack_from("<HH", elf, 0x36)
    parts = (offset + i * size for i in range(count))
    return min(struct.unpack_from("<Q", elf, p + 0x30)[0] for p in parts if struct.unpack_from("<I", elf, p)[0] == 1)


apk = sys.argv[1]
wrong = []

badging = subprocess.run([tool("aapt2"), "dump", "badging", apk], capture_output=True, text=True, check=True).stdout
target = int(re.search(r"targetSdkVersion:'(\d+)'", badging)[1])
if target < TARGET_SDK:
    wrong.append(f"targets Android API {target}, Play asks for {TARGET_SDK}")

permissions = sorted(re.findall(r"uses-permission: name='([^']+)'", badging))
wrong += [f"asks for {p}" for p in permissions if EXPLAIN.search(p)]
if not any(p.endswith("POST_NOTIFICATIONS") for p in permissions):
    wrong.append("cannot ask to show notifications")

libraries = 0
with zipfile.ZipFile(apk) as files:
    for name in files.namelist():
        if re.match(r"lib/(arm64-v8a|x86_64)/.*\.so$", name):
            libraries += 1
            if smallest_alignment(files.read(name)) < PAGE:
                wrong.append(f"{name} is not built for 16 KB pages")
if subprocess.run([tool("zipalign"), "-c", "-P", "16", "4", apk], capture_output=True).returncode:
    wrong.append("native code is not aligned to 16 KB in the file")

print(f"{apk}: API {target}, {libraries} 64-bit libraries")
print("\n".join(f"  {p}" for p in permissions))
if wrong:
    sys.exit("Play would refuse it:\n" + "\n".join(f"  - {w}" for w in wrong))
