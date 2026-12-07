# =============================================================================
# APMon - EdgeTX Monitor for ArduPilot
# File: tests/test_screenshot_import.py
# Purpose: Check screenshot selection, pixel conversion, naming and safe import.
# Project version: 1.6.0
# Updated: 2026-12-07
# Authors: Christian Baun
# Development assistance: OpenAI Codex CLI (code, tests and documentation)
# SPDX-License-Identifier: Apache-2.0
# See LICENSE in the repository.
# =============================================================================

import contextlib
from datetime import datetime
import io
import os
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch

import import_screenshots

try:
    from PIL import Image
except ImportError:
    Image = None


@unittest.skipIf(Image is None, 'Pillow is not installed')
class ScreenshotImportTests(unittest.TestCase):
    sw_args = ('--display', 'sw', '--view', 'overview', '--lang', 'en')
    erase_flag = '--erase-screenshots-on-radio'

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name) / 'repo'
        self.root.mkdir()
        (self.root / 'VERSION').write_text('0.2.0\n')
        self.card = Path(temp.name) / 'radio'
        self.files = self.card / 'SCREENSHOTS'
        for folder in ('MODELS', 'RADIO', 'SCRIPTS', 'SCREENSHOTS'):
            (self.card / folder).mkdir(parents=True)
        self.output = self.root / 'images' / 'screenshots'

    def run_import(self, *args):
        stdout = io.StringIO()
        with patch.object(import_screenshots, 'ROOT', self.root), \
                patch.object(sys, 'argv', ['import_screenshots.py', '--sd', str(self.card), *args]), \
                contextlib.redirect_stdout(stdout):
            import_screenshots.main()
        return stdout.getvalue()

    def make_sw_bmp(self, name):
        # The real 128x64 EdgeTX BMP has a 4-bit grayscale palette.
        pixels = bytes([0xF0]) * (128 * 64 // 2)
        offset = 14 + 40 + 16 * 4
        file_header = struct.pack('<2sIHHI', b'BM', offset + len(pixels), 0, 0, offset)
        info_header = struct.pack('<IiiHHIIiiII', 40, 128, 64, 1, 4, 0, len(pixels), 0, 0, 16, 0)
        palette = b''.join(bytes((v, v, v, 0)) for v in range(0, 256, 17))
        path = self.files / name
        path.write_bytes(file_header + info_header + palette + pixels)
        return path

    def test_preview_then_import_all_new_edge_tx_bmps(self):
        older = self.make_sw_bmp('screen-2026-11-19-083000.bmp')
        capture = self.make_sw_bmp('screen-2026-11-20-090305.BMP')
        os.utime(older, (capture.stat().st_mtime + 60,) * 2)
        original = capture.read_bytes()
        args = ('--display', 'sw', '--radio', 'GX12', '--view', 'overview', '--lang', 'de', '--scale', '4')
        filename = 'apmon-sw-gx12-overview-de-v0.2.0-2026-11-20-090305-4x.png'
        older_filename = 'apmon-sw-gx12-overview-de-v0.2.0-2026-11-19-083000-4x.png'
        preview = self.run_import(*args)
        self.assertLess(preview.index(filename), preview.index(older_filename))
        self.assertIn('Preview only', preview)
        self.assertFalse(self.output.exists())
        self.assertIn('Imported 2 screenshot', self.run_import(*args, '--apply'))
        with Image.open(self.output / filename) as png:
            self.assertEqual(png.size, (512, 256))
            self.assertEqual(png.getpixel((3, 0)), (255, 255, 255))
            self.assertEqual(png.getpixel((4, 0)), (0, 0, 0))
        self.assertEqual(capture.read_bytes(), original)
        self.assertIn('Imported 0 screenshot', self.run_import(*args, '--apply'))

    def test_imports_only_new_captures_when_metadata_changes(self):
        old = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        self.run_import('--display', 'sw', '--view', 'overview', '--lang', 'de',
                        '--scale', '4', '--file', old.name, '--apply')
        # Both new files have the old capture's timestamp or pixels, but not both.
        Image.new('RGB', (128, 64), 'red').save(old.with_suffix('.png'))
        self.make_sw_bmp('screen-2026-11-20-090306.bmp')
        args = ('--display', 'sw', '--view', 'flight', '--lang', 'en', '--version', '0.2.1', '--apply')
        output = self.run_import(*args)
        self.assertIn('Already imported: ' + old.name, output)
        self.assertIn('Imported 2 screenshot', output)
        self.assertEqual(len(list(self.output.glob('*.png'))), 3)
        self.assertIn('Imported 0 screenshot', self.run_import(*args))

    def test_empty_folder_is_a_no_op(self):
        self.assertIn('No BMP or PNG screenshots found',
                      self.run_import('--display', 'sw', '--view', 'menu', '--lang', 'de', '--apply'))
        self.assertFalse(self.output.exists())

    def test_erase_requires_apply_and_is_not_allowed_with_list(self):
        capture = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        for args in (self.sw_args, ('--list',), ('--list', '--apply')):
            with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                self.run_import(*args, self.erase_flag)
        self.assertTrue(capture.is_file())
        self.assertFalse(self.output.exists())

    def test_erase_only_selected_original_after_import(self):
        capture = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        other = self.make_sw_bmp('screen-2026-11-20-090306.bmp')
        unrelated = self.files / 'readme.txt'
        unrelated.write_text('leave me alone')
        link = self.files / 'linked.bmp'
        link.symlink_to(other)
        output = self.run_import(*self.sw_args, '--file', capture.name, '--apply', self.erase_flag)
        self.assertIn('Imported 1 screenshot', output)
        self.assertIn(f'Erased from SD card: {capture.name}', output)
        self.assertFalse(capture.exists())
        self.assertEqual(set(self.files.iterdir()), {other, unrelated, link})
        with Image.open(next(self.output.iterdir())) as image:
            self.assertEqual(image.size, (128, 64))

    def test_erase_uses_verified_existing_import_without_creating_another(self):
        capture = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        self.run_import(*self.sw_args, '--scale', '4', '--apply')
        image = next(self.output.iterdir())
        content = image.read_bytes()
        output = self.run_import('--display', 'sw', '--view', 'menu', '--lang', 'de',
                                 '--apply', self.erase_flag)
        self.assertIn('Imported 0 screenshot', output)
        self.assertIn('Erased 1 screenshot', output)
        self.assertFalse(capture.exists())
        self.assertEqual(list(self.output.iterdir()), [image])
        self.assertEqual(image.read_bytes(), content)

    def test_conversion_failure_leaves_all_originals(self):
        good = self.make_sw_bmp('screen-2026-11-20-090306.bmp')
        bad = self.files / 'screen-2026-11-20-090305.bmp'
        bad.write_bytes(b'broken BMP')
        with self.assertRaises(OSError):
            self.run_import(*self.sw_args, '--apply', self.erase_flag)
        self.assertEqual(set(self.files.iterdir()), {good, bad})
        self.assertFalse(self.output.exists())

    def test_later_write_failure_leaves_all_originals(self):
        first = self.make_sw_bmp('screen-2026-11-20-090306.bmp')
        second = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        open_file = Path.open

        def fail_second(path, mode='r', *args, **kwargs):
            if mode == 'xb' and path.name.endswith('090305.png'):
                raise OSError('simulated write failure')
            return open_file(path, mode, *args, **kwargs)

        with patch.object(Path, 'open', fail_second), self.assertRaisesRegex(OSError, 'write failure'):
            self.run_import(*self.sw_args, '--apply', self.erase_flag)
        self.assertEqual(set(self.files.iterdir()), {first, second})
        self.assertEqual(len(list(self.output.glob('*.png'))), 1)

    def test_failed_read_back_leaves_original(self):
        capture = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        with patch.object(Path, 'read_bytes', return_value=b'unexpected local content'), \
                self.assertRaisesRegex(ValueError, 'Could not verify local copy'):
            self.run_import(*self.sw_args, '--apply', self.erase_flag)
        self.assertTrue(capture.is_file())

    def test_changed_original_is_not_deleted(self):
        capture = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        encode = import_screenshots.png_bytes

        def change_original(image):
            capture.write_bytes(b'changed after loading')
            return encode(image)

        with patch.object(import_screenshots, 'png_bytes', change_original), \
                self.assertRaisesRegex(ValueError, 'Changed during import'):
            self.run_import(*self.sw_args, '--apply', self.erase_flag)
        self.assertEqual(capture.read_bytes(), b'changed after loading')

    def test_inventory_and_mtime_for_renamed_capture(self):
        capture = self.files / 'menu.png'
        Image.new('RGB', (480, 320), (12, 20, 30)).save(capture)
        timestamp = datetime(2026, 11, 20, 14, 15, 16).timestamp()
        os.utime(capture, (timestamp, timestamp))
        (self.files / 'readme.txt').write_text('not a capture')
        (self.files / 'linked.png').symlink_to(capture)
        inventory = self.run_import('--list')
        self.assertIn('2026-11-20 14:15:16  menu.png  (file modification time)', inventory)
        self.assertNotIn('readme.txt', inventory)
        self.assertNotIn('linked.png', inventory)
        self.assertFalse(self.output.exists())
        self.run_import('--file', 'menu.png', '--display', 'color', '--radio', 'gx15',
                        '--view', 'menu', '--language', 'en', '--version', 'v0.2.1-rc.1', '--apply')
        with Image.open(self.output / 'apmon-color-gx15-menu-en-v0.2.1-rc.1-2026-11-20-141516.png') as png:
            self.assertEqual(png.size, (480, 320))
            self.assertEqual(png.getpixel((0, 0)), (12, 20, 30))

    def test_batch_uses_suffixes_without_overwriting_or_duplicating(self):
        first = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        second = first.with_suffix('.png')
        Image.new('RGB', (128, 64), 'red').save(second)
        args = ('--display', 'sw', '--view', 'messages', '--lang', 'en', '--apply')
        self.run_import(*args, '--file', first.name)
        filename = self.output / 'apmon-sw-messages-en-v0.2.0-2026-11-20-090305.png'
        original = filename.read_bytes()
        batch = ('--file', first.name, '--file', second.name)
        self.assertIn('Imported 1 screenshot', self.run_import(*args, *batch))
        self.assertTrue(filename.with_stem(filename.stem + '-02').exists())
        self.assertEqual(filename.read_bytes(), original)
        self.assertIn('Imported 0 screenshot', self.run_import(*args, *batch))
        self.assertEqual(len(list(self.output.iterdir())), 2)

    def test_rejects_mislabeled_display_path_traversal_and_redirected_destination(self):
        capture = self.make_sw_bmp('screen-2026-11-20-090305.bmp')
        with self.assertRaisesRegex(ValueError, 'COLOR expects'):
            self.run_import('--display', 'color', '--view', 'menu', '--lang', 'en', '--apply')
        self.assertFalse(self.output.exists())
        args = ('--display', 'sw', '--view', 'menu', '--lang', 'de', '--apply')
        with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
            self.run_import(*args, '--file', '../SCREENSHOTS/' + capture.name)
        self.output.parent.symlink_to(self.files, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, 'Refusing redirected'):
            self.run_import(*args)
        self.assertEqual(list(self.files.iterdir()), [capture])
