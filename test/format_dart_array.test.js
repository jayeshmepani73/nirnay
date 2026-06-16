const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {spawnSync} = require('node:child_process');

test('formats every .dart file when given a directory path', () => {
  const tempDir = fs.mkdtempSync(path.join(os.tmpdir(), 'format-dart-array-'));
  const inputDir = path.join(tempDir, 'inputs');
  fs.mkdirSync(inputDir);

  const firstFile = path.join(inputDir, 'first.dart');
  const secondFile = path.join(inputDir, 'second.dart');
  const ignoredFile = path.join(inputDir, 'notes.txt');

  fs.writeFileSync(
    firstFile,
    "const values = ['a', \"b\"];\n",
    'utf8',
  );
  fs.writeFileSync(
    secondFile,
    "final names = [\n  'gaṇeśa',\n\"śiva\"\n];\n",
    'utf8',
  );
  fs.writeFileSync(ignoredFile, "['leave me alone']\n", 'utf8');

  const result = spawnSync(
    'node',
    ['format_dart_array.js', inputDir],
    {
      cwd: path.resolve(__dirname, '..'),
      encoding: 'utf8',
    },
  );

  assert.equal(result.status, 0, result.stderr);

  assert.equal(
    fs.readFileSync(firstFile, 'utf8'),
    "const values = [\n  'a',\n  'b',\n];\n",
  );
  assert.equal(
    fs.readFileSync(secondFile, 'utf8'),
    "final names = [\n  'gaṇeśa',\n  'śiva',\n];\n",
  );
  assert.equal(fs.readFileSync(ignoredFile, 'utf8'), "['leave me alone']\n");
});
