"""Emit Python module-level data as Dart const literals, exactly.

Used for the pure-data parts of astrology (knowledge/*.py and the data
section of constants.py). Python types map to Dart as:
str -> String, int -> int, float -> double (repr literal, bit exact),
bool -> bool, None -> null, list -> List, tuple -> record, dict -> Map
(insertion order kept). Mixed element types widen to num / Object / T?.

    python tool/astrology_parity/py_to_dart_data.py MODULE NAME[,NAME...] OUT.dart
"""

from __future__ import annotations

import importlib
import math
import os
import sys

sys.path.insert(0, os.path.abspath(os.environ.get("ASTROLOGY_DIR", "../astrology")))


def dart_name(n: str) -> str:
    """Python SCREAMING_CASE name -> Dart lowerCamelCase (leading _ kept)."""
    lead = "_" if n.startswith("_") else ""
    p = [x for x in n.split("_") if x]
    return lead + p[0].lower() + "".join(x[:1].upper() + x[1:].lower() for x in p[1:])


def const_lit(v, ind: int = 0) -> str:
    """Literal for a declaration typed by typ(v): an integral double there is
    written as an int literal (still a double in Dart), except -0.0."""
    import math
    if type(v) is float and math.isfinite(v) and v.is_integer() and math.copysign(1.0, v) > 0 and abs(v) < 2**53:
        return str(int(v))
    return lit(v, ind)


def dstr(s: str) -> str:
    # A raw string when escapes would only be needed for `\` or `$`.
    if ("\\" in s or "$" in s) and not any(c in s for c in "'\n\r\t"):
        return "r'" + s + "'"
    out = s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")
    out = out.replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")
    return "'" + out + "'"


def dfloat(x: float) -> str:
    if math.isnan(x):
        return "double.nan"
    if math.isinf(x):
        return "double.infinity" if x > 0 else "double.negativeInfinity"
    r = repr(x)
    return r


def typ(v) -> str:
    if type(v).__name__ == "LalKitabRemedy":
        return "LalKitabRemedy"
    if v is None:
        return "Null"
    if isinstance(v, bool):
        return "bool"
    if isinstance(v, int):
        return "int"
    if isinstance(v, float):
        return "double"
    if isinstance(v, str):
        return "String"
    if isinstance(v, tuple):
        return "(" + ", ".join(typ(x) for x in v) + ("," if len(v) == 1 else "") + ")"
    if isinstance(v, list):
        return f"List<{lub([typ(x) for x in v])}>"
    if isinstance(v, dict):
        return f"Map<{lub([typ(k) for k in v])}, {lub([typ(x) for x in v.values()])}>"
    raise TypeError(type(v))


def lub(ts: list[str]) -> str:
    s = set(ts)
    if not s:
        return "Object?"
    nullable = "Null" in s
    s.discard("Null")
    if not s:
        return "Null"
    if len(s) == 1:
        t = s.pop()
    elif s <= {"int", "double"}:
        t = "num"
    elif all(x.startswith("(") for x in s) and len({x.count(",") for x in s}) == 1 and False:
        t = "Object"
    else:
        t = "Object"
    if nullable and not t.endswith("?"):
        t += "?"
    return t


def lit(v, ind: int = 0) -> str:
    pad = "  " * (ind + 1)
    end = "  " * ind
    if type(v).__name__ == "LalKitabRemedy":
        return (f"LalKitabRemedy({lit(v.description)}, {lit(v.type)}, "
                f"{lit(v.planet)}, {lit(v.house)}, {lit(v.duration_days)})")
    if v is None:
        return "null"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return dfloat(v)
    if isinstance(v, str):
        return dstr(v)
    if isinstance(v, tuple):
        if len(v) == 1:
            return f"({lit(v[0], ind)},)"
        return "(" + ", ".join(lit(x, ind) for x in v) + ")"
    if isinstance(v, list):
        if not v:
            return f"<{lub([])}>[]"
        t = lub([typ(x) for x in v])
        body = "".join(f"{pad}{lit(x, ind + 1)},\n" for x in v)
        return f"<{t}>[\n{body}{end}]"
    if isinstance(v, dict):
        kt = lub([typ(k) for k in v])
        vt = lub([typ(x) for x in v.values()])
        if not v:
            return f"<{kt}, {vt}>{{}}"
        body = "".join(f"{pad}{lit(k, ind + 1)}: {lit(x, ind + 1)},\n" for k, x in v.items())
        return f"<{kt}, {vt}>{{\n{body}{end}}}"
    raise TypeError(type(v))


def emit(module: str, names: list[str], header: str, imports: str = "") -> str:
    mod = importlib.import_module(module)
    doc = [("/// " + ln).rstrip() for ln in (mod.__doc__ or "").strip().splitlines()]
    out = [header, *(["///", *doc] if doc else []), "library;", "", *([imports, ""] if imports else [])]
    for n in names:
        v = getattr(mod, n)
        out.append(f"const {typ(v)} {dart_name(n)} = {const_lit(v)};")
        out.append("")
    return "\n".join(out)


def module_data_names(module: str) -> list[str]:
    import types
    mod = importlib.import_module(module)
    out = []
    for n, v in vars(mod).items():
        if n.startswith("_") or isinstance(v, (types.FunctionType, types.ModuleType, type)):
            continue
        if callable(v):
            continue
        out.append(n)
    return out


if __name__ == "__main__":
    module, names, path = sys.argv[1], sys.argv[2].split(","), sys.argv[3]
    if names == ["*"]:
        names = module_data_names(module)
    src = importlib.import_module(module).__file__
    header = (f"// GENERATED from astrology `{os.path.relpath(src, os.environ.get('ASTROLOGY_DIR', '../astrology'))}` "
              "by tool/astrology_parity/py_to_dart_data.py. Do not edit.\n"
              f"/// Data port of `{module}`.")
    with open(path, "w") as fh:
        fh.write(emit(module, names, header, os.environ.get("DART_IMPORTS", "")))
