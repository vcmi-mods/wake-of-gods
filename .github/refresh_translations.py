#!/usr/bin/env python3
"""Refresh exported English sources without removing authored runtime texts."""
import argparse
import json
from pathlib import Path
import jstyleson
from merge_dirs import merge_directories_overwrite
from mod_metadata_common import find_mods, mod_json_path, child_ci, resolve_ci, load_jsonc


def merge(preferred, fallback):
    result = dict(fallback)
    for key, value in preferred.items():
        if isinstance(value, dict) and isinstance(result.get(key), dict):
            value = merge(value, result[key])
        result[key] = value
    return result


def runtime_english(root):
    result = set()
    for directory, _ in find_mods(root):
        cfg = load_jsonc(mod_json_path(directory))
        content = child_ci(directory, 'content')
        if content is None:
            continue
        for block in [cfg] + [v for v in cfg.values() if isinstance(v, dict)]:
            for entry in block.get('translations', []) or []:
                if isinstance(entry, str) and Path(entry).name.lower() == 'english.json':
                    path = resolve_ci(content, entry)
                    if path is None or not path.is_file():
                        raise FileNotFoundError(f'Missing runtime English translation: {directory}/{entry}')
                    result.add(path.resolve())
    return result


def normalize_ewm_cart_export(root):
    base_path = resolve_ci(root, "Mods/mapObjects/Mods/enhanced-war-machines-i/Content/translations/english.json")
    if base_path is None:
        return
    target = resolve_ci(root, "content/translation/english.json")
    if target is None or not target.is_file() or not base_path.is_file():
        raise FileNotFoundError("Missing EWM canonical English resource")
    base = jstyleson.loads(base_path.read_text(encoding="utf-8-sig"))
    data = jstyleson.loads(target.read_text(encoding="utf-8-sig"))
    keys = ["artifact.wake-of-gods.mapobjects.enhanced-war-machines-i.cartLevel%d.description" % n for n in range(2, 6)]
    if not all(isinstance(base.get(k), str) and base[k] for k in keys):
        raise ValueError("Missing EWM base cart descriptions")
    if any(data.get(k) != base[k] for k in keys):
        data.update({k: base[k] for k in keys})
        target.write_text(json.dumps(data, ensure_ascii=False, indent="\t", separators=(",", " : ")) + "\n", encoding="utf-8")


def refresh(source, root):
    source, root = source.resolve(), root.resolve()
    protected = runtime_english(root)
    planned = {}
    for exported in sorted(source.rglob('*')):
        if not exported.is_file() or exported.name.lower() != 'english.json':
            continue
        existing = resolve_ci(root, exported.relative_to(source).as_posix())
        if existing is None or not existing.is_file():
            continue
        old = jstyleson.loads(existing.read_text(encoding='utf-8-sig'))
        new = jstyleson.loads(exported.read_text(encoding='utf-8-sig'))
        if not isinstance(old, dict) or not isinstance(new, dict):
            raise ValueError(f'English translation must be an object: {existing}')
        # Runtime files retain their authored values; generated Weblate sources
        # take fresh values but retain keys absent from the current export.
        merged = merge(old, new) if existing.resolve() in protected else merge(new, old)
        if merged != new:
            planned[existing] = merged
    if not merge_directories_overwrite(str(source), str(root)):
        raise RuntimeError('Translation export merge failed')
    for path, data in planned.items():
        path.write_text(json.dumps(data, ensure_ascii=False, indent='\t', separators=(',', ' : ')) + '\n', encoding='utf-8')
        print(f'Preserved authored/previous English entries: {path.relative_to(root)}')
    runtime_english(root)
    normalize_ewm_cart_export(root)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('source', type=Path)
    parser.add_argument('root', type=Path)
    args = parser.parse_args()
    refresh(args.source, args.root)
