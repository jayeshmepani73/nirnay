import json

with open('../panchang-core/scripts/festivals_dump.json', 'r', encoding='utf-8') as f:
    data = json.load(f)

dart_code = """// GENERATED CODE - DO NOT MODIFY BY HAND

class FestivalData {
  static const Map<dynamic, Map<String, dynamic>> tithiVratas = {
"""

for key, value in data.get('tithi_vratas', {}).items():
    if key.isdigit():
        dart_code += f"    {key}: {json.dumps(value, ensure_ascii=False)},\n"
    else:
        dart_code += f"    {json.dumps(key, ensure_ascii=False)}: {json.dumps(value, ensure_ascii=False)},\n"

dart_code += """  };

  static const Map<String, Map<String, dynamic>> festivals = {
"""

for key, value in data.get('festivals', {}).items():
    dart_code += f"    {json.dumps(key, ensure_ascii=False)}: {json.dumps(value, ensure_ascii=False)},\n"

dart_code += """  };
}
"""

with open('lib/src/engine/festival_data.dart', 'w', encoding='utf-8') as f:
    f.write(dart_code)

print("Generated lib/src/engine/festival_data.dart")
