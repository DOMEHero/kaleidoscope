"""Compile a local catalog. No network, system account lookup or desktop installation."""
import json
from pathlib import Path
import re
import shutil
import sys

def read(path, seen, loader):
    path = path.resolve(strict=True)
    if path in seen:
        raise ValueError(f"recursive include: {path}")
    seen.add(path)
    data = json.loads(path.read_text())
    if set(data) - {"include", "themes", "loader"}:
        raise ValueError(f"unknown configuration field in {path}")
    if "loader" in data:
        entry = data["loader"]
        if loader or set(entry) != {"uuid","path"} or not re.fullmatch(
                r"[0-9a-fA-F]{4}-[0-9a-fA-F]{4}", entry["uuid"]) or not re.fullmatch(
                r"/(?:[a-zA-Z0-9_-]+/)+[a-zA-Z0-9_.-]+[.]efi", entry["path"], re.I):
            raise ValueError("expected one FAT UUID and an absolute EFI loader path")
        loader.update(entry)
    if "include" in data:
        yield from read(path.parent / data["include"], seen, loader)
    for row in data["themes"]:
        yield path.parent, row

def compile_config(path, out, stages):
    grub, sddm, ids, owners, paths = [], [], set(), set(), set()
    loader = {}
    for root, row in read(path, set(), loader):
        key = row.get("id")
        if type(key) is not int or not 0 < key <= 0xffffffff or key in ids:
            raise ValueError(f"invalid or duplicate theme id: {key}")
        ids.add(key)
        if set(row) - {"id","account","grub","sddm","adapter"} or not ("grub" in row or "sddm" in row):
            raise ValueError(f"invalid theme fields for {key}")
        name = row.get("account", "")
        complete = "grub" in row and "sddm" in row
        if not isinstance(name, str) or name.strip() != name or any(c.isspace() or c == chr(0) for c in name):
            raise ValueError(f"invalid account for {key}")
        if (complete and not name) or (name and ("sddm" not in row or name in owners)):
            raise ValueError(f"complete sets require a unique login account: {key}")
        if name:
            owners.add(name)
        for side, entry in [("grub","theme.txt"), ("sddm","Main.qml")]:
            if side not in row:
                continue
            src = (root / Path(row[side]).expanduser()).resolve()
            if (side,src) in paths:
                raise ValueError(f"duplicate {side} path: {src}")
            paths.add((side,src))
            if side == "grub":
                grub.append(dict(id=key, complete=complete))
                dest = out / "grub-extension/themes" / str(key)
            else:
                adapter = row.get("adapter","generic")
                if adapter not in ("generic","Astronaut","MineSDDM"):
                    raise ValueError(f"unknown adapter {adapter}")
                sddm.append(dict(id=key, complete=complete, account=name,
                                 sddm=dict(theme=src.name, adapter=adapter)))
                dest = out / "sddm-extension/theme/originals" / str(key)
            if side not in stages:
                continue
            if not (src / entry).is_file() or out.resolve().is_relative_to(src):
                raise ValueError(f"expected a dedicated theme directory containing {src / entry}")
            shutil.copytree(src, dest, ignore=shutil.ignore_patterns(".git", ".github", "result", "__pycache__"))
            if side == "sddm" and adapter == "MineSDDM" and (src.parent/"LICENCE").is_file():
                shutil.copyfile(src.parent/"LICENCE",dest/"LICENCE")
    if not (1 <= len(grub) <= 124 and 1 <= len(sddm) <= 124):
        raise ValueError("provide 1 to 124 themes per stage")
    if any(not r["complete"] for r in grub) and all(r["complete"] for r in sddm):
        raise ValueError("standalone GRUB needs at least one standalone SDDM theme")
    data = dict(grub=grub, sets=sddm, names=sorted(owners), loader=loader or None)
    (out/"modules/catalog.json").write_text(json.dumps(data))
    if "sddm" in stages:
        (out/"sddm-extension/catalog.json").write_text(json.dumps(sddm))

if __name__ == "__main__":
    compile_config(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3:])
