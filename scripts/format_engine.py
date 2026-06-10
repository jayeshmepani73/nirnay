import re

with open('nirnay_flutter/lib/src/engine/festival_rule_engine_raw.dart', 'r', encoding='utf-8') as f:
    code = f.read()

# Fix arrays
code = re.sub(r'\[\s*(.*?)\s*\]', r'[\1]', code, flags=re.DOTALL) # keep lists
code = code.replace('array(', '[')
code = code.replace(')', ']')

print("Formatted.")
