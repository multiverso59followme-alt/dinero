# Uso: pck_add.py entrada.pck salida.pck ruta_en_pck=archivo_local ...
# Agrega (o reemplaza) archivos en un .pck de Godot 4 (formato 3).
import sys, struct, hashlib
src, dst, *pares = sys.argv[1:]
d = open(src, 'rb').read()
assert d[:4] == b'GDPC'
fmt, ma, mi, pa, flags = struct.unpack('<5I', d[4:24])
assert fmt in (3, 4) and flags == 2, (fmt, flags)
base, diroff = struct.unpack('<QQ', d[24:40])
off = diroff
n, = struct.unpack('<I', d[off:off+4]); off += 4
entradas = []
for _ in range(n):
    l, = struct.unpack('<I', d[off:off+4]); off += 4
    p = d[off:off+l].rstrip(b'\0').decode(); off += l
    o, s = struct.unpack('<QQ', d[off:off+16]); off += 16
    md5 = d[off:off+16]; off += 16
    f, = struct.unpack('<I', d[off:off+4]); off += 4
    entradas.append([p, o, s, md5, f])
nuevos = {}
for par in pares:
    ruta, local = par.split('=', 1)
    nuevos[ruta] = open(local, 'rb').read()
entradas = [e for e in entradas if e[0] not in nuevos]
datos = bytearray(d[:diroff])
for ruta, contenido in nuevos.items():
    while len(datos) % 32: datos.append(0)
    o = len(datos) - base
    datos += contenido
    entradas.append([ruta, o, len(contenido), hashlib.md5(contenido).digest(), 0])
while len(datos) % 32: datos.append(0)
nuevo_dir = len(datos)
datos += struct.pack('<I', len(entradas))
for p, o, s, md5, f in entradas:
    b = p.encode()
    b += b'\0' * ((4 - len(b) % 4) % 4)  # relleno hasta múltiplo de 4
    datos += struct.pack('<I', len(b)) + b + struct.pack('<QQ', o, s) + md5 + struct.pack('<I', f)
datos[32:40] = struct.pack('<Q', nuevo_dir)
open(dst, 'wb').write(datos)
print('ok', len(entradas), 'archivos')
