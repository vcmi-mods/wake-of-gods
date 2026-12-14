#!/usr/bin/env python3
"""Non-destructive English export and scoped runtime projections for WoG.

The Weblate English files are authoritative for existing keys. Export is additive:
new keys are imported; edits/removals are reported for explicit review. Runtime
projections preserve the original submod scope of manually referenced strings.
"""
import argparse
import json
from pathlib import Path, PurePosixPath
import sys

MANIFEST = '.github/translation_scopes.json'
MASTER = 'content/translation/english.json'


def load(path):
    text = path.read_text(encoding='utf-8-sig')
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        import jstyleson
        return jstyleson.loads(text)


def strings(path):
    data = load(path)
    if not isinstance(data, dict) or not all(isinstance(k, str) and isinstance(v, str) for k, v in data.items()):
        raise ValueError(f'Expected a flat string dictionary: {path}')
    return data


def parts(path):
    p = PurePosixPath(str(path).replace('\\', '/'))
    if p.is_absolute() or '..' in p.parts or not p.parts or ':' in str(p):
        raise ValueError(f'Invalid relative resource path: {path}')
    return p.parts


def ci_path(root, relative):
    """Resolve existing spelling as VCMI does; reject ambiguous case twins."""
    current = root
    for part in parts(relative):
        matches = [p for p in current.iterdir() if p.name.casefold() == part.casefold()] if current.is_dir() else []
        if len(matches) > 1:
            raise ValueError(f'Ambiguous case-insensitive path: {current / part}')
        if matches and matches[0].is_symlink():
            raise ValueError(f'Unexpected symlink: {matches[0]}')
        current = matches[0] if matches else current / part
    return current


def mods(root):
    manifest = ci_path(root, 'mod.json')
    if not manifest.is_file():
        return
    yield root, manifest
    sub = ci_path(root, 'Mods')
    if sub.is_dir():
        for d in sorted(sub.iterdir()):
            if d.is_dir() and not d.is_symlink():
                yield from mods(d)


def write(path, data):
    if path.exists() and strings(path) == data:
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + '.localization-tmp')
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent='\t', separators=(',', ' : ')) + '\n', encoding='utf-8')
    tmp.replace(path)
    return True


def refresh(root, export):
    """Import only canonical export files; never delete existing files or keys."""
    root, export = root.resolve(), export.resolve()
    if root == export or export.is_relative_to(root) or root.is_relative_to(export):
        raise ValueError('Export must be a separate directory')
    known = {d.relative_to(root).as_posix().casefold(): d for d, _ in mods(root)}
    if not export.is_dir():
        raise ValueError(f'Missing export directory: {export}')
    plans, seen = [], set()
    for src in sorted(export.rglob('*')):
        if not src.is_file():
            continue
        rel = src.relative_to(export)
        suffix = tuple(s.casefold() for s in rel.parts[-3:])
        if suffix != ('content', 'translation', 'english.json') or src.is_symlink():
            raise ValueError(f'Unexpected export file: {rel}')
        owner = PurePosixPath(*rel.parts[:-3]).as_posix().casefold()
        if owner not in known:
            raise ValueError(f'Export refers to unknown submod: {rel}')
        dest = ci_path(known[owner], 'content/translation/english.json')
        folded = str(dest).casefold()
        if folded in seen:
            raise ValueError(f'Duplicate export destination: {rel}')
        seen.add(folded)
        incoming = strings(src)
        existing = strings(dest) if dest.exists() else {}
        new = {k: v for k, v in incoming.items() if k not in existing}
        changed = sorted(k for k, v in incoming.items() if k in existing and existing[k] != v)
        omitted = sorted(k for k in existing if k not in incoming)
        plans.append((dest, {**existing, **new}, len(new), changed, omitted))
    if not plans:
        raise ValueError('Empty English export; refusing refresh')
    for dest, data, added, changed, omitted in plans:
        print(f'{dest.relative_to(root)}: +{added}; preserved {len(changed)} changed and {len(omitted)} omitted keys')
        for key in changed:
            print(f'  REVIEW changed source value: {key}')
        for key in omitted:
            print(f'  REVIEW missing from export: {key}')
        write(dest, data)


def scope_plans(root):
    rules = load(root / MANIFEST)
    master = strings(ci_path(root, MASTER))
    result, seen = [], set()
    for rule in rules['scopes']:
        owner = ci_path(root, rule['mod'])
        if not ci_path(owner, 'mod.json').is_file():
            raise ValueError(f'Unknown runtime owner: {rule["mod"]}')
        content = ci_path(owner, 'content')
        output = ci_path(content, rule['runtime'])
        if output.name.casefold() != 'runtimeenglish.json':
            raise ValueError(f'Unexpected runtime projection name: {output}')
        if str(output).casefold() in seen:
            raise ValueError(f'Duplicate runtime destination: {output}')
        seen.add(str(output).casefold())
        data = {}
        for source in rule['sources']:
            path = ci_path(root, source['file'])
            source_data = master if path == ci_path(root, MASTER) else strings(path)
            for key in source['keys']:
                if key in data or key not in source_data:
                    raise ValueError(f'Duplicate or missing canonical key {key!r} in {path}')
                data[key] = source_data[key]
        result.append((output, data))
    return result


def sync(root, check_only=False):
    plans = scope_plans(root)  # validate all inputs before touching any output
    changed = 0
    for path, data in plans:
        if check_only:
            if not path.is_file() or strings(path) != data:
                raise ValueError(f'Stale runtime projection: {path}')
        else:
            changed += write(path, data)
    print(f'{len(plans)} scoped projections, {sum(len(d) for _, d in plans)} strings; {changed} files updated')


def check_references(root):
    errors, checked, nmods = [], 0, 0
    for owner, manifest in mods(root):
        nmods += 1
        config = load(manifest)
        content = ci_path(owner, 'content')
        sections = [('base', config)] + [(k, v) for k, v in config.items() if isinstance(v, dict) and 'translations' in v]
        for language, section in sections:
            for reference in section.get('translations', []):
                if not isinstance(reference, str):
                    raise ValueError(f'Non-string translation reference in {manifest}')
                path = ci_path(content, reference if reference.lower().endswith('.json') else reference + '.json')
                checked += 1
                if not path.is_file():
                    errors.append(f'{manifest.relative_to(root)} [{language}]: {reference}')
                else:
                    strings(path)
    if not nmods:
        raise ValueError('No mod.json found')
    if errors:
        raise ValueError('Missing translation references:\n' + '\n'.join(errors))
    print(f'PASS: {checked} translation references in {nmods} mod manifests')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('action', choices=['refresh', 'sync', 'check'])
    p.add_argument('--root', type=Path, default=Path.cwd())
    p.add_argument('--export', type=Path)
    args = p.parse_args()
    root = args.root.resolve()
    try:
        if args.action == 'refresh':
            if args.export is None:
                p.error('refresh requires --export')
            refresh(root, args.export)
        elif args.action == 'sync':
            sync(root)
            check_references(root)
        else:
            sync(root, check_only=True)
            check_references(root)
    except (ValueError, OSError) as exc:
        print(f'Localization integrity failure: {exc}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
