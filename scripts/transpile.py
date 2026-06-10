import re
import os

with open('panchang-core/src/Festivals/FestivalRuleEngine.php', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# A very basic line-by-line transpiler for this specific file
out = ["import 'package:nirnay_flutter/src/core/math.dart';\n", "class FestivalRuleEngine {\n"]

in_array = False
for line in lines:
    if "<?php" in line or "declare" in line or "namespace" in line or "use " in line or "class FestivalRuleEngine" in line:
        continue
    
    # syntax replacements
    line = re.sub(r'\$(\w+)', r'\1', line) # remove $
    line = line.replace('->', '.')
    line = line.replace('::', '.')
    line = line.replace('self.', 'FestivalRuleEngine.')
    line = line.replace('=>', ':')
    line = line.replace('===', '==')
    line = line.replace('!==', '!=')
    line = line.replace('elseif', 'else if')
    line = line.replace('CarbonImmutable ', 'DateTime ')
    line = line.replace('array ', 'Map<String, dynamic> ')
    line = line.replace('string ', 'String ')
    line = line.replace('int ', 'int ')
    line = line.replace('float ', 'double ')
    line = line.replace('bool ', 'bool ')
    line = re.sub(r'public function (\w+)', r'dynamic \1', line)
    line = re.sub(r'private function (\w+)', r'dynamic \1', line)
    line = re.sub(r': \?array', '', line)
    line = re.sub(r': array', '', line)
    line = re.sub(r': int', '', line)
    line = re.sub(r': float', '', line)
    line = re.sub(r': string', '', line)
    line = re.sub(r': bool', '', line)
    line = re.sub(r': \?string', '', line)
    line = re.sub(r': \?float', '', line)
    
    # Array syntax (basic) - this is tricky in regex, will leave [] for lists, but associative arrays need {}
    # We will do some manual cleanup after.
    
    out.append(line)

with open('nirnay_flutter/lib/src/engine/festival_rule_engine_raw.dart', 'w', encoding='utf-8') as f:
    f.writelines(out)

print("Generated raw transpilation.")
