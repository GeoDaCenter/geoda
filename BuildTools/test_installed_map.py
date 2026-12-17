"""Exercise the installed GeoDa GUI on a fresh release runner."""
import base64
import ctypes
from ctypes import wintypes
import json
import sqlite3
from pathlib import Path
import subprocess
import sys
import time
import urllib.request
from xml.sax.saxutils import escape

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'MCP/tests'))
import file_open_test as mcp


SAMPLE = 'Chicago Community Areas'


def click_windows_sample(pid):
    # ConnectDatasourceDlg::AddSampleItem assigns the first thumbnail ID 7500.
    # Restrict the click to a visible child of this specific GeoDa process.
    user = ctypes.windll.user32
    callback = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    buttons = []

    @callback
    def child(hwnd, _):
        handle = wintypes.HWND(hwnd)
        if user.GetDlgCtrlID(handle) == 7500 and user.IsWindowVisible(handle):
            buttons.append(handle)
        return True

    @callback
    def window(hwnd, _):
        owner = wintypes.DWORD()
        user.GetWindowThreadProcessId(wintypes.HWND(hwnd), ctypes.byref(owner))
        if owner.value == pid:
            user.EnumChildWindows(wintypes.HWND(hwnd), child, 0)
        return True

    for _ in range(60):
        user.EnumWindows(window, 0)
        if buttons:
            button, = buttons
            if not user.PostMessageW(button, 0x00F5, 0, 0):  # BM_CLICK
                raise ctypes.WinError()
            return
        time.sleep(0.5)
    raise RuntimeError('First Sample Data thumbnail not found')


def click_linux_sample():
    # On a clean profile the Sample Data tab is selected. The thumbnail
    # occupies the first row in the fixed-width right pane of the GTK dialog.
    dialog = subprocess.check_output(
        ['xdotool', 'search', '--sync', '--onlyvisible', '--name', 'Connect to Data Source'],
        text=True, timeout=30).splitlines()[-1]
    geometry = subprocess.check_output(
        ['xdotool', 'getwindowgeometry', '--shell', dialog], text=True)
    from PIL import ImageGrab
    ImageGrab.grab().save('dialog.png')
    width = int(dict(line.split('=') for line in geometry.splitlines())['WIDTH'])
    subprocess.run(['xdotool', 'mousemove', '--window', dialog, str(width - 370),
                    '90', 'click', '1'], check=True)


def mac_project(app):
    # macOS skips the data-source dialog at startup. Open the same SQLite
    # layer through a project pointing into the installed bundle.
    database = app.parent.parent / 'Resources/web_plugins/samples.sqlite'
    if not database.is_file():
        raise FileNotFoundError(database)
    project = Path.cwd() / 'chicago.gda'
    project.write_text(
        f'<project><title>{SAMPLE}</title><layers><layer><layername>{SAMPLE}</layername>'
        f'<datasource><type>SQLite</type><path>{escape(str(database))}</path></datasource>'
        '</layer></layers></project>', encoding='utf-8')
    return project


def check_map():
    result = mcp.rpc('tools/call', {'name': 'execute_command', 'arguments': {
        'name': 'window/create_map', 'arguments': {
            'column': 'tot_pop', 'theme': 'quantile', 'num_categories': 5,
            'return_image': True}}})
    blocks = result['content']
    summary = json.loads(next(b['text'] for b in blocks if b['type'] == 'text'))
    print('Map window', summary, flush=True)
    if not summary.get('created') or summary.get('column') != 'tot_pop':
        raise RuntimeError('Population map did not open')
    png = base64.b64decode(next(b['data'] for b in blocks if b['type'] == 'image'))
    Path('chicago.png').write_bytes(png)
    with Image.open('chicago.png', formats=['PNG']) as image:
        # GeoDa's five-class sequential palette (CatClassification.cpp).
        palette = [(255, 255, 212), (254, 217, 142), (254, 153, 41),
                   (217, 95, 14), (153, 52, 4)]
        counts = image.convert('RGB').getcolors(image.width * image.height)
        pixels = [sum(n for n, rgb in counts if all(abs(a-b) <= 3 for a, b in zip(rgb, color)))
                  for color in palette]
        print('Canvas', image.size, 'pixels per class', pixels, flush=True)
        if min(image.size) < 100 or min(pixels) < 20:
            raise RuntimeError('Empty or incomplete map')


def main(app, cpu):
    if sys.platform == 'win32':
        # Inno Setup itself is 32-bit. Check the installed payload.
        with app.open('rb') as exe:
            exe.seek(0x3c)
            exe.seek(int.from_bytes(exe.read(4), 'little'))
            machine = {'x86': 0x014c, 'x64': 0x8664, 'arm64': 0xaa64}[cpu]
            if exe.read(4) != b'PE\0\0' or int.from_bytes(exe.read(2), 'little') != machine:
                raise RuntimeError(f'Expected a {cpu} GeoDa.exe')
    command = [app, '--mcp-port', str(mcp.PORT)]
    if sys.platform == 'darwin':
        command.append(mac_project(app))
    proc = subprocess.Popen(command)
    try:
        # Keep requests on loopback even when the runner has a system proxy.
        urllib.request.install_opener(urllib.request.build_opener(urllib.request.ProxyHandler({})))
        if sys.platform == 'darwin':
            # GeoDa falls back to another port if the requested one is busy.
            discovery = Path.home() / '.geoda/mcp.json'
            for _ in range(180):
                if proc.poll() is not None:
                    raise RuntimeError(f'GeoDa exited during startup ({proc.returncode})')
                if discovery.is_file():
                    server = json.loads(discovery.read_text())
                    if server['pid'] == proc.pid:
                        mcp.BASE = f"http://127.0.0.1:{int(server['port'])}/mcp"
                        print('GeoDa endpoint', mcp.BASE, flush=True)
                        break
                time.sleep(0.5)
            else:
                raise RuntimeError('No MCP discovery file for the installed GeoDa process')
        mcp.wait_for_server(proc)
        if sys.platform == 'win32':
            click_windows_sample(proc.pid)
        elif sys.platform == 'linux':
            click_linux_sample()
        for _ in range(60):
            status = mcp.call_tool('project/status', {})
            if status.get('open'):
                break
            time.sleep(0.5)
        print('Opened project', status, flush=True)
        if status.get('title') != SAMPLE or status.get('num_records') != 77:
            raise RuntimeError('Expected Chicago Community Areas with 77 records')
        if sys.platform == 'darwin':
            cache = Path.home() / '.geoda/cache.sqlite'
            with sqlite3.connect(cache.as_uri() + '?mode=ro', uri=True) as db:
                if not db.execute("SELECT 1 FROM history WHERE param_key='recent_ds' "
                                  "AND param_val LIKE ?", ('%' + SAMPLE + '%',)).fetchone():
                    raise RuntimeError('Recent project did not persist outside the signed app')
        check_map()
        if proc.poll() is not None or not mcp.call_tool('project/status', {}).get('open'):
            raise RuntimeError('GeoDa did not stay responsive')
    finally:
        if proc.poll() is None:
            proc.terminate()
        proc.wait(timeout=10)


if __name__ == '__main__':
    main(Path(sys.argv[1]).resolve(), sys.argv[2])
