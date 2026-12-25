"""Exercise the actual relaunch script with a simulated Launch Services response."""
from pathlib import Path
import subprocess
import tempfile

source = (Path(__file__).resolve().parents[1] / "Sources/MagicEFIPlus.swift").read_text()
script = source.split('helper.arguments = ["-c", #"""', 1)[1].split('"""#', 1)[0]
assert script.count('/usr/bin/open') == 3
script = script.replace('/usr/bin/open', 'simulate_open').replace('i<150', 'i<2')
for result in ('ready', 'failed', 'timeout'):
    with tempfile.TemporaryDirectory(prefix='Update test ') as folder:
        root = Path(folder)
        app = root / 'MagicEFI Plus.app'
        stage = root / '.MagicEFIPlus-123'
        stage.mkdir()
        app.mkdir()
        (app / 'old').touch()
        new = stage / 'MagicEFIPlus.app'
        new.mkdir()
        (new / 'new').touch()
        mock = '''
simulate_open() {
    if [[ "$1" != -n ]]; then touch "$1/reopened"; return; fi
    case "$result" in
        ready) touch "$(dirname "$2")/.MagicEFIPlus-$5/ready" ;;
        failed) return 1 ;;
        timeout) return 0 ;;
    esac
}
'''
        subprocess.run(['/bin/bash', '-c', 'result='+result+'\n'+mock+script,
                        'test', '99999999', str(app), str(stage)], check=True)
        if result == 'ready':
            assert (app / 'new').exists() and (stage / 'Previous.app/old').exists()
        else:
            assert (app / 'old').exists() and (app / 'reopened').exists()
        print('PASS:', result)
