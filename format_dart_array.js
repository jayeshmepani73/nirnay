#!/usr/bin/env node
/**
 * format_dart_array.js
 * ─────────────────────────────────────────────────────────────
 * Reformats any JS or Dart string array to Dart lint style:
 *   • one string per line
 *   • trailing comma on every entry   (prefer_trailing_commas)
 *   • single quotes, unless the value contains a single quote  (prefer_single_quotes)
 *   • 2-space indent
 *   • section // comments preserved in place
 *
 * Usage:
 *   node format_dart_array.js                        # stdin → stdout
 *   node format_dart_array.js input.dart             # file  → stdout
 *   node format_dart_array.js input.dart output.dart # file  → file
 *   cat messy.js | node format_dart_array.js > clean.dart
 * ─────────────────────────────────────────────────────────────
 */

'use strict';

const fs   = require('fs');
const path = require('path');

// ─── PARSER ──────────────────────────────────────────────────────────────────
// Returns an ordered list of tokens:
//   { kind: 'header',  text }   – everything up to and including the opening [
//   { kind: 'comment', text }   – // … (trimmed, without the //)
//   { kind: 'string',  raw, origQuote } – raw content between the quotes
//   { kind: 'footer',  text }   – everything from the closing ] onward

function parse(src) {
  const tokens = [];
  let i = 0;
  const n = src.length;

  const ch    = (off = 0) => src[i + off] ?? '';
  const adv   = (k  = 1) => { i += k; };

  // ── 1. Header: everything up to and including the first '[' ──
  //    Walk carefully so we don't mistake a '[' inside a comment for the opener.
  let headerEnd = -1;
  {
    let j = 0;
    let inLC = false, inBC = false;
    while (j < n) {
      if (inLC) { if (src[j] === '\n') inLC = false; j++; continue; }
      if (inBC) {
        if (src[j] === '*' && src[j+1] === '/') { inBC = false; j += 2; } else j++;
        continue;
      }
      if (src[j] === '/' && src[j+1] === '/') { inLC = true; j += 2; continue; }
      if (src[j] === '/' && src[j+1] === '*') { inBC = true; j += 2; continue; }
      if (src[j] === '[') { headerEnd = j; break; }
      j++;
    }
  }
  if (headerEnd === -1) throw new Error('No opening [ found in source.');

  tokens.push({ kind: 'header', text: src.slice(0, headerEnd + 1) });
  i = headerEnd + 1;

  // ── 2. Body ──
  while (i < n) {
    const c = ch();

    // Skip whitespace and commas
    if (' \t\r\n,'.includes(c)) { adv(); continue; }

    // Line comment  //
    if (c === '/' && ch(1) === '/') {
      adv(2);
      let txt = '';
      while (i < n && ch() !== '\n') { txt += ch(); adv(); }
      const trimmed = txt.trim();
      if (trimmed) tokens.push({ kind: 'comment', text: trimmed });
      continue;
    }

    // Block comment  /* … */
    if (c === '/' && ch(1) === '*') {
      adv(2);
      let txt = '';
      while (i < n && !(ch() === '*' && ch(1) === '/')) { txt += ch(); adv(); }
      adv(2);
      const trimmed = txt.replace(/\s+/g, ' ').trim();
      if (trimmed) tokens.push({ kind: 'comment', text: trimmed });
      continue;
    }

    // Closing bracket  ]
    if (c === ']') {
      const rest = src.slice(i).trim();           // ]; or ] or ]\n
      tokens.push({ kind: 'footer', text: rest.startsWith('];') ? '];' : ']' });
      break;
    }

    // String literal  ' or "
    if (c === "'" || c === '"') {
      const q = c;
      adv();
      let raw = '';
      while (i < n) {
        const s = ch();
        if (s === '\\') { raw += s + ch(1); adv(2); continue; }  // escape sequence
        if (s === q)    { adv(); break; }                          // closing quote
        raw += s; adv();
      }
      tokens.push({ kind: 'string', raw, origQuote: q });
      continue;
    }

    // Anything else (stray punctuation etc.) — skip silently
    adv();
  }

  return tokens;
}

// ─── QUOTE SELECTOR ──────────────────────────────────────────────────────────
// Dart lint: prefer_single_quotes — use double quotes only when the literal
// already contains a single quote (avoiding a backslash escape).

function dartQuote(raw) {
  const hasSingle = raw.includes("'");
  const hasDouble = raw.includes('"');

  if (hasSingle && !hasDouble) return { q: '"', out: raw };           // "so'ham"
  if (hasSingle &&  hasDouble) return { q: "'", out: raw.replace(/'/g, "\\'") }; // rare
  return { q: "'", out: raw };                                        // 'default'
}

// ─── FORMATTER ───────────────────────────────────────────────────────────────

function format(tokens, indent = '  ') {
  const lines = [];

  for (const tok of tokens) {
    switch (tok.kind) {
      case 'header':
        lines.push(tok.text);
        break;

      case 'comment':
        lines.push(`${indent}// ${tok.text}`);
        break;

      case 'string': {
        const { q, out } = dartQuote(tok.raw);
        lines.push(`${indent}${q}${out}${q},`);
        break;
      }

      case 'footer':
        lines.push(tok.text);
        break;
    }
  }

  return lines.join('\n') + '\n';
}

// ─── I/O ─────────────────────────────────────────────────────────────────────

function readSource(filePath) {
  if (!filePath || filePath === '-') {
    return fs.readFileSync('/dev/stdin', 'utf8');
  }
  return fs.readFileSync(filePath, 'utf8');
}

function main() {
  const [,, inputArg, outputArg] = process.argv;

  let src;
  try {
    src = readSource(inputArg);
  } catch (e) {
    console.error(`Error reading input: ${e.message}`);
    process.exit(1);
  }

  let tokens;
  try {
    tokens = parse(src);
  } catch (e) {
    console.error(`Parse error: ${e.message}`);
    process.exit(1);
  }

  const result = format(tokens);

  if (outputArg) {
    try {
      fs.writeFileSync(outputArg, result, 'utf8');
      const count = tokens.filter(t => t.kind === 'string').length;
      console.error(`✓ ${count} strings written to ${outputArg}`);
    } catch (e) {
      console.error(`Error writing output: ${e.message}`);
      process.exit(1);
    }
  } else {
    process.stdout.write(result);
  }
}

main();
