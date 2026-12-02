# Convierte un .gdc (Godot 4.7, tokens binarios v101) en texto legible.
import sys, struct, zstandard
TIPOS = ("EMPTY ANNOTATION IDENTIFIER LITERAL < <= > >= == != and or not && || ! & | ~ ^ << >> + - * ** / % = += -= *= **= /= %= <<= >>= &= |= ^= "
 "if elif else for while break continue pass return match when as assert await breakpoint class class_name const enum extends func in is namespace preload self signal static super trait var void yield "
 "[ ] { } ( ) , ; . .. ... : $ -> _ NEWLINE INDENT DEDENT PI TAU INF NAN VCS ` ? ERROR EOF").split()
def variant(b, o):
    h, = struct.unpack_from('<I', b, o); t = h & 0xFF; f64 = h & (1 << 16); o += 4
    if t == 0: return 'null', o
    if t == 1: v, = struct.unpack_from('<I', b, o); return ('true' if v else 'false'), o + 4
    if t == 2:
        if f64: v, = struct.unpack_from('<q', b, o); return str(v), o + 8
        v, = struct.unpack_from('<i', b, o); return str(v), o + 4
    if t == 3:
        if f64: v, = struct.unpack_from('<d', b, o); return repr(v), o + 8
        v, = struct.unpack_from('<f', b, o); return repr(v), o + 4
    if t in (4, 21, 22):
        if t == 22:
            n, = struct.unpack_from('<I', b, o)
            if n & 0x80000000:  # NodePath nuevo formato
                names, = struct.unpack_from('<I', b, o); names &= 0x7FFFFFFF
                subn, flags = struct.unpack_from('<II', b, o + 4); o += 12; parts = []
                for _ in range(names + subn):
                    l, = struct.unpack_from('<I', b, o); o += 4; parts.append(b[o:o+l].decode()); o += l + (-l % 4)
                return '^"' + '/'.join(parts) + '"', o
        l, = struct.unpack_from('<I', b, o); o += 4
        s = b[o:o+l].decode('utf-8', 'replace'); o += l + (-l % 4)
        return ('&' if t == 21 else '') + '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"', o
    if t in (5, 6):
        fmt = '<dd' if (f64 and t == 5) else ('<ii' if t == 6 else '<ff'); n = struct.calcsize(fmt)
        v = struct.unpack_from(fmt, b, o); return ('Vector2(%s, %s)' if t == 5 else 'Vector2i(%s, %s)') % v, o + n
    if t == 7:
        fmt = '<4d' if f64 else '<4f'; v = struct.unpack_from(fmt, b, o); return 'Rect2(%s, %s, %s, %s)' % v, o + struct.calcsize(fmt)
    if t == 9:
        fmt = '<3d' if f64 else '<3f'; v = struct.unpack_from(fmt, b, o); return 'Vector3(%s, %s, %s)' % v, o + struct.calcsize(fmt)
    if t == 20: v = struct.unpack_from('<4f', b, o); return 'Color(%.3f, %.3f, %.3f, %.3f)' % v, o + 16
    raise ValueError('tipo %d' % t)
def main(ruta):
    g = open(ruta, 'rb').read()
    ver, dec = struct.unpack_from('<II', g, 4)
    raw = g[12:] if dec == 0 else zstandard.ZstdDecompressor().decompress(g[12:], max_output_size=dec)
    nid, ncon, nlin, ntok = struct.unpack_from('<4I', raw, 0); o = 16
    ids = []
    for _ in range(nid):
        l, = struct.unpack_from('<I', raw, o); o += 4
        ids.append(''.join(chr(struct.unpack_from('<I', raw, o + 4*j)[0] ^ 0xb6b6b6b6) for j in range(l))); o += 4 * l
    cons = []
    for _ in range(ncon):
        v, o = variant(raw, o); cons.append(v)
    lineas = {}; cols = {}
    for _ in range(nlin):
        i, l = struct.unpack_from('<II', raw, o); o += 8; lineas[i] = l
    for _ in range(nlin):
        i, c = struct.unpack_from('<II', raw, o); o += 8; cols[i] = c
    out = []; actual = ''
    for i in range(ntok):
        if raw[o] & 0x80: tt, = struct.unpack_from('<I', raw, o); o += 4
        else: tt = raw[o]; o += 1
        o += 4  # línea
        tipo = tt & 0x7F; idx = tt >> 8
        if i in lineas:
            if actual: out.append(actual)
            actual = '\t' * (cols[i] - 1)
        if tipo == 2: txt = ids[idx]
        elif tipo == 1: txt = '@' + ids[idx]
        elif tipo == 3: txt = cons[idx]
        else: txt = TIPOS[tipo]
        sep = '' if (not actual.strip() or txt in ('(', ')', ',', '.', '[', ']', ':') or actual.endswith(('(', '[', '.', '@', '$')) ) else ' '
        if txt == '(' and actual and actual[-1].isalnum(): sep = ''
        actual += sep + txt
    out.append(actual)
    print('\n'.join(out))
main(sys.argv[1])
