"""Offline Olex2 bridge checks. Run with Python 3.8+.

No real Olex2 session, GPU or network is used. A disposable subprocess verifies
the UTF-8 worker protocol. One optional test uses cctbx to check site symmetry.
"""
from contextlib import redirect_stdout
from pathlib import Path
from types import SimpleNamespace
from unittest import mock
import io
import json
import os
import queue
import subprocess
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(HERE / 'olex2'))
try:
    from cctbx import sgtbx
except ImportError:
    sgtbx = None


def bridge_without_host():
    """Use the real functions, with only host registration and GUI calls disabled."""
    filename = HERE / 'olex2' / 'xtalrefine.py'
    module = SimpleNamespace(__file__=str(filename))
    body = filename.read_text('utf8')
    before, sep, after = body.rpartition('\ninstall_program()')
    if not sep or after.strip():
        raise RuntimeError('Review the plugin entry point before using this fixture.')
    modules = {
        'olx': SimpleNamespace(),
        'olexFunctions': SimpleNamespace(OV=SimpleNamespace(registerFunction=lambda *a: None)),
    }
    if sgtbx is None:
        modules['iotbx'] = SimpleNamespace(cif=None)
    with mock.patch.dict(sys.modules, modules):
        exec(compile(before, str(filename), 'exec'), vars(module))
    return module


bridge = bridge_without_host()


class CifTextCompatibility(unittest.TestCase):
    @unittest.skipIf(sgtbx is None, 'Requires iotbx')
    def test_original_experiment(self):
        mod = bridge.cif_metadata
        converter = SimpleNamespace(unicode_to_cif=lambda text: text)
        with tempfile.TemporaryDirectory() as root, mock.patch.dict(sys.modules, {'CifInfo': converter}):
            path = Path(root) / 'test.original.cif'
            path.write_text("data_x\n_diffrn_radiation_type synchrotron\n"
                            "_cell_measurement_temperature 120(2)\n_exptl_crystal_colour ?\n"
                            "_refine_ls_R_factor_gt 0.9\n_shelx_res_file 'old'\n", encoding='ascii')
            result, provenance = mod.cif.model.block(), {}
            mod.inherit_experiment(result, str(path), provenance)
            self.assertEqual(set(result.keys()), {'_diffrn_radiation_type', '_cell_measurement_temperature'})
            self.assertEqual(result['_diffrn_radiation_type'], 'synchrotron')
            path.write_text('data_a\n_x 1\ndata_b\n_x 2\n', encoding='ascii')
            with self.assertRaises(ValueError):
                mod.inherit_experiment(result, str(path), {})

    def test_legacy_converter(self):
        converter = SimpleNamespace(unicode_to_cif=lambda text: text)
        with mock.patch.dict(sys.modules, {'CifInfo': converter}):
            for value in ('?', 'Mo', 'Mo Kalpha', 'line1\r\nline2'):
                self.assertEqual(bridge.cif_metadata._text(value, '_test'), value.replace('\r\n', '\n'))
            with self.assertRaisesRegex(ValueError, 'CIF 1.1.*_test'):
                bridge.cif_metadata._text('\u6676', '_test')

    def test_pair_converter(self):
        converter = SimpleNamespace(unicode_to_cif=lambda text: ('converted', []))
        with mock.patch.dict(sys.modules, {'CifInfo': converter}):
            self.assertEqual(bridge.cif_metadata._text('original', '_test'), 'converted')
            converter.unicode_to_cif = lambda text: (text, ['x'])
            with self.assertRaisesRegex(ValueError, 'CIF 1.1.*_test'):
                bridge.cif_metadata._text('example', '_test')


FAKE = """
import sys
mode = sys.argv[-1]
if mode == 'gpu':
    print('ERROR: simulated GPU initialization failure')
    sys.exit(2)
print('WARNING: GPU unavailable, falling back to CPU.')
print('__XTR_WORKER_READY__\\tCPU FP64', flush=True)
for line in sys.stdin:
    if line.strip() == 'QUIT':
        break
    fields = line.rstrip().split('\\t')
    selected = fields[fields.index('--backend')+1]
    print('Selected ' + selected)
    print('Review: boundary estimate for a synthetic model')
    print('__XTR_WORKER_DONE__\\t0', flush=True)
"""


