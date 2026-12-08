"""Compile-check every pass of a MagicLoader pack against the prelude stub (glslangValidator, GLSL ES 3.00)."""
import re, subprocess, sys, os, tempfile
pack = sys.argv[1]; here = os.path.dirname(os.path.abspath(__file__))
ini = open(os.path.join(pack, "pack.ini"), encoding="utf-8").read()
opts = re.findall(r"^\[option:([a-z0-9_]+)\]", ini, re.M)
passes = re.findall(r"^\[pass:([a-z0-9_]+)\]\s*\n(?:[^\[]*?)fragment\s*=\s*(\S+)", ini, re.M)
prelude = open(os.path.join(here, "prelude.glsl")).read()
def inline(path, seen):
    out = []
    for line in open(path, encoding="utf-8"):
        m = re.match(r'\s*#include\s+"([^"]+)"', line)
        if m:
            p = os.path.join(pack, m.group(1))
            if p not in seen: seen.add(p); out.append(inline(p, seen))
        else: out.append(line)
    return "".join(out)
ok = True
for i, (name, frag) in enumerate(passes):
    head = prelude + "".join(f"uniform float opt_{o};\n" for o in opts)
    head += "".join(f"uniform sampler2D pass_{n};\n" for n, _ in passes[:i])
    body = re.search(r"^\[pass:" + name + r"\]\s*\n([^\[]*)", ini, re.M).group(1)
    if re.search(r"^history\s*=\s*true", body, re.M): head += f"uniform sampler2D prev_{name};\n"
    src = head + inline(os.path.join(pack, frag), set())
    with tempfile.NamedTemporaryFile("w", suffix=".frag", delete=False) as f: f.write(src)
    r = subprocess.run(["glslangValidator", f.name], capture_output=True, text=True)
    q = subprocess.run(["glslangValidator", "-l", "-q", f.name], capture_output=True, text=True).stdout
    samplers = len(re.findall(r"^\w+: offset.*type 8b(?:5e|62)", q, re.M))
    status = "OK " if r.returncode == 0 else "ERR"
    if r.returncode: ok = False; print("\n".join([l for l in r.stdout.splitlines() if "ERROR" in l][:6]))
    print(f"{status} {name} ({frag}) samplers={samplers}")
    if samplers > 16: ok = False; print("   too many samplers for a phone GPU (16)")
    os.unlink(f.name)
print("ALL OK" if ok else "FAILED"); sys.exit(0 if ok else 1)
