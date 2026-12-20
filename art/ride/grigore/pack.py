"""Pack the owned keeper script without adding paths to the canonical project."""
from base64 import b64encode
from pathlib import Path
import sys
import zlib

here = Path(__file__).parent
glb = (here / "assets/grigore.glb").read_bytes()
chunks = b64encode(zlib.compress(glb, 9)).decode("ascii")
out = Path(sys.argv[1])
source = (here / "stablehand.source.gd").read_text()
with out.open("w") as script:
    script.write(source)
    script.write(f"\n# Generated from human/model.py and human/pack.py.\nconst _MODEL_SIZE := {len(glb)}\n")
    script.write("const _MODEL_PARTS := [\n")
    for start in range(0, len(chunks), 3000):
        script.write(f"\t'{chunks[start:start+3000]}',\n")
    script.write("]\n")