class BridgeTests(unittest.TestCase):
    def test_hydrogen_naming_before_mask_and_export(self):
        for setting in (True, False, 'False', 'True'):
            with self.subTest(setting=setting), tempfile.TemporaryDirectory() as tmp:
                model = Path(tmp) / 'sample.res'
                model.write_text('REM test')
                model.with_suffix('.hkl').write_text('test')
                events = []
                host = SimpleNamespace(FileFull=lambda: str(model), StrDir=lambda: tmp,
                                       ModelSrc=lambda: 'sample',
                                       GetParam=lambda key, default=None: setting if key == 'snum.auto_hydrogen_naming' else default)
                def export(path):
                    events.append('export')
                    raise RuntimeError('stop at export')
                api = SimpleNamespace(FixHL=lambda: events.append('FixHL'), File=export)
                def mask(ov, olx, original, hkl, *args, **kwargs):
                    events.append('mask')
                    return {'hkl_path': hkl}
                with mock.patch.dict(vars(bridge), OV=host, olx=api, _emit_line=lambda *args: None), \
                     mock.patch.dict(sys.modules, iotbx=SimpleNamespace(cif=None), History=SimpleNamespace(tree=None)), \
                     mock.patch.object(bridge.solvent_mask, 'prepare_for_refinement', mask):
                    bridge._run_refinement(1, 'gpu', False, False, 0, False)
                expected = ['FixHL'] if setting in (True, 'True') else []
                self.assertEqual(events, expected + ['mask', 'export'])

    def test_no_second_refinement_if_panel_fails(self):
        host = SimpleNamespace(IsControl=lambda key: False,
                               UpdateHtml=mock.Mock(side_effect=[RuntimeError('missing'), None]))
        tools = SimpleNamespace()
        with mock.patch.dict(sys.modules, {'gui': SimpleNamespace(tools=tools), 'gui.tools': tools}), \
                mock.patch.dict(vars(bridge), OV=host, _refine_selected=mock.Mock()) as env:
            bridge._refresh_result_panel(True)
            self.assertEqual(host.UpdateHtml.call_args_list, [mock.call('XTR_SUMMARY'), mock.call()])
            env['_refine_selected'].assert_not_called()

    def test_button_fallback(self):
        host = SimpleNamespace(cmd=mock.Mock(), HasGUI=lambda: False)
        with mock.patch.dict(sys.modules, {'RunPrg': SimpleNamespace()}), \
                mock.patch.dict(vars(bridge), OV=host, _refine_selected=mock.Mock()) as env:
            bridge.click()
            host.cmd.assert_called_once_with('refine')
            env['_refine_selected'].assert_not_called()

    def test_history_id_collision(self):
        old, new = SimpleNamespace(name='same'), SimpleNamespace(
            name='same', program='XtalRefine', method='Least Squares')
        tree = SimpleNamespace(_full_index={'same': old}, active_node=new, active_child_node=None)
        hist = SimpleNamespace(create_history=lambda: 'same', saveHistory=mock.Mock())
        history = SimpleNamespace(tree=tree, hist=hist, get=lambda *a: None, make_history_bars=mock.Mock())
        host = SimpleNamespace(SetParam=mock.Mock())
        with mock.patch.dict(sys.modules, {'History': history}), mock.patch.dict(vars(bridge), OV=host):
            bridge._remember_refinement('', '', draw_history=False)
        self.assertIs(tree._full_index['same'], old)
        self.assertIs(tree._full_index[new.name], new)
        self.assertEqual(hist.his_file, new.name)
        host.SetParam.assert_called_once_with('snum.history.current_node', new.name)
        history.make_history_bars.assert_not_called()
        hist.saveHistory.assert_called_once()

    def test_publish_failure_restores_previous_generation(self):
        wf = bridge.workflow
        with tempfile.TemporaryDirectory() as d:
            base, stage, job = (str(Path(d)/key) for key in ('live', 'stage', 'archive'))
            for suffix in ('.res', '.lst'):
                Path(base+suffix).write_bytes(b'old')
                Path(stage+suffix).write_bytes(b'new')
            move = wf._move_or_copy
            def fail_last(src, dest):
                if src == stage+'.lst':
                    raise OSError('injected')
                return move(src, dest)
            with mock.patch.object(wf, '_move_or_copy', fail_last):
                with self.assertRaisesRegex(OSError, 'injected'):
                    wf.publish(stage, base, job)
            for suffix in ('.res', '.lst'):
                self.assertEqual(Path(base+suffix).read_bytes(), b'old')
            self.assertEqual(Path(job, 'previous', 'live.res').read_bytes(), b'old')

    def test_previous_file_independent_of_new_generation(self):
        wf = bridge.workflow
        for deny in (True, False):
            with tempfile.TemporaryDirectory() as d:
                base, stage, job = (str(Path(d)/key) for key in ('live', 'stage', 'archive'))
                Path(base+'.res').write_bytes(b'old')
                Path(stage+'.res').write_bytes(b'new')
                with mock.patch.object(os, 'link', side_effect=OSError('unsupported') if deny else os.link):
                    wf.publish(stage, base, job)
                self.assertEqual(Path(base+'.res').read_bytes(), b'new')
                Path(base+'.res').write_bytes(b'edited')
                self.assertEqual(Path(job, 'previous', 'live.res').read_bytes(), b'old')



    def test_hidden_map_before_refine(self):
        calls = []
        class Maps:
            def MapView(self, value=None):
                calls.append(('native', value))

            def deal_with_map_buttons(self, value, images, kind):
                calls.append(('buttons', value, kind))
                return True

        host = SimpleNamespace(GetParam=lambda key: 'XtalRefine' if key.endswith('program') else 'fcf',
                               registerFunction=mock.Mock())
        maps = SimpleNamespace(MapUtil=Maps, mu=Maps())
        grid = SimpleNamespace(Visible=mock.Mock(return_value='false'))
        modules = {'gui': SimpleNamespace(maps=maps), 'gui.maps': maps}
        with mock.patch.dict(sys.modules, modules), mock.patch.object(bridge, 'OV', host), \
                mock.patch.object(bridge, 'olx', SimpleNamespace(xgrid=grid)):
            bridge._install_map_and_platon_hooks()
            bridge._install_map_and_platon_hooks()
            callback = host.registerFunction.call_args[0][0]
            self.assertEqual(callback.__name__, 'MapView')
            callback('off')
            grid.Visible.return_value = 'true'
            callback('off')
            grid.Visible.return_value = 'false'
            with tempfile.TemporaryDirectory() as folder:
                host.FileFull = lambda: str(Path(folder) / 'm.res')
                stem = Path(folder) / 'm'
                stem.with_suffix('.fcf').write_bytes(b'main')
                stem.with_suffix('.phases.fcf').write_bytes(b'phases')
                callback('on')
                self.assertEqual(stem.with_suffix('.fcf').read_bytes(), b'main')
            host.GetParam = lambda key: 'ShelXL'
            callback('off')
        self.assertEqual(calls, [('buttons', 'off', 'eden'), ('native', 'off'),
                                 ('native', 'on'), ('native', 'off')])

    def capture_report(self, log):
        captured = io.StringIO()
        with redirect_stdout(captured):
            for line in log.splitlines():
                bridge._live_line(line)
            bridge._final_report(log, {'termination_reason': 'review'}, None, False)
        text = captured.getvalue()
        self.assertTrue(text.isascii())
        self.assertLessEqual(max(map(len, text.splitlines())), 94)
        return text

    def test_installed_output_style(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / 'output-style.txt'
            self.assertEqual(bridge._installed_output_style(folder), 'table')
            for saved, expected in [('xl', 'xl'), ('table', 'table'), ('invalid', 'table')]:
                path.write_text(saved, encoding='utf-8-sig')
                self.assertEqual(bridge._installed_output_style(folder), expected)

    def test_xl_style(self):
        log = ('Cycle   1: wR2 = 0.105  R1 = 0.045  GooF = 1.2  |  Max. shift = 0.033 A for C21'
               '    Max. dU = -0.018 for C35  BASF=0.1456\n'
               'Mean shift/esd = 0.121  Maximum = 0.443 for U22 N6\nR1 = 0.045')
        with mock.patch.dict(bridge._live_line.__globals__, {'_OUTPUT_STYLE':'xl'}):
            xl = self.capture_report(log)
        table = self.capture_report(log)
        self.assertIn('R1(obs)', table)
        self.assertNotIn('R1(obs)', xl)
        self.assertIn('wR2 = 0.105 after cycle   1', xl)
        self.assertIn('GooF = S = 1.2', xl)
        self.assertIn('Max. shift = 0.033 A for C21', xl)
        for text in (xl, table):
            self.assertEqual(text.count('Maximum = 0.443 for U22 N6'), 1)
            self.assertIn('BASF=0.1456', text)
            self.assertIn('R1 = 0.045', text)

    def test_squeeze_twin_routing(self):
        choose = bridge.solvent_mask._squeeze_list
        self.assertIsNone(choose('REM TWIN\nHKLF 4'))
        for ins in ('BASF 0.2', 'TWIN', 'TWIN -1 0 0 =\n 0 -1 0 0 0 -1 2'):
            self.assertEqual(choose(ins + '\nHKLF 4'), 4)
        for ins in ('TWIN 0 0 1 0 -1 0 1 0 0 2', 'HKLF 5', 'BASF 0.1\nHKLF 5'):
            self.assertEqual(choose(ins), 8)

    def test_cycle_shifts(self):
        text = self.capture_report(
            'Cycle   1: wR2 = 0.105  R1 = 0.045  GooF = 1.2  |  Max. shift = 0.033 A for C21'
            '    Max. dU = -0.018 for C35  [damped=0.1]  BASF=0.1456\n'
            'Cycle   2: wR2 = 0.090  Max. dU =  0.002 for C21  [damped=1]\n'
            'Cycle shifts using final esds (retrospective):\n'
            '  Cycle   1  Mean = 0.333  Maximum = -2.424 for x C21\n'
            '  Cycle   2  Mean = 0.121  Maximum = 0.443 for U22 N6\n'
            'Parameter shift & non-convergence diagnostics\n'
            '     1  0.05100  0.00100  -0.414  U11 C21\n'
            'Mean shift/esd = 0.121  Maximum = 0.443 for U22 N6\n'
            'Max. shift = 0.0021 A for C21  Max. dU = 0.0022 for C21\n'
            'Shift check: review the model\nShift diagnostics: check N6 [correlation]\n'
            'wR2 = 0.090\nR1 = 0.046\n')
        self.assertRegex(text, r'(?m)^ +1 +0[.]045 +0[.]105 +1[.]2 ')
        self.assertIn('Cycle   2: wR2 = 0.090', text)  # legacy incomplete row
        for part in ('R1(obs)', '[damped=0.1]', '[damped=1]', 'BASF=0.1456',
                     'Mean shift/esd = 0.121', 'Maximum = 0.443 for U22 N6',
                     'Max. shift = 0.0021 A for C21', 'Shift check: review the model'):
            self.assertEqual(text.count(part), 1, text)
        for part in ('retrospective', '-2.424', 'Shift diagnostics:', '0.033 A for C21'):
            self.assertNotIn(part, text)
        self.assertNotIn('Parameter shift &', text)
        self.assertNotIn('0.05100', text)

    def test_native_output(self):
        materials = {'execout': '1;123', 'exception': '1;456'}
        calls = []
        def echo(row, m):
            calls.append((row, m, materials['exception']))
            if row == 'fallback':
                raise RuntimeError('host unavailable')
            return 1
        def set_material(name, value):
            materials[name] = value
            return 1
        levels = ['m']
        def log_level(value=None):
            if value is not None:
                levels.append(value)
            return levels[-1]
        api = SimpleNamespace(GetMaterial=materials.get, SetMaterial=set_material, Echo=echo,
                              py=SimpleNamespace(LogLevel=log_level))
        captured = io.StringIO()
        with mock.patch.dict(vars(bridge), OV=SimpleNamespace(HasGUI=lambda: True), olx=api), redirect_stdout(captured):
            for row in ('fit', 'WARNING: check', 'XTR ERROR: failed', 'fallback'):
                bridge._emit_line(row)
                self.assertEqual(levels[-2:], ['0', 'm'])
                self.assertEqual(materials, {'execout': '1;123', 'exception': '1;456'})
        self.assertEqual(calls[:3], [('fit', 'exception', '1;123'),
                                     ('WARNING: check', 'warning', '1;456'),
                                     ('XTR ERROR: failed', 'error', '1;456')])
        self.assertEqual(captured.getvalue().strip(), 'fallback')

    def test_cycle_limit(self):
        captured = io.StringIO()
        with redirect_stdout(captured):
            bridge._final_report('Total elapsed time: 1.2 s', dict(
                termination_reason='cycle_limit', minimum_adp_eigenvalue_A2=-0.01), None, True)
        text = captured.getvalue()
        for item in ('WARNING NPD', 'Not yet converged', 'CIF written', '1.2 s'):
            self.assertIn(item, text)

    def test_legacy_and_unavailable_shifts(self):
        for summary in ('Mean shift/s.u. = 0.123   Maximum = -0.456 for z O1 [growing shift]',
                        'Largest raw parameter shift = 0.02 for OSF [s.u. unavailable]',
                        'Shift/esd unavailable [singular normal matrix]'):
            self.assertEqual(self.capture_report(summary).count(summary), 1)
        zero = self.capture_report('Review: Zero-cycle evaluation. Convergence was not tested.')
        self.assertNotIn('Mean shift', zero)
        self.assertNotIn('Maximum =', zero)

    def test_shift_listing(self):
        rows = [
            'Least-squares cycle 1', 'Earlier cycles use final esds for comparison.',
            'Mean shift/final esd = 0.123', 'Damping = 0.1    First rejected trial: NPD',
            'Least-squares cycle 2', 'Mean shift/esd = 0.001',
            'Max. shift = 0.0001 A for N6', 'Shift check: passed', 'Shift diagnostics: stable',
            'Parameter shift summary (SHELXL style):', '     N     value     esd  shift/esd',
            '     1   0.01000    0.03      0.001  U22 N6', 'Largest correlation matrix elements',
            '   0.991 U22 N6 / U33 N7', 'Mean shift/s.u. = 0.100 [legacy]']
        with tempfile.TemporaryDirectory() as folder:
            target = Path(folder) / 'example.lst'
            target.write_text('\n\n'.join(rows + ['R1 = 0.010', '  unrelated table']), encoding='utf-8-sig')
            host = SimpleNamespace(FileFull=lambda: str(target.with_suffix('.res')), HasGUI=lambda: False)
            captured = io.StringIO()
            with mock.patch.object(bridge, 'OV', host), redirect_stdout(captured):
                self.assertTrue(bridge.shifts())
            self.assertEqual(captured.getvalue().splitlines(), rows)

    def test_legacy_program_options(self):
        default = 'user.refinement.default_program'
        active = 'snum.refinement.program'
        legacy = 'CrystalRefine-GPU'
        values = {default: legacy, active: 'ShelXL'}
        host = SimpleNamespace(GetParam=values.get, SetParam=values.__setitem__)
        calls = []

        def select(program, method, scope):
            # Model the native registry lookup. No program under the old name.
            calls.append((program, method, scope))
            return {'ShelXL': 'original', 'XtalRefine': 'new'}[program]

        olexex = SimpleNamespace(onRefinementProgramChange=select)
        with mock.patch.object(bridge, 'OV', host):
            for _ in range(2):  # repeated plugin reload
                bridge._install_program_migration(olexex)
            self.assertEqual(values[default], 'XtalRefine')
            self.assertEqual(values[active], 'ShelXL')
            self.assertEqual(olexex.onRefinementProgramChange(legacy, 'Least Squares'), 'new')
            self.assertEqual(olexex.onRefinementProgramChange('ShelXL', 'CGLS', 'other'), 'original')
            values.update({default: 'ShelXL', active: legacy})
            bridge._install_program_migration(olexex)
            self.assertEqual(values[default], 'ShelXL')
            self.assertEqual(values[active], 'XtalRefine')
        self.assertEqual(calls, [('XtalRefine', 'Least Squares', 'snum'), ('ShelXL', 'CGLS', 'other')])

    def test_reviews(self):
        reviews = ['Review: AFIX 1n near-planar centre',
                   'Review: inversion BASF = 2.0. Check absolute structure.',
                   'Review: projected trials 3. Boundary s.u.s are unconstrained approximations.',
                   'Review: Zero-cycle evaluation. Convergence was not tested.',
                   'WARNING: NPD', 'ERROR: invalid model']
        captured = io.StringIO()
        with redirect_stdout(captured):
            for row in reviews:
                bridge._live_line(row)
            bridge._live_line('Cycle   4: wR2 = 0.012 | detail')
            bridge._live_line('Parameter shift & non-convergence diagnostics')
            bridge._final_report('Cycle   4: wR2 = 0.012', dict(
                termination_reason='boundary_review', minimum_adp_eigenvalue_A2=0.001), None, True)
        output = captured.getvalue()
        for line in reviews[:3]:
            self.assertIn(line.replace('Review:', 'Check:'), output)
        self.assertIn('Zero cycles. Convergence not tested.', output)
        for line in reviews[-2:]:
            self.assertIn(line, output)
        self.assertEqual(output.count('Cycle   4'), 1)
        self.assertNotIn('Parameter shift &', output)
        self.assertIn('Check parameter bounds', output)
        self.assertNotIn('boundary_review', output)

    def test_quiet_cycle_limit(self):
        log = ('WARNING: Worker warm-up incomplete (test). First refinement may take longer.\n'
               'WARNING: INS line 12 empty SADI has no pairs.\n'
               'Cycle   1: wR2 = 0.12  R1 = 0.06  GooF = 1.03\n'
               'Review: XTR status cycle_limit | lambda 0.001 | max undamped unconstrained shift/s.u. 0.02125 | min U 0.022975 A^2 | undamped parameter U13 C004\n'
               'Mean shift/esd = 0.002  Maximum = 0.02459 for x OW3\n'
               'Shift check: 2 of 145 parameters have |shift/esd| >= 0.005.\n'
               'Highest peak    0.42  at  0.1 0.2 0.3\nDeepest hole   -0.31  at  0.2 0.3 0.4')
        def worker(args, path, display, refresh):
            for line in log.splitlines():
                display(line)
            return 0, log, 'gpu'
        captured = io.StringIO()
        with redirect_stdout(captured), mock.patch.dict(bridge._run_display_job.__globals__, {'_run_worker_job':worker}):
            self.assertEqual(bridge._run_display_job([], 'test')[1], log)
            bridge._final_report(log, dict(termination_reason='cycle_limit'), None, False)
        text = captured.getvalue()
        self.assertLess(text.index('Cycle '), text.index('Check: INS line 12'))
        for value in ('WARNING', 'Review:', 'cycle_limit', 'Shift check:', 'No CIF', '0.02125'):
            self.assertNotIn(value, text)
        for value in ('Not yet converged', 'Maximum = 0.02459 for x OW3', 'Highest peak 0.42', 'Deepest hole -0.31'):
            self.assertEqual(text.count(value), 1)

    def test_quiet_finished(self):
        captured = io.StringIO()
        with redirect_stdout(captured):
            bridge._final_report('Total elapsed time: 0.20 s', dict(termination_reason='shift_tests_passed'), None, True)
        self.assertEqual(captured.getvalue().strip(), 'Refinement finished.    CIF written.    Total elapsed time: 0.20 s')

    def test_compact_cif(self):
        mod = bridge.cif_metadata
        row = "'Zn' 0.30997 1.29474 '" + 'long scattering source ' * 5 + "'"
        block = 'loop_\n_atom_type_symbol\n_atom_type_scat_source\n' + row
        other = 'loop_\n_atom_site_label\n' + ('C1 ' * 40)
        text = mod._wrap_long_cif_lines(block + '\n' + other)
        self.assertIn(row, text)
        self.assertNotIn('C1 ' * 40, text)
        key = '_refine_special_details'
        twin = 'Refined as a two-component inversion twin.'
        def merge(current, generated):
            return mod._restore_details({key: current}, key, generated,
                                        mod.REFINEMENT_BEGIN, mod.REFINEMENT_END)
        self.assertEqual(merge('?', twin), twin)
        self.assertEqual(merge('My notes', '?'), 'My notes')
        saved = merge('My notes', twin)
        self.assertEqual(saved, twin + '\n\nMy notes')
        self.assertEqual(merge(saved, twin), saved)
        multiline = '\nMask enabled.\n20 intensities floored.\n'
        self.assertEqual(merge(multiline, multiline).strip(), multiline.strip())

    def test_metadata_cleanup(self):
        block = dict(_refine_special_details=(
            '[CRG_REFINEMENT_DETAILS_BEGIN]old[CRG_REFINEMENT_DETAILS_END]\n'
            '[XTR_REFINEMENT_DETAILS_BEGIN]current[XTR_REFINEMENT_DETAILS_END]\nMy notes'),
            _crystalrefine_termination_reason='npd_review',
            _xtalrefine_previous_refinement_status='boundary_review',
            _chemical_name_common='example')
        bridge.cif_metadata.clean_metadata(block, gpu=True)
        self.assertEqual(block, dict(_refine_special_details='My notes', _chemical_name_common='example'))

    def test_legacy_res_footer(self):
        with tempfile.TemporaryDirectory() as folder:
            result = Path(folder) / 'example.res'
            for engine in ('XtalRefine', 'CrystalRefine-GPU'):
                result.write_text('TITL example\nREM Refined with ' + engine + ' test\n'
                                  'REM R1_gt = 99\nEND\n'
                                  'REM +++ Tabular Listing of Refinement Information +++\n'
                                  + ''.join('REM ' + k + ' = 0.05\n' for k in bridge.results.REQUIRED),
                                  encoding='ascii')
                self.assertEqual(bridge.results.read(result)['R1_gt'], 0.05)

    def test_platon_lookup(self):
        where = bridge.solvent_mask._find_platon_exe
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {'PATH': folder, 'PLATON_EXE': ''}):
            self.assertIsNone(where(None))
            path = Path(folder) / 'platon.exe'
            path.touch()
            self.assertEqual(where(None), str(path))
            os.environ['PLATON_EXE'] = 'relative.exe'
            with self.assertRaises(RuntimeError):
                where(None)
            os.environ['PLATON_EXE'] = str(path)
            self.assertEqual(where(None), str(path))

    @unittest.skipUnless(sgtbx, 'cctbx required for the special-site compatibility check')
    def test_legacy_peak(self):
        # Synthetic P-1: the origin has a site order of two.
        base = ('TITL synthetic\nREM Refined with CrystalRefine-GPU legacy\n'
                'CELL 0.71 10 10 10 90 90 90\nLATT 1\nSFAC C\nUNIT 2\n'
                'C1 1 0.22 0.33 0.44 11 0.03\nHKLF 4\nEND\n')
        prior = base + 'Q2 1 0 0 0 11 0.05 1.00\n'
        current = base.replace('SFAC C\nUNIT 2', 'SFAC C K\nUNIT 2 1').replace(
            'HKLF 4', 'K2 2 0 0 0 11 0.05000\nHKLF 4')
        digest = bridge.cif_metadata._digest
        with tempfile.TemporaryDirectory() as temp:
            target = str(Path(temp) / 'test')
            hkl = target + '.hkl'
            Path(hkl).write_text('synthetic', encoding='ascii')
            Path(target+'.res').write_text(prior, encoding='ascii')
            identity = digest(target + '.res')
            Path(target+'.reflection-summary.json').write_text(json.dumps(
                dict(version='legacy', res_sha256=identity, hkl_sha256=digest(hkl))), encoding='ascii')
            def fix(model):
                return bridge.peak_sites.from_olex(model, target, identity, hkl, digest)
            fixed, note = fix(current)
            self.assertIn('Q2 -> K2', note)
            self.assertIn('K2 2 0 0 0 10.5 0.05000', fixed)
            for model in (current.replace('11 0.05000', '10.25 0.05000'),
                          current.replace('K2', 'K3'), current.replace('K2', 'PART 1\nK2')):
                self.assertEqual(fix(model), (model, None))
            Path(hkl).write_text('new data', encoding='ascii')
            self.assertEqual(fix(current), (current, None))

    def test_short_stream_skips_refresh(self):
        # Finish the tiny child before measuring so interpreter startup and
        # antivirus delays cannot turn this into a long-running job.
        child = "import sys; print('Cycle   1: fit'); print('ERROR: synthetic'); sys.exit(2)"
        with tempfile.TemporaryDirectory() as temp, subprocess.Popen(
                [sys.executable, '-c', child], stdout=subprocess.PIPE, stderr=subprocess.STDOUT) as proc:
            proc.wait(timeout=15)
            refresh = mock.Mock()
            rows = []
            log = Path(temp) / 'short.console.txt'
            report = bridge._stream_process(proc, log, rows.append, refresh=refresh, timeout=5)
            refresh.assert_not_called()
            self.assertEqual(proc.returncode, 2)
            self.assertEqual(rows, ['Cycle   1: fit', 'ERROR: synthetic'])
            self.assertEqual(report, '\n'.join(rows) + '\n')
            self.assertEqual(report, log.read_text('utf8'))

    def test_short_worker_skips_refresh(self):
        self.check_worker_refresh(silent=False)

    def test_silent_worker_refreshes_before_done(self):
        self.check_worker_refresh(silent=True)

    def check_worker_refresh(self, silent):
        # An empty read advances only this worker's clock. No sleeps or
        # global time patches are needed to test a quiet, active refinement.
        clock = SimpleNamespace(now=10.0)
        clock.monotonic = clock.perf_counter = lambda: clock.now
        events = []
        refresh = mock.Mock(side_effect=lambda: events.append('refresh'))
        messages = queue.Queue()
        proc = mock.Mock()
        proc.poll.return_value = None
        def reply():
            messages.put(b'Review: synthetic non-convergence\r\n')
            messages.put(b'__XTR_WORKER_DONE__\t3\r\n')
        if silent:
            read = messages.get
            def wait_for_message(block=True, timeout=None):
                if block and messages.empty():
                    if clock.now == 10.0:
                        clock.now += 0.8
                        raise queue.Empty
                    reply()
                return read(block, timeout)
            messages.get = wait_for_message
        else:
            proc.stdin.flush.side_effect = reply
        state = dict(proc=proc, queue=messages, backend='gpu', startup=[], thread=mock.Mock())
        with tempfile.TemporaryDirectory() as temp, mock.patch.object(bridge, 'time', clock), \
                mock.patch.object(bridge, '_ensure_worker_locked', return_value=state):
            log = Path(temp) / 'worker.console.txt'
            result = bridge._run_worker_job(['model.ins', '--backend', 'gpu'], log, events.append,
                                            refresh=refresh, timeout=5)
            expected = 'Review: synthetic non-convergence'
            self.assertEqual(result, (3, expected + '\n', 'gpu'))
            self.assertEqual(log.read_text('utf8'), expected + '\n')
            self.assertTrue(messages.empty())
            if silent:
                refresh.assert_called_once_with()
                self.assertEqual(events, ['refresh', expected])
            else:
                refresh.assert_not_called()
                self.assertEqual(events, [expected])

    @unittest.skipUnless(sys.platform == 'win32', 'Windows worker transport')
    def test_backend_selection(self):
        popen = subprocess.Popen
        def start(args, **kwargs):
            self.assertEqual(args[1:3], ['--worker', '--backend'])
            return popen([sys.executable, '-c', FAKE, args[-1]], **kwargs)
        self.assertEqual(bridge._BACKEND, 'gpu')
        with tempfile.TemporaryDirectory() as temp, mock.patch.object(
                bridge, '_EXECUTABLE', sys.executable), mock.patch.object(subprocess, 'Popen', start):
            try:
                log = Path(temp) / 'worker log.txt'
                rows = []
                args = ['input with spaces.ins', '--backend', 'auto']
                self.assertFalse(bridge.backend('cpu'))
                with self.assertRaisesRegex(RuntimeError, 'GPU edition'):
                    bridge._run_worker_job(args[:-1]+['cpu'], log, rows.append)
                with self.assertRaisesRegex(RuntimeError, 'simulated GPU initialization failure'):
                    bridge._run_worker_job(args[:-1]+['gpu'], log, rows.append)
            finally:
                bridge._stop_worker()


if __name__ == '__main__':
    unittest.main()
