"""Recompute the Chicago reference for BuildTools/verify_spatial.py.

Run manually with NumPy, SciPy and Shapely 2. CI only needs the saved values.
This implementation uses dense matrices and a profile likelihood score,
independent of GeoDa's C++ eigenvalue and trace calculations.
"""
import json
from pathlib import Path
import sqlite3

import numpy as np
from scipy.optimize import brentq
from shapely import from_wkb, get_coordinates


def data():
    db = Path(__file__).resolve().parents[1] / 'BuildTools/CommonDistFiles/web_plugins/samples.sqlite'
    with sqlite3.connect(db.as_uri() + '?mode=ro', uri=True) as conn:
        rows = conn.execute('SELECT medinc, unemprt, lt_high, geometry '
                            'FROM "Chicago Community Areas" ORDER BY ogc_fid')
        y, a, b, geometries = zip(*rows)
    # Queen neighbors share at least one boundary vertex.
    vertices = [set(map(tuple, get_coordinates(from_wkb(g)))) for g in geometries]
    w = np.array([[i != j and not s.isdisjoint(t) for j, t in enumerate(vertices)]
                  for i, s in enumerate(vertices)], dtype=float)
    assert len(y) == 77 and w.sum() == 394 and w.sum(axis=1).min() > 0
    w /= w.sum(axis=1)[:, None]
    return np.asarray(y), np.column_stack((np.ones(len(y)), a, b)), w


def fit(y, x, w, model):
    lag = model == 'lag'
    n = len(y)

    def profile(r):
        a = np.eye(n) - r * w
        z = x if lag else a @ x
        t = a @ y
        beta = np.linalg.solve(z.T @ z, z.T @ t)
        residual = t - z @ beta
        return a, z, beta, residual, residual @ residual / n

    def score(r):
        a, _, beta, residual, v = profile(r)
        wy = w @ (y if lag else y - x @ beta)
        return residual @ wy / v - np.trace(np.linalg.solve(a, w))

    r = brentq(score, -0.999, 0.999, xtol=1e-14)
    a, z, beta, _, v = profile(r)
    ll = np.linalg.slogdet(a)[1] - n / 2 * (np.log(2 * np.pi * v) + 1)
    # Expected information for (beta, spatial parameter, variance).
    h = w @ np.linalg.inv(a)
    u = h @ x @ beta if lag else np.zeros(n)
    info = np.zeros((5, 5))
    info[:3, :3] = z.T @ z / v
    info[:3, 3] = info[3, :3] = z.T @ u / v
    info[3, 3] = np.trace(h @ h) + np.sum(h * h) + u @ u / v
    info[3, 4] = info[4, 3] = np.trace(h) / v
    info[4, 4] = n / (2 * v * v)
    se = np.sqrt(np.diag(np.linalg.inv(info)))
    names = ['constant', 'unemprt', 'lt_high', 'rho' if lag else 'lambda']
    result = dict(zip(names, [*beta, r]))
    result.update({'se_' + key: value for key, value in zip(names, se)})
    result.update(log_likelihood=ll, sigma2=v, r_squared=1 - v / y.var())
    return result


if __name__ == '__main__':
    sample = data()
    print(json.dumps({m: fit(*sample, m) for m in ('lag', 'error')}, indent=2))
