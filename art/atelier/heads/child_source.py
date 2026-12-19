"""Fetch the exact CC0 hm08 topology and the targets used in the child sculpts."""

from collections import defaultdict
from functools import lru_cache
import gzip
from hashlib import sha256
from pathlib import Path
from urllib.request import urlopen


REVISION = '232321450cb8f1090efb30dd70465c6749dc94d6'
UPSTREAM = f'https://raw.githubusercontent.com/makehumancommunity/mpfb2/{REVISION}/'
DEFAULT_CACHE = Path.home() / '.cache/duelkit/mpfb-hm08'

# Pinned upstream paths and SHA-256 digests of the original compressed source files.
FILES = {
    'base.obj': ('src/mpfb/data/3dobjs/', '8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c'),
    'african-female-baby': ('macrodetails/', '599de515efcd75069fe5186621c489d630c0a2d91a46ba1cc97966f98aae271e'),
    'african-female-child': ('macrodetails/', '71478670a8285dc6469e10e74e4746c75fef0592190e4eb3a63130178e4fd865'),
    'african-male-baby': ('macrodetails/', 'e1000bed670bad91be11a6bbd3783975b3e9303ce85852635a5964078d52e339'),
    'african-male-child': ('macrodetails/', '578c3aad252de0868da7445d095f5acd8925b182c80812154065a37687c29b72'),
    'asian-female-baby': ('macrodetails/', '4edf83ee2a3c103fce63756e1ed24571841d40dc2dc1bfbc6213e2e93d14003a'),
    'asian-female-child': ('macrodetails/', '3791c73a4a0e05e475d88341ce32f29a6eeefb054217e900497a1723e89bf70d'),
    'asian-male-baby': ('macrodetails/', '1cf994fc7a23aa2ab369aa3dcb1a48b36f7db6c46f47e72558907b1d3f76e2b9'),
    'asian-male-child': ('macrodetails/', 'f2a9d1ba67aa79b613ff4ce245787b1ff2c7420f34d63bc7cfb5df2950b623e2'),
    'caucasian-female-baby': ('macrodetails/', '400eecd4da943ce1018e0bd008d46249f7f1aca1280737d13fe13bc4ef819fcc'),
    'caucasian-female-child': ('macrodetails/', 'ad1ce6b7955e4d610b75648ebdcc456cc8aa7e9e46af399f65265164ea39c844'),
    'caucasian-male-baby': ('macrodetails/', 'b8806d6636653b72da0514321f939061d224d90237c6bf758e4198daef805abb'),
    'caucasian-male-child': ('macrodetails/', '18188350f6cfca20725f4057ba207ac5c7c759bfcc5badb212edabfd8563a544'),
    'eye-left-closure': ('expression/', 'ff0d21ceb6da55fe51e03b48a7562a650924fea9bef0c686fcd7aa44d16422ed'),
    'eye-right-closure': ('expression/', '2b7be6bc65845d77e5f83b7bf852090854747e448644997795fa59b6cf76122d'),
    'eye-left-opened-up': ('expression/', '842d95f9f0af1807ecf45c79a1def61152a253f0696afce41aa76156be697117'),
    'eye-right-opened-up': ('expression/', '56f07d192a9321437cf6bdadc7800331316e3430ae29e9ce24f957639ccc0224'),
    'eyebrows-left-up': ('expression/', 'e0be77b6846c62ecc54d589ad1430a2b1a145e8ec067507fae181bd7e6a4eb54'),
    'eyebrows-right-up': ('expression/', '66060c97949f4fb414fb1b731379f9ca5bcc000e4184ee1f7d527d94b70b14e8'),
    'mouth-compression': ('expression/', 'c1dad4335810949a4591794023de4cf502a677c0aa59d40f7e70b99d4aac20c1'),
    'mouth-corner-puller': ('expression/', 'd881bb8feda2637bdaef2c7d7c6bed12f0be5914949e5a2cb9b06a583af412c0'),
    'mouth-open': ('expression/', 'dc1260a8728d93a9c52d6b35b5f55ad39ab8096090acd5ccad7f973c26e28818'),
    'mouth-pursing': ('expression/', '9a5968be7a322d01db28490667746e711ca05d679aeaf7273b25f71c89d1bd49'),
    'LICENSE.ASSETS.md': ('', 'f6089cba01cb570a24712b41ab8a586ccd3cc5ef53dc266ca50b95c288956d2c'),
}


class Source:
    def __init__(self, folder, fetch=False):
        self.files = {}
        for key, (family, digest) in FILES.items():
            remote = family + key
            if family in ('macrodetails/', 'expression/'):
                fname = key + '.target.gz'
                section = 'units/caucasian/' if family == 'expression/' else ''
                remote = f'src/mpfb/data/targets/{family}{section}{fname}'
            else:
                fname = key
            path = folder / fname
            if path.exists():
                data = path.read_bytes()
            elif fetch:
                with urlopen(UPSTREAM + remote, timeout=30) as response:
                    data = response.read()
            else:
                raise FileNotFoundError(f'{path} missing. Pass --fetch-child-source to acquire it.')
            if sha256(data).hexdigest() != digest:
                raise ValueError(f'Checksum failed for {path}')
            if not path.exists():
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(data)
            self.files[key] = data
        self.vertices = []
        self.groups = defaultdict(list)
        for row in self.files['base.obj'].decode('ascii').splitlines():
            if row.startswith('v '):
                self.vertices.append(tuple(map(float, row.split()[1:])))
            elif row.startswith('g '):
                group = row.split()[1]
            elif row.startswith('f '):
                self.groups[group].append(tuple(int(field.split('/')[0])-1 for field in row.split()[1:]))

    @lru_cache(maxsize=None)
    def target(self, key):
        result = {}
        for line in gzip.decompress(self.files[key]).decode('ascii').splitlines():
            if line.strip() and not line.startswith('#'):
                index, *values = line.split()
                result[int(index)] = tuple(map(float, values))
        return result

    def ids(self, group):
        return sorted({i for face in self.groups[group] for i in face})
