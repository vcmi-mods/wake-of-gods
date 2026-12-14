import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest

import localization_integrity as loc


class LocalizationTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name) / 'repo'
        self.export = Path(self.temp.name) / 'export'
        self.put(self.root / 'mod.json', {'name': 'Root', 'english': {'translations': ['translation/english.json']}})
        self.put(self.root / 'content/translation/english.json', {'own.a': 'Existing', 'own.b': 'Keep omitted'})
        self.sub = self.root / 'Mods' / 'CaseSensitive'
        self.put(self.sub / 'mod.json', {'translations': ['translations/runtimeEnglish.json']})
        self.put(self.sub / 'Content/translation/english.json', {'core.override': 'Conditional only'})
        self.runtime = self.sub / 'Content/translations/runtimeEnglish.json'
        self.rules = {'scopes': [{'mod': 'Mods/CaseSensitive', 'runtime': 'translations/runtimeEnglish.json', 'sources': [
            {'file': loc.MASTER, 'keys': ['own.a', 'own.b']},
            {'file': 'Mods/CaseSensitive/Content/translation/english.json', 'keys': ['core.override']},
        ]}]}
        self.put(self.root / loc.MANIFEST, self.rules)

    def put(self, path, value):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(value), encoding='utf-8')

    def read(self, path):
        return json.loads(path.read_text(encoding='utf-8'))

    def quiet(self, fn, *args, **kwargs):
        with contextlib.redirect_stdout(io.StringIO()):
            return fn(*args, **kwargs)

    def test_refresh_additive_and_idempotent(self):
        self.put(self.export / 'Content/translation/english.json', {'own.a': 'Unexpected override', 'own.c': 'New'})
        self.put(self.export / 'Mods/casesensitive/Content/translation/english.json', {'core.override': 'Unexpected changed value', 'scope.new': 'New scoped'})
        manual = self.sub / 'Content/translations/wikiEnglish.json'
        self.put(manual, {'wiki': 'Protected'})
        self.quiet(loc.refresh, self.root, self.export)
        self.assertEqual(self.read(self.root / loc.MASTER), {'own.a': 'Existing', 'own.b': 'Keep omitted', 'own.c': 'New'})
        self.assertEqual(self.read(self.sub / 'Content/translation/english.json'), {'core.override': 'Conditional only', 'scope.new': 'New scoped'})
        self.assertEqual(self.read(manual), {'wiki': 'Protected'})
        before = {p: p.read_bytes() for p in self.root.rglob('*') if p.is_file()}
        self.quiet(loc.refresh, self.root, self.export)
        self.assertEqual(before, {p: p.read_bytes() for p in self.root.rglob('*') if p.is_file()})

    def test_omitted_file_preserved(self):
        self.put(self.export / 'Content/translation/english.json', {'own.a': 'Existing'})
        self.quiet(loc.refresh, self.root, self.export)
        self.assertTrue((self.sub / 'Content/translation/english.json').exists())

    def test_unknown_export_rejected_before_writes(self):
        self.put(self.export / 'Content/translation/english.json', {'own.c': 'New'})
        self.put(self.export / 'Mods/Unknown/Content/translation/english.json', {'x': 'y'})
        before = (self.root / loc.MASTER).read_bytes()
        with self.assertRaises(ValueError):
            self.quiet(loc.refresh, self.root, self.export)
        self.assertEqual((self.root / loc.MASTER).read_bytes(), before)

    def test_empty_export_rejected(self):
        self.export.mkdir()
        with self.assertRaises(ValueError):
            self.quiet(loc.refresh, self.root, self.export)

    def test_non_dictionary_export_rejected(self):
        self.put(self.export / 'Content/translation/english.json', {'own.c': {'not': 'a string'}})
        with self.assertRaises(ValueError):
            self.quiet(loc.refresh, self.root, self.export)

    def test_runtime_scope_and_references(self):
        self.quiet(loc.sync, self.root)
        self.quiet(loc.sync, self.root, check_only=True)
        self.quiet(loc.check_references, self.root)
        self.assertEqual(self.read(self.runtime), {'own.a': 'Existing', 'own.b': 'Keep omitted', 'core.override': 'Conditional only'})
        self.assertNotIn('core.override', self.read(self.root / loc.MASTER))
        self.runtime.unlink()
        with self.assertRaises(ValueError):
            self.quiet(loc.check_references, self.root)

    def test_stale_runtime_rejected_and_resynced(self):
        self.quiet(loc.sync, self.root)
        self.put(self.root / loc.MASTER, {'own.a': 'Edited in Weblate source', 'own.b': 'Keep omitted'})
        with self.assertRaises(ValueError):
            self.quiet(loc.sync, self.root, check_only=True)
        self.quiet(loc.sync, self.root)
        self.assertEqual(self.read(self.runtime)['own.a'], 'Edited in Weblate source')

    def test_missing_canonical_key_rejected_before_writes(self):
        self.quiet(loc.sync, self.root)
        before = self.runtime.read_bytes()
        self.put(self.root / loc.MASTER, {'own.a': 'Changed'})
        with self.assertRaises(ValueError):
            self.quiet(loc.sync, self.root)
        self.assertEqual(self.runtime.read_bytes(), before)

    def test_reference_case_and_extension(self):
        self.quiet(loc.sync, self.root)
        self.put(self.sub / 'mod.json', {'translations': ['Translations/RuntimeEnglish']})
        self.quiet(loc.check_references, self.root)

    def test_missing_language_reference_is_error(self):
        self.quiet(loc.sync, self.root)
        self.put(self.sub / 'mod.json', {'translations': ['translations/runtimeEnglish.json'], 'polish': {'translations': ['missing.json']}})
        with self.assertRaises(ValueError):
            self.quiet(loc.check_references, self.root)

    def test_ambiguous_path_rejected(self):
        self.put(self.root / 'Content/translation/english.json', {'another': 'source'})
        with self.assertRaises(ValueError):
            loc.ci_path(self.root, loc.MASTER)

    def test_traversal_rejected(self):
        with self.assertRaises(ValueError):
            loc.ci_path(self.root, '../other')


if __name__ == '__main__':
    unittest.main()
