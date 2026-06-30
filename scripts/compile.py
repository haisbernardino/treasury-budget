#!/usr/bin/env python3
'''Compile TreasuryBudget.sol and check expected ABI entries.'''
from __future__ import annotations
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'TreasuryBudget.sol'
REQUIRED = ('left', 'setBudget', 'spend', 'spendBatch')

def compile_contract() -> str:
    solc = shutil.which('solc')
    if solc is None:
        raise SystemExit('solc not found on PATH')
    result = subprocess.run(
        [solc, '--bin', '--abi', str(SOURCE)],
        cwd=ROOT,
        text=True,
        capture_output=True,
    )
    if result.returncode != 0:
        sys.stderr.write(result.stderr)
        raise SystemExit(result.returncode)
    return result.stdout

def main() -> int:
    output = compile_contract()
    missing = [name for name in REQUIRED if name not in output]
    if missing:
        raise SystemExit('missing ABI entries: ' + ', '.join(missing))
    print('compiled TreasuryBudget.sol')
    print('checked ABI entries: ' + ', '.join(REQUIRED))
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
