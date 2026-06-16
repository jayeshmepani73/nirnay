import re
import sys
from pathlib import Path

def format_dart_array(file_path):
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()

    # Find the first opening bracket in the file
    bracket_start = content.find('[')
    if bracket_start == -1:
        print("No array found in the file!")
        return
    
    # Find the matching closing bracket
    bracket_count = 0
    in_string = False
    string_char = ''
    escape = False
    end_idx = -1
    
    for i in range(bracket_start, len(content)):
        char = content[i]
        
        if escape:
            escape = False
            continue
            
        if char == '\\':
            escape = True
            continue
            
        if in_string:
            if char == string_char:
                in_string = False
            continue
            
        if char in "'\"":
            in_string = True
            string_char = char
            continue
            
        if char == '[':
            bracket_count += 1
        elif char == ']':
            bracket_count -= 1
            if bracket_count == 0:
                end_idx = i
                break
                
    if end_idx == -1:
        print("Could not find matching closing bracket!")
        return
        
    array_content = content[bracket_start:end_idx+1]
    
    # Regex to match Dart strings (single/double/triple quoted) and comments
    token_pattern = re.compile(
        r'(?P<string>\'\'\'[\s\S]*?\'\'\'|"""[\s\S]*?"""|\'(?:\\.|[^\'\\])*\'|"(?:\\.|[^"\\])*")'
        r'|(?P<comment>//[^\n]*|/\*[\s\S]*?\*/)'
        r'|(?P<comma>,)'
        r'|(?P<ws>\s+)'
        r'|(?P<other>.)',
        re.DOTALL
    )
    
    tokens = token_pattern.finditer(array_content)
    
    elements = []
    for match in tokens:
        if match.group('string'):
            elements.append(match.group('string'))
        elif match.group('comment'):
            elements.append(match.group('comment').strip())
            
    # Reconstruct the array with one element per line
    new_array = "[\n"
    for elem in elements:
        if elem.startswith('//') or elem.startswith('/*'):
            new_array += f"  {elem}\n"
        else:
            new_array += f"  {elem},\n"
    new_array += "]"
    
    new_content = content[:bracket_start] + new_array + content[end_idx+1:]
    
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(new_content)
    
    print(f"Successfully formatted {file_path}")
    return True


def format_path(path_str):
    path = Path(path_str)

    if path.is_dir():
        formatted_any = False
        for dart_file in sorted(path.iterdir()):
            if dart_file.is_file() and dart_file.suffix == '.dart':
                format_dart_array(dart_file)
                formatted_any = True
        if not formatted_any:
            print(f"No .dart files found in {path}")
        return

    if not path.exists():
        raise FileNotFoundError(f"No such file or directory: '{path}'")

    format_dart_array(path)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python format_dart_array.py <file.dart|directory>")
        sys.exit(1)

    format_path(sys.argv[1])
