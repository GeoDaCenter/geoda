"""Check Chicago spatial ML reference values and agreement across packages."""
import json
import math
from pathlib import Path
import sys


# Recompute with tests/chicago_reference.py, independently of GeoDa.
REFERENCE = {
    'lag': {
        'rho': 0.34560369936652385, 'se_rho': 0.09543576579868082,
        'constant': 71479.40106448594, 'se_constant': 8610.551297322216,
        'unemprt': -1937.6102149694916, 'se_unemprt': 283.1792431424901,
        'lt_high': -889.9588575457753, 'se_lt_high': 170.6939701037048,
        'log_likelihood': -838.3717436624272, 'r_squared': 0.7733822967928079,
        'sigma2': 163399512.62190768,
    },
    'error': {
        'lambda': 0.5609197656964684, 'se_lambda': 0.11672716285017637,
        'constant': 96581.69928526942, 'se_constant': 4834.424927080714,
        'unemprt': -2197.0037270707076, 'se_unemprt': 304.4710750770142,
        'lt_high': -1146.1278261646987, 'se_lt_high': 203.70782976005927,
        'log_likelihood': -836.4599850342462, 'r_squared': 0.7950158589421967,
        'sigma2': 147800936.42305714,
    },
}


def check_fit(result):
    if result['observations'] != 77 or result['links'] != 394:
        raise ValueError('Expected 77 Chicago communities and 394 directed Queen links')
    for model, expected in REFERENCE.items():
        for key, reference in expected.items():
            value = result[model][key]
            if not math.isclose(value, reference, rel_tol=1e-6, abs_tol=1e-8):
                raise ValueError(f'{model}.{key} = {value}, reference {reference}')


def compare_packages(directory, version):
    from verify_release import installers
    # Map artifacts use the installer suffix from the installed job matrix.
    expected = {Path(p).parent.name.replace(f'GeoDa-{version}-', 'Map-')
                .replace('GeoDa-', 'Map-') for p in installers(version)}
    reports = {p.parent.name: json.loads(p.read_text())
               for p in directory.glob('Map-*/spatial.json')}
    if reports.keys() != expected:
        raise ValueError(f'Missing {expected - reports.keys()}, extra {reports.keys() - expected}')
    for name, result in sorted(reports.items()):
        check_fit(result)
        print(name, 'rho', result['lag']['rho'], 'lambda', result['error']['lambda'])
    for model, fields in REFERENCE.items():
        for key in fields:
            values = {name: r[model][key] for name, r in reports.items()}
            low, high = min(values.values()), max(values.values())
            print(f'{model}.{key}: spread {high - low:.6g}')
            if not math.isclose(low, high, rel_tol=1e-8, abs_tol=1e-10):
                raise ValueError(f'Platform disagreement for {model}.{key}: {values}')


if __name__ == '__main__':
    compare_packages(Path(sys.argv[1]), sys.argv[2])
