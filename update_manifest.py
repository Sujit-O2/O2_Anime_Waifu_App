import re
with open('android/app/src/main/AndroidManifest.xml', 'rb') as f:
    content = f.read().decode('utf-8')

aliases = [
    ('.IconZeroTwo', '@mipmap/ic_launcher_zero_two'),
    ('.IconRem', '@mipmap/ic_launcher_rem'),
    ('.IconCelty', '@mipmap/ic_launcher_celty'),
    ('.IconMikasa', '@mipmap/ic_launcher_mikasa')
]

for alias, new_icon in aliases:
    pattern = r'(<activity-alias[^>]*?android:name="' + re.escape(alias) + r'"[^>]*?android:icon=")@mipmap/ic_launcher(")'
    content = re.sub(pattern, r'\g<1>' + new_icon + r'\2', content, flags=re.DOTALL)

with open('android/app/src/main/AndroidManifest.xml', 'wb') as f:
    f.write(content.encode('utf-8'))
