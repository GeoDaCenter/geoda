#!/usr/bin/env python3
"""GeoDa spatial regression solver, backed by spreg.

    solve.py --job <jobdir>        run the job described in <jobdir>/job.json
    solve.py --selftest            end-to-end protocol test on synthetic data
    solve.py --list-models         the model registry, as JSON
    solve.py --engine-info         versions of the interpreter and packages

The wire format is documented in PROTOCOL.md.  This program is deliberately
stateless and single-shot: it reads a job directory, writes a result, exits.
GeoDa owns the directory, the timeout and the process lifetime.

Exit codes
    0  ok                 (result.json written, status "ok")
    1  estimation failed  (result.json written, status "error")
    2  protocol error     (job.json unreadable, protocol mismatch, bad arrays)
"""

from __future__ import annotations

import argparse
import contextlib
import json
import os
import shutil
import sys
import tempfile
import time
import traceback
import warnings as pywarnings
from typing import Any, Dict, List, Optional, Sequence, Tuple

PROTOCOL_VERSION = 1
SOLVER_VERSION = "1.0.0"

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import spreg_models as REG  # noqa: E402  (path set up above)

DTYPES = {"f8": "float64", "i8": "int64", "i4": "int32", "u1": "uint8"}
NPY_DTYPE = {
    "f8": "float64", "i8": "int64", "i4": "int32", "u1": "uint8",
    "f4": "float32", "i2": "int16",
}


class ProtocolError(Exception):
    """The job directory does not satisfy the protocol."""


# ---------------------------------------------------------------------------
# logging
# ---------------------------------------------------------------------------

class Log:
    def __init__(self, path: Optional[str]) -> None:
        self.path = path
        self.fh = open(path, "w", encoding="utf-8") if path else None

    def __call__(self, message: str) -> None:
        line = "[geoda-spreg] %s" % message
        print(line, flush=True)
        if self.fh:
            self.fh.write(line + "\n")
            self.fh.flush()

    def close(self) -> None:
        if self.fh:
            self.fh.close()
            self.fh = None


class _Chatter:
    """Catch what spreg prints so that stdout carries only solver progress."""

    def __init__(self, log: "Log") -> None:
        self.log = log

    def write(self, text: str) -> int:
        if self.log.fh and text.strip():
            self.log.fh.write("    " + text.rstrip() + "\n")
            self.log.fh.flush()
        return len(text)

    def flush(self) -> None:
        if self.log.fh:
            self.log.fh.flush()


# ---------------------------------------------------------------------------
# reading a job
# ---------------------------------------------------------------------------

def read_json(path: str) -> Dict[str, Any]:
    with open(path, "r", encoding="utf-8") as fh:
        return json.load(fh)


def read_arrays(jobdir: str, job: Dict[str, Any], wanted: Sequence[str]):
    """Load the arrays referenced by the job out of data.bin."""
    import numpy as np

    table = job.get("arrays")
    if not isinstance(table, dict) or not table:
        raise ProtocolError("job.json has no 'arrays' table")
    path = os.path.join(jobdir, "data.bin")
    if not os.path.isfile(path):
        raise ProtocolError("data.bin is missing")

    arrays: Dict[str, Any] = {}
    with open(path, "rb") as fh:
        payload = fh.read()
    for name in wanted:
        if name is None:
            continue
        desc = table.get(name)
        if desc is None:
            raise ProtocolError("array %r is referenced but not declared in 'arrays'" % name)
        dtype = NPY_DTYPE.get(desc.get("dtype"))
        if dtype is None:
            raise ProtocolError("array %r has unsupported dtype %r" % (name, desc.get("dtype")))
        shape = tuple(int(s) for s in desc.get("shape", []))
        offset = int(desc.get("offset", 0))
        nbytes = int(desc.get("nbytes", 0))
        expected = int(np.prod(shape)) * np.dtype(dtype).itemsize if shape else 0
        if nbytes != expected:
            raise ProtocolError("array %r: nbytes %d does not match shape %s of %s (%d)"
                                % (name, nbytes, shape, desc["dtype"], expected))
        if offset < 0 or offset + nbytes > len(payload):
            raise ProtocolError("array %r: [%d, %d) is outside data.bin (%d bytes)"
                                % (name, offset, offset + nbytes, len(payload)))
        flat = np.frombuffer(payload, dtype=dtype, count=int(np.prod(shape)) if shape else 0,
                             offset=offset)
        arrays[name] = np.array(flat).reshape(shape) if shape else flat
    return arrays


def collect_array_names(job: Dict[str, Any]) -> List[str]:
    names: List[str] = []

    def add(name: Optional[str]) -> None:
        if name and name not in names:
            names.append(name)

    data = job.get("data", {})
    add((data.get("y") or {}).get("array"))
    for key in ("x", "regimes", "endogenous", "instruments", "coords"):
        block = data.get(key)
        if isinstance(block, dict):
            add(block.get("array"))
    weights = job.get("weights")
    if isinstance(weights, dict):
        for key in ("indptr", "indices", "data"):
            add(weights.get(key))
    return names


# ---------------------------------------------------------------------------
# building the estimation inputs
# ---------------------------------------------------------------------------

def build_data(job: Dict[str, Any], arrays: Dict[str, Any], log: Log) -> Dict[str, Any]:
    import numpy as np

    spec = job.get("data")
    if not isinstance(spec, dict):
        raise ProtocolError("job.json has no 'data' section")
    n = int(spec.get("n", 0))
    if n <= 0:
        raise ProtocolError("job.json: data.n must be positive")

    def block_array(name: str, block: Dict[str, Any], required: bool = True):
        arr = arrays.get(block.get("array")) if isinstance(block, dict) else None
        if arr is None:
            if required:
                raise ProtocolError("array %r is missing for %s" % (block, name))
            return None
        arr = np.asarray(arr, dtype=float)
        if arr.ndim == 1:
            arr = arr.reshape(-1, 1)
        if arr.shape[0] != n:
            raise ProtocolError("%s has %d rows, expected %d" % (name, arr.shape[0], n))
        if not np.isfinite(arr).all():
            raise ProtocolError("%s contains NaN or infinite values" % name)
        return arr

    y_block = spec.get("y") or {}
    y = block_array("y", y_block)
    y_name = str(y_block.get("name") or "y")

    x_block = spec.get("x") or {}
    x = block_array("x", x_block)
    x_names = [str(v) for v in (x_block.get("names") or
                                ["x%d" % (i + 1) for i in range(x.shape[1])])]
    if x.shape[1] != len(x_names):
        raise ProtocolError("data.x has %d columns but %d names" % (x.shape[1], len(x_names)))

    data: Dict[str, Any] = {"n": n, "y": y, "y_name": y_name, "x": x, "x_names": x_names,
                            "constant": bool(spec.get("constant", True))}

    reg_block = spec.get("regimes")
    if isinstance(reg_block, dict):
        arr = np.asarray(arrays[reg_block["array"]]).reshape(-1)
        if arr.shape[0] != n:
            raise ProtocolError("regimes has %d rows, expected %d" % (arr.shape[0], n))
        values = [_scalar_id(v) for v in arr.tolist()]
        order: List[Any] = []
        for v in values:
            if v not in order:
                order.append(v)
        if len(order) < 2:
            raise ProtocolError("the regime variable has a single value; at least two are needed")
        data["regimes"] = values
        data["regime_name"] = str(reg_block.get("name") or "regime")
        data["regime_levels"] = order

    for key, label in (("endogenous", "endogenous variables"), ("instruments", "instruments")):
        block = spec.get(key)
        if isinstance(block, dict):
            arr = block_array(label, block)
            names = [str(v) for v in (block.get("names") or [])]
            data[key] = arr
            data[key + "_names"] = names or ["%s%d" % (key[:3], i + 1)
                                             for i in range(arr.shape[1])]

    coords_block = spec.get("coords")
    if isinstance(coords_block, dict):
        arr = np.asarray(arrays[coords_block["array"]], dtype=float).reshape(-1, 2)
        if arr.shape[0] != n:
            raise ProtocolError("coords has %d rows, expected %d" % (arr.shape[0], n))
        data["coords"] = arr
        data["coords_names"] = [str(v) for v in (coords_block.get("names") or ["X", "Y"])]

    return data


def _scalar_id(value: Any) -> Any:
    """Regime ids keep their identity but must be hashable and JSON-safe."""
    if isinstance(value, float) and value.is_integer():
        return int(value)
    return value


def build_weights(job: Dict[str, Any], arrays: Dict[str, Any], data: Dict[str, Any], log: Log):
    """CSR + transform -> libpysal W."""
    import numpy as np
    import scipy.sparse as sp
    from libpysal import weights as libw

    spec = job.get("weights")
    if not isinstance(spec, dict):
        return None
    n = data["n"]
    if spec.get("format", "csr") != "csr":
        raise ProtocolError("weights.format %r is not supported (use 'csr')" % spec.get("format"))
    if int(spec.get("n", n)) != n:
        raise ProtocolError("weights.n (%s) does not match data.n (%d)" % (spec.get("n"), n))

    indptr = np.asarray(arrays[spec["indptr"]], dtype=np.int64).reshape(-1)
    indices = np.asarray(arrays[spec["indices"]], dtype=np.int32).reshape(-1)
    values = np.asarray(arrays[spec["data"]], dtype=float).reshape(-1)
    if indptr.shape[0] != n + 1:
        raise ProtocolError("weights.indptr must have n+1 = %d entries, got %d"
                            % (n + 1, indptr.shape[0]))
    if indices.shape != values.shape:
        raise ProtocolError("weights.indices and weights.data must have the same length")
    if indptr[-1] != indices.shape[0]:
        raise ProtocolError("weights.indptr[-1] (%d) does not match the number of stored "
                            "weights (%d)" % (indptr[-1], indices.shape[0]))
    if len(indices) and (indices.min() < 0 or indices.max() >= n):
        raise ProtocolError("weights.indices contains out-of-range neighbor ids")
    if not np.isfinite(values).all():
        raise ProtocolError("weights.data contains NaN or infinite values")
    # A kernel weights matrix has ones on the diagonal (that is what spreg's
    # HAC estimator wants); every other matrix spreg accepts has a zero
    # diagonal.  So the diagonal is only rejected for the latter.
    kernel = str(spec.get("kind", "")).lower() == "kernel"
    if not kernel and len(indices) \
            and (indices == np.repeat(np.arange(n), np.diff(indptr))).any():
        raise ProtocolError("weights contain self-loops; spreg requires a zero diagonal")

    transform = str(spec.get("transform", "o" if kernel else "r")).lower()
    if transform not in ("r", "b", "o"):
        raise ProtocolError("weights.transform must be 'r', 'b' or 'o', got %r" % transform)
    if kernel and transform != "o":
        # Row-standardizing or binarizing a kernel matrix would destroy the
        # diagonal of ones that HAC needs, so it is only accepted as sent.
        raise ProtocolError("kernel weights must be sent untransformed "
                            "(transform 'o'), got %r" % transform)

    if transform == "b":
        values = np.ones_like(values)
    if transform == "r":
        # bincount, not reduceat: reduceat misreports rows with no stored weights
        owner = np.repeat(np.arange(n), np.diff(indptr))
        row_sums = np.bincount(owner, weights=values, minlength=n)
        empty = np.where(row_sums == 0)[0]
        if empty.size:
            raise ProtocolError(
                "cannot row-standardize: %d observation(s) have no neighbors (first: %d)"
                % (empty.size, int(empty[0])))

    csr = sp.csr_matrix((values, indices, indptr), shape=(n, n))
    w = libw.WSP(csr).to_W()
    if transform == "r":
        w.transform = "r"
    elif transform == "b":
        w.transform = "b"
    # A kernel matrix stays a plain W here.  run_job turns it into a
    # libpysal Kernel only for HAC, and refuses it for every other model.
    # 'o': leave the weights exactly as sent (transform stays unset)
    log("weights: n=%d, %d stored links, transform=%s, name=%s"
        % (n, len(values), transform, spec.get("name", "")))
    return w


def as_kernel(w: Any) -> Any:
    """The same weights as a libpysal Kernel, which spreg's HAC requires.

    The weight values GeoDa sends already are the kernel weights; only the
    class matters to spreg, so the sparse matrix and its metadata are carried
    over as they are.
    """
    import libpysal.weights as libw

    kernel_w = libw.Kernel.__new__(libw.Kernel)
    kernel_w.__dict__.update(w.__dict__)
    kernel_w.function = "triangular"
    kernel_w.bandwidth = None
    kernel_w.fixed = True
    kernel_w.diagonal = True
    return kernel_w


# ---------------------------------------------------------------------------
# running the model
# ---------------------------------------------------------------------------

def call_estimator(entry: Dict[str, Any], cls: Any, data: Dict[str, Any],
                   kwargs: Dict[str, Any], log: Log):
    # `w_for_model` lets HAC runs keep the kernel matrix for `gwk` while the
    # estimator itself is given no `w`: spreg rejects a kernel matrix there.
    y, x = data["y"], data["x"]
    w = data.get("w_for_model", data.get("w"))
    style = entry["style"]
    regimes = data.get("regimes")
    yend = data.get("endogenous")
    q = data.get("instruments")

    if style == "standard":
        return cls(y, x, w, **kwargs)
    if style == "regimes":
        return cls(y, x, regimes, w, **kwargs)
    if style == "endog":
        return cls(y, x, yend, q, w, **kwargs)
    if style == "endog_regimes_a":
        return cls(y, x, yend, q, regimes, w, **kwargs)
    if style == "endog_regimes_b":
        return cls(y, x, regimes, yend, q, w, **kwargs)
    if style == "endog_regimes_c":                    # GMM_Error_Regimes: w before yend/q
        return cls(y, x, regimes, w, yend, q, **kwargs)
    if style == "nslx":
        return cls(y, x, data["coords"], **kwargs)
    if style == "skater":
        n_clusters = int(kwargs.pop("n_clusters", 5))
        quorum = int(kwargs.pop("quorum", -1))
        model_family = kwargs.pop("model_family", "both")
        estimator = cls()
        try:
            return estimator.fit(n_clusters, W=w, data=x, quorum=quorum,
                                 model_family=model_family, **kwargs)
        except TypeError:
            return estimator.fit(n_clusters, W=w, data=x, quorum=quorum, **kwargs)
    raise ProtocolError("unknown call style %r" % style)


def run_job(jobdir: str, log: Log) -> Tuple[Dict[str, Any], Dict[str, Any]]:
    """Run one job.  Returns (result, observation arrays to write)."""
    import numpy as np
    import spreg

    job = read_json(os.path.join(jobdir, "job.json"))
    protocol = job.get("protocol")
    if protocol != PROTOCOL_VERSION:
        raise ProtocolError("job protocol %r is not supported by this solver (expected %d); "
                            "the engine directory is probably from another GeoDa version"
                            % (protocol, PROTOCOL_VERSION))

    entry = REG.get_model(job.get("model"))
    log("model: %s (%s)" % (entry["id"], entry["class"]))

    arrays = read_arrays(jobdir, job, collect_array_names(job))
    data = build_data(job, arrays, log)
    log("data: n=%d, %d covariate(s), y=%s" % (data["n"], data["x"].shape[1], data["y_name"]))

    requires = entry["requires"]
    if requires["weights"] and not job.get("weights"):
        raise ProtocolError("model %s needs a spatial weights matrix" % entry["id"])
    if requires["regimes"] and "regimes" not in data:
        raise ProtocolError("model %s needs a regime variable" % entry["id"])
    if requires["endog"] and "endogenous" not in data:
        raise ProtocolError("model %s needs at least one endogenous variable" % entry["id"])
    if requires["instruments"] and "instruments" not in data:
        raise ProtocolError("model %s needs at least one instrument" % entry["id"])
    if requires["coords"] and "coords" not in data:
        raise ProtocolError("model %s needs coordinates" % entry["id"])
    if entry["id"] == "Probit":
        values = set(float(v) for v in np.asarray(data["y"]).reshape(-1).tolist())
        if not values <= {0.0, 1.0}:
            raise ProtocolError("Probit needs a dependent variable with values 0 and 1 "
                                "(found %s)" % ", ".join(repr(v) for v in sorted(values)[:4]))

    data["w"] = build_weights(job, arrays, data, log) if job.get("weights") else None
    data["weights_kernel"] = bool(data["w"] is not None
                                  and str((job.get("weights") or {}).get("kind", "")).lower()
                                  == "kernel")

    try:
        kwargs, warnings = REG.validate_options(entry, job.get("options") or {})
    except ValueError as exc:
        raise ProtocolError(str(exc))

    # slx_vars arrives as text from the dialog.  The dialog sends the selected
    # covariate columns by position ("cols:0,2"): a time-variant variable
    # contributes separate columns with the same job name ("GDP" for both
    # "GDP (2000)" and "GDP (2010)"), and a name may contain a comma, so names
    # cannot identify a column.  "vars:" (a comma-separated list of names) is
    # kept for API clients, as are the old "all"/"none" keywords.
    slx_vars = kwargs.get("slx_vars")
    if isinstance(slx_vars, str):
        chosen_positions: Optional[List[int]] = None
        chosen: List[str] = []
        if slx_vars.startswith("cols:"):
            chosen_positions = []
            for item in slx_vars[5:].split(","):
                item = item.strip()
                if not item:
                    continue
                try:
                    position = int(item)
                except ValueError:
                    raise ProtocolError("slx_vars column list is not a list of "
                                        "integer positions: %r" % slx_vars)
                if position < 0 or position >= len(data["x_names"]):
                    raise ProtocolError(
                        "slx_vars column position %d is out of range (the model "
                        "has %d covariate(s))" % (position, len(data["x_names"])))
                chosen_positions.append(position)
            is_none = not chosen_positions
            is_all = False
        elif slx_vars.startswith("vars:"):
            # the chosen column names explicitly; nothing after the prefix means
            # none of them.  A name is a name, so a covariate called "all" or
            # "none" is never taken for a keyword.
            chosen = [name.strip() for name in slx_vars[5:].split(",") if name.strip()]
            is_none = not chosen
            is_all = False
        else:
            # an API client may still send the old keywords or a bare list
            chosen = [name.strip() for name in slx_vars.split(",") if name.strip()]
            names_lower = {name.lower() for name in data["x_names"]}
            keyword = chosen[0].lower() if len(chosen) == 1 else ""
            is_none = keyword == "none" and keyword not in names_lower
            is_all = keyword == "all" and keyword not in names_lower
        if is_none:
            # no lagged covariate: leave SLX out rather than handing spreg an
            # empty block
            kwargs.pop("slx_vars", None)
            kwargs.pop("slx_lags", None)
            warnings.append("SLX variables: none selected, so no covariate is "
                            "lagged")
        elif not is_all:
            # spreg drops a covariate that is constant before it applies
            # slx_vars, so the mask has to be built over the columns that
            # survive that drop, or spreg reports a length mismatch
            diffs = np.ptp(np.asarray(data["x"]), axis=0)
            keep = [bool(d > 0) for d in diffs]
            if chosen_positions is not None:
                chosen_set = set(chosen_positions)
                dropped = [data["x_names"][i] for i in sorted(chosen_set)
                           if not keep[i]]
                kwargs["slx_vars"] = [i in chosen_set
                                      for i, k in enumerate(keep) if k]
            else:
                # an exact name match wins over the case-insensitive fallback,
                # so covariates that differ only in case stay distinct
                by_lower = {}
                for name in data["x_names"]:
                    by_lower.setdefault(name.lower(), name)
                chosen = [name if name in data["x_names"]
                          else by_lower.get(name.lower(), name) for name in chosen]
                unknown = [name for name in chosen if name not in data["x_names"]]
                if unknown:
                    raise ProtocolError("slx_vars names variable(s) that are not "
                                        "covariates: %s" % ", ".join(unknown))
                dropped = [name for name, k in zip(data["x_names"], keep)
                           if not k and name in chosen]
                kept_names = [name for name, k in zip(data["x_names"], keep) if k]
                kwargs["slx_vars"] = [name in chosen for name in kept_names]
            if dropped:
                warnings.append("constant covariate(s) ignored for SLX: %s"
                                % ", ".join(dropped))
            if not kwargs.get("slx_lags"):
                warnings.append("SLX variables were selected but 'SLX lags of X' "
                                "is 0, so no lagged covariate was added")

    # Two options only mean something inside another block of tests.  spreg
    # silently computes neither in that case, so say so rather than return a
    # report that looks as if the test had been run.
    if kwargs.get("moran") and not kwargs.get("spat_diag"):
        warnings.append("Moran's I is computed as part of the spatial dependence "
                        "tests; enable spat_diag (Spatial dependence tests) to "
                        "compute it")
    if kwargs.get("white_test") and not kwargs.get("nonspat_diag"):
        warnings.append("the White test is computed as part of the non-spatial "
                        "diagnostics; enable nonspat_diag (Non-spatial diagnostics) "
                        "to compute it")
    # With White or HAC standard errors spreg itself warns that the White test
    # is not computed; that warning is carried through from model.warning, so
    # the solver does not add a second, near-identical note here.

    # The options below all need a weights matrix, but a non-spatial OLS does
    # not.  Say which option needs it here, rather than let spreg fail with a
    # generic "A weights matrix w must be provided".  HAC is exempt: it needs a
    # kernel matrix and has its own, more specific checks below.
    needs_weights = bool(kwargs.get("spat_diag") or kwargs.get("moran")
                         or int(kwargs.get("slx_lags") or 0) > 0)
    if needs_weights and data["w"] is None and kwargs.get("robust") != "hac":
        raise ProtocolError(
            "model %s needs a spatial weights matrix for the spatial dependence "
            "tests, Moran's I or SLX terms; send weights in the job, or turn "
            "those options off" % entry["id"])

    if entry["style"] in ("regimes", "endog_regimes_a", "endog_regimes_b"):
        # the solver owns the constant for regimes models
        kwargs["constant_regi"] = kwargs.get("constant_regi", "many") if data["constant"] else False
    elif not data["constant"]:
        warnings.append("model %s always includes a constant term in spreg" % entry["id"])

    module_name, _, class_name = entry["class"].partition(":")
    cls = getattr(__import__(module_name, fromlist=[class_name]), class_name)

    # Tell the estimator what the variables are called, so that its own report
    # and the names on the result rows read like GeoDa's variables rather than
    # "var_1" and "endogenous_1".  Which of these a class accepts varies, so the
    # signature decides.
    import inspect

    parameters = inspect.signature(cls.__init__).parameters
    if "name_y" in parameters:
        kwargs["name_y"] = data["y_name"]
    if "name_x" in parameters and data["x_names"]:
        kwargs["name_x"] = data["x_names"]
    if "name_yend" in parameters and data.get("endogenous_names"):
        kwargs["name_yend"] = data["endogenous_names"]
    if "name_q" in parameters and data.get("instruments_names"):
        kwargs["name_q"] = data["instruments_names"]

    # HAC standard errors are computed from a kernel weights matrix, which spreg
    # takes as `gwk`.  The kernel matrix cannot stand in for `w` (spreg rejects
    # it there), so the estimator is given none: for OLS and 2SLS that only
    # drops the spatial diagnostics, which HAC disables anyway.
    if kwargs.get("robust") == "hac":
        if kwargs.get("spat_diag") or kwargs.get("moran"):
            warnings.append("HAC standard errors disable the spatial dependence tests "
                            "and Moran's I; they are not computed for this run")
            # spreg disables spat_diag itself for HAC, but a true moran would
            # still make it demand an ordinary w.  Turn both off explicitly.
            if "spat_diag" in kwargs:
                kwargs["spat_diag"] = False
            if "moran" in kwargs:
                kwargs["moran"] = False
        # Whether the model can do HAC at all comes first, so that an
        # unsupported model is never told its weights are the problem.
        if entry["id"] in ("GM_Lag", "GM_Lag_Regimes"):
            raise ProtocolError("HAC standard errors are not available for the spatial "
                                "lag models: they need an ordinary spatial weights matrix "
                                "for their instruments, and HAC needs a kernel matrix")
        if kwargs.get("slx_lags"):
            raise ProtocolError("HAC standard errors cannot be combined with SLX terms "
                                "here: SLX needs an ordinary spatial weights matrix while "
                                "HAC needs a kernel matrix")
        if "gwk" not in parameters:
            raise ProtocolError("model %s cannot compute HAC standard errors"
                                % entry["id"])
        if data["w"] is None or not data["weights_kernel"]:
            raise ProtocolError("HAC standard errors need a kernel weights matrix; "
                                "choose a kernel weights matrix for this model")
        diagonal = np.asarray(data["w"].sparse.diagonal()).reshape(-1)
        if diagonal.shape[0] != data["n"] or not np.allclose(diagonal, 1.0):
            raise ProtocolError("HAC standard errors need kernel weights with ones "
                                "along the diagonal (this matrix does not have them)")
        # spreg's HAC check compares the diagonal with 1.0 exactly, while the
        # tolerance above also accepts entries that only round to one.  Set an
        # accepted diagonal to exactly one, so a matrix this protocol accepts
        # always estimates.
        if not np.array_equal(diagonal, np.ones_like(diagonal)):
            # spreg reads both the sparse diagonal and the weight lists, so set
            # the self-weights to one and let libpysal rebuild the matrix.
            w = data["w"]
            for i in w.id_order:
                for k, j in enumerate(w.neighbors[i]):
                    if j == i:
                        w.weights[i][k] = 1.0
            w._reset()
        kwargs["gwk"] = as_kernel(data["w"])
        data["w_for_model"] = None
    elif data["weights_kernel"]:
        # A kernel matrix only makes sense as HAC's gwk; as an ordinary w its
        # non-zero diagonal is not what any spreg estimator accepts.
        raise ProtocolError("kernel weights are only supported with HAC standard "
                            "errors (robust 'hac'); choose an ordinary weights matrix "
                            "for this model")

    # Options the solver owns rather than spreg: they say what is computed around
    # the estimator, not how it is estimated, so they are taken out before it is
    # called - and they are not counted as "with ..." in the log line either.
    solver_options = {name: kwargs.pop(name) for name in REG.SOLVER_OPTIONS if name in kwargs}

    log("estimating %s%s" % (entry["id"], "" if not kwargs else " with %s" % _short(kwargs)))
    started = time.time()
    # spreg 1.9.x's condition-number diagnostic takes the square root of a
    # ratio that can be negative and lets numpy report a ComplexWarning; what
    # it keeps is real, so the warning says nothing about this run.  It fires
    # from the estimator and again from the OLS baseline the likelihood ratio
    # test fits, so the whole run is under one recorder.  Other warnings are
    # still reported.
    complex_warning = getattr(getattr(np, "exceptions", None), "ComplexWarning", None)
    if complex_warning is None:
        complex_warning = getattr(np, "ComplexWarning", None)
    caught = []
    with pywarnings.catch_warnings(record=True) as caught:
        pywarnings.simplefilter("always")
        with contextlib.redirect_stdout(_Chatter(log)):     # spreg prints the model name
            model = call_estimator(entry, cls, data, kwargs, log)
        log("done in %.2fs" % (time.time() - started))

        # `robust` is what the fitted model actually used, not what the job
        # asked for: a constructor that defaults to White (GM_Lag_Regimes)
        # reports "white" even when the option was left at its default.
        ctx = {"x_names": data["x_names"], "y_name": data["y_name"], "n": data["n"],
               "yend_names": data.get("endogenous_names"),
               "robust": str(getattr(model, "robust", "") or "")}
        result = REG.extract_result(model, entry, ctx)

        # The tests an estimator does not compute itself but that spreg offers
        # for it as a comparison with another fitted model.
        extra = None
        if solver_options.get("likelihood_ratio"):
            extra = REG.likelihood_ratio_test(entry, data, model, kwargs, log)
    saw_complex = False
    for warning in caught:
        if complex_warning is not None and issubclass(warning.category, complex_warning):
            saw_complex = True
        else:
            pywarnings.warn(warning.message, warning.category)
    if saw_complex:
        log("note: spreg's condition-number diagnostic produced a complex value; "
            "its ComplexWarning was suppressed")
    if extra:
        result.setdefault("diagnostics", []).append(extra)
    warnings += result.setdefault("warnings", [])
    result["warnings"] = warnings

    observations = {}
    obs_arrays: Dict[str, Any] = {}
    if (job.get("outputs") or {}).get("observations", True):
        n = data["n"]
        per_observation = [("yhat", "predy", "f8"), ("resid", "u", "f8"),
                           ("pred_err", "e_pred", "f8"), ("predy_e", "predy_e", "f8"),
                           ("region", "current_labels_", "i4")]     # region: SKATER_reg
        for key, attr, dtype in per_observation:
            value = getattr(model, attr, None)
            if value is None:
                continue
            arr = np.asarray(value).reshape(-1)
            if arr.shape[0] != n:
                continue
            obs_arrays[key] = arr.astype("float64" if dtype == "f8" else "int32")
        if obs_arrays:
            observations = {"n": n, "arrays": {}}
            offset = 0
            for key, arr in obs_arrays.items():
                code = "f8" if arr.dtype.kind == "f" else "i4"
                observations["arrays"][key] = {
                    "dtype": code, "shape": [int(arr.shape[0])],
                    "offset": offset, "nbytes": int(arr.nbytes),
                }
                offset += int(arr.nbytes)
            result["observations"] = observations

    report = getattr(model, "summary", None)
    if not report and "clusters" in result:                     # regionalization
        clusters = result["clusters"]
        report = ("SUMMARY OF OUTPUT: %s\n%s\nRegion sizes: %s\n"
                  % (result["model"]["title"], "-" * 68,
                     ", ".join(str(v) for v in clusters["sizes"])))
    if report and (job.get("outputs") or {}).get("report", True):
        with open(os.path.join(jobdir, "report.txt"), "w", encoding="utf-8") as fh:
            fh.write(report if report.endswith("\n") else report + "\n")
        result["report"] = "report.txt"

    result["dataset"] = {"y": data["y_name"], "x": data["x_names"],
                         "regimes": data.get("regime_name"),
                         "weights": (job.get("weights") or {}).get("name", "")}
    result["_observations"] = obs_arrays
    return result, obs_arrays


def _short(kwargs: Dict[str, Any]) -> str:
    return ", ".join("%s=%s" % (k, v) for k, v in sorted(kwargs.items()) if v is not None)


# ---------------------------------------------------------------------------
# writing a result
# ---------------------------------------------------------------------------

def engine_info() -> Dict[str, Any]:
    import platform

    info = {"solver": SOLVER_VERSION, "python": platform.python_version(),
            "protocol": PROTOCOL_VERSION}
    for mod, key in (("spreg", "spreg"), ("libpysal", "libpysal"), ("numpy", "numpy"),
                     ("pandas", "pandas"), ("scipy", "scipy"), ("sklearn", "scikit-learn")):
        try:
            info[key] = getattr(__import__(mod), "__version__", "unknown")
        except Exception:
            pass
    return info


def write_result(jobdir: str, job_id: Any, result: Dict[str, Any],
                 obs_arrays: Optional[Dict[str, Any]] = None) -> None:
    if obs_arrays:
        path = os.path.join(jobdir, "result.bin")
        with open(path, "wb") as fh:
            for arr in obs_arrays.values():
                fh.write(arr.tobytes(order="C"))
    payload = {"protocol": PROTOCOL_VERSION, "job_id": job_id, "status": "ok",
               "engine": engine_info()}
    payload.update({k: v for k, v in result.items() if not k.startswith("_")})
    with open(os.path.join(jobdir, "result.json"), "w", encoding="utf-8") as fh:
        json.dump(payload, fh, indent=2, allow_nan=False)
        fh.write("\n")


def write_error(jobdir: str, job_id: Any, exc: BaseException, where: str,
                status: str = "error") -> None:
    payload = {"protocol": PROTOCOL_VERSION, "job_id": job_id, "status": status,
               "engine": engine_info(),
               "error": {"type": type(exc).__name__, "message": str(exc),
                         "traceback": "".join(traceback.format_exception(
                             type(exc), exc, exc.__traceback__)), "where": where}}
    try:
        with open(os.path.join(jobdir, "result.json"), "w", encoding="utf-8") as fh:
            json.dump(payload, fh, indent=2)
            fh.write("\n")
    except OSError:
        pass


# ---------------------------------------------------------------------------
# commands
# ---------------------------------------------------------------------------

def cmd_run(jobdir: str) -> int:
    log = Log(os.path.join(jobdir, "solver.log"))
    result_path = os.path.join(jobdir, "result.json")
    if os.path.exists(result_path):
        os.remove(result_path)
    job_id = None
    try:
        try:
            job_id = read_json(os.path.join(jobdir, "job.json")).get("job_id")
        except Exception:
            pass
        import warnings as _warnings

        with _warnings.catch_warnings(record=True) as caught:
            _warnings.simplefilter("always")
            result, obs = run_job(jobdir, log)
        seen = set()
        for item in caught:
            if item.category.__name__ in ("SparseEfficiencyWarning",):
                continue                      # "splu converted its input to CSC" is not news
            text = "%s: %s" % (item.category.__name__, item.message)
            if text not in seen:
                seen.add(text)
                log(text)
                result.setdefault("warnings", []).append(text)
        write_result(jobdir, job_id, result, obs)
        log("result written: %s" % ", ".join(
            "%s=%s" % (k, v) for k, v in (result.get("fit") or {}).items()))
        return 0
    except ProtocolError as exc:
        log("protocol error: %s" % exc)
        write_error(jobdir, job_id, exc, "protocol", status="error")
        return 2
    except Exception as exc:                                  # estimation failure
        log("estimation failed: %s: %s" % (type(exc).__name__, exc))
        log(traceback.format_exc())
        write_error(jobdir, job_id, exc, "estimation", status="error")
        return 1
    finally:
        log.close()


def cmd_selftest() -> int:
    """End-to-end test of the protocol, with a numerical anchor.

    Builds a synthetic job, writes it exactly the way GeoDa does, runs it, and
    checks the OLS coefficients against a direct least-squares solve, then runs
    a lag model and a regimes model.
    """
    import numpy as np

    failures: List[str] = []
    report: Dict[str, Any] = {"checks": []}

    def check(name: str, ok: bool, detail: str = "") -> None:
        report["checks"].append({"name": name, "ok": bool(ok), "detail": detail})
        print("[selftest] %-38s %s %s" % (name, "ok" if ok else "FAIL", detail), flush=True)
        if not ok:
            failures.append(name)

    jobdir = tempfile.mkdtemp(prefix="geoda-spreg-selftest-")
    try:
        # --- a deterministic dataset: 6x10 grid, rook contiguity -----------
        rows, cols = 6, 10
        n = rows * cols
        xs = np.array([[float(i % cols), float(i // cols)] for i in range(n)])
        rng = np.random.default_rng(20261007)
        x1 = rng.normal(size=(n, 1))
        x2 = rng.normal(size=(n, 1))
        y = 1.5 + 2.0 * x1 - 0.75 * x2 + rng.normal(scale=0.5, size=(n, 1))
        x = np.hstack([x1, x2])

        rows_idx, cols_idx, vals = [], [], []
        for r in range(rows):
            for c in range(cols):
                i = r * cols + c
                for dr, dc in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    rr, cc = r + dr, c + dc
                    if 0 <= rr < rows and 0 <= cc < cols:
                        rows_idx.append(i)
                        cols_idx.append(rr * cols + cc)
                        vals.append(1.0)
        order = np.argsort(np.array(rows_idx), kind="stable")
        rows_idx, cols_idx, vals = np.array(rows_idx)[order], np.array(cols_idx)[order], \
            np.array(vals)[order]
        indptr = np.zeros(n + 1, dtype=np.int64)
        np.add.at(indptr, rows_idx + 1, 1)
        indptr = np.cumsum(indptr)
        # Split the grid down the middle by column, so both regimes get 30
        # observations.  A regime with fewer observations than the White
        # test's auxiliary design has columns would make that design singular.
        regime = np.array([int((i % cols) >= cols // 2) for i in range(n)])

        # An endogenous regressor and its instrument, for the TSLS HAC cases.
        z_iv = rng.normal(size=(n, 1))
        endog = 0.6 * z_iv + rng.normal(scale=0.5, size=(n, 1))

        # A kernel weights matrix for HAC: ones on the diagonal, the kernel
        # weight (0.5) off it.  It is carried untransformed, as GeoDa sends it.
        k_rows = np.concatenate([rows_idx, np.arange(n)])
        k_cols = np.concatenate([cols_idx, np.arange(n)])
        k_vals = np.concatenate([np.full(rows_idx.shape[0], 0.5), np.ones(n)])
        k_order = np.argsort(k_rows, kind="stable")
        k_rows, k_cols, k_vals = k_rows[k_order], k_cols[k_order], k_vals[k_order]
        k_indptr = np.zeros(n + 1, dtype=np.int64)
        np.add.at(k_indptr, k_rows + 1, 1)
        k_indptr = np.cumsum(k_indptr)
        kernel_weights = {"format": "csr", "n": n, "indptr": "k_indptr",
                          "indices": "k_indices", "data": "k_data",
                          "transform": "o", "kind": "kernel", "name": "grid-kernel"}

        arrays = {"y": y.reshape(-1, 1), "x": x, "regime": regime.reshape(-1, 1),
                  "ybin": (y > np.median(y)).astype(float).reshape(-1, 1),
                  "yend": endog, "q": z_iv,
                  "w_indptr": indptr, "w_indices": cols_idx.astype(np.int32),
                  "w_data": vals, "coords": xs,
                  "k_indptr": k_indptr, "k_indices": k_cols.astype(np.int32),
                  "k_data": k_vals}
        spec = {
            "protocol": PROTOCOL_VERSION, "job_id": "selftest",
            "created": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            "app": {"name": "GeoDa", "version": "selftest", "platform": sys.platform},
            "model": "OLS",
            "options": {},
            "data": {"n": n, "y": {"name": "y", "array": "y"},
                     "x": {"names": ["x1", "x2"], "array": "x"}, "constant": True,
                     "regimes": {"name": "regime", "array": "regime"},
                     "coords": {"names": ["X", "Y"], "array": "coords"}},
            "weights": {"format": "csr", "n": n, "indptr": "w_indptr", "indices": "w_indices",
                        "data": "w_data", "transform": "r", "name": "grid-rook"},
            "outputs": {"observations": True, "report": True},
        }
        write_job_dir(jobdir, spec, arrays)
        check("job directory written", os.path.isfile(os.path.join(jobdir, "data.bin")))

        def run(model: str, options: Optional[Dict[str, Any]] = None,
                weights: str = "spatial", iv: bool = False,
                y_array: Optional[str] = None):
            job = json.loads(json.dumps(spec))
            job["model"] = model
            job["options"] = options or {}
            if y_array:
                job["data"]["y"] = {"name": y_array, "array": y_array}
            if weights == "none":                     # a non-spatial OLS
                job.pop("weights", None)
            elif weights == "kernel":                # the kernel matrix for HAC
                job["weights"] = dict(kernel_weights)
            if iv:                                   # TSLS needs both
                job["data"]["endogenous"] = {"names": ["endog"], "array": "yend"}
                job["data"]["instruments"] = {"names": ["z"], "array": "q"}
            write_job_dir(jobdir, job, arrays)
            code = cmd_run(jobdir)
            result = read_json(os.path.join(jobdir, "result.json"))
            return code, result

        # The spatial dependence tests are opt-in, so ask for them explicitly.
        code, res = run("OLS", {"spat_diag": True})
        check("OLS runs", code == 0 and res["status"] == "ok",
              res.get("error", {}).get("message", ""))

        # numerical anchor: OLS coefficients must equal a direct least-squares solve
        design = np.hstack([np.ones((n, 1)), x1, x2])
        beta_ref = np.linalg.lstsq(design, y, rcond=None)[0].reshape(-1)
        beta = np.array([float(v) for v in (res.get("coefficients") or {}).get("estimate", [])])
        same = beta.shape == beta_ref.shape and np.allclose(beta, beta_ref, rtol=1e-8, atol=1e-8)
        check("OLS coefficients match numpy least squares", same,
              "max|diff|=%.3g" % (np.abs(beta - beta_ref).max() if beta.shape == beta_ref.shape
                                  else float("nan")))

        names = (res.get("coefficients") or {}).get("names", [])
        check("coefficient names rewritten", names[:3] == ["CONSTANT", "x1", "x2"], str(names[:3]))
        check("fit statistics present", {"r2", "logll", "aic"} <= set(res["fit"]),
              str(sorted(res["fit"])))
        check("spatial diagnostics present (spat_diag)",
              any(d["name"] == "lm_lag" for d in res["diagnostics"]),
              "%d diagnostic(s)" % len(res["diagnostics"]))
        check("engine info present", "spreg" in res.get("engine", {}),
              str(res.get("engine", {}).get("spreg")))
        check("observations written", os.path.getsize(os.path.join(jobdir, "result.bin")) == 2 * n * 8)
        check("report written", os.path.isfile(os.path.join(jobdir, "report.txt")))

        # The defaults ask for no spatial test, with or without weights.
        code, res = run("OLS")
        check("weighted OLS runs", code == 0 and res["status"] == "ok",
              res.get("error", {}).get("message", ""))
        default_spatial = [d for d in res.get("diagnostics", [])
                           if d.get("group") == "spatial dependence"]
        check("weighted OLS default has no spatial diagnostics", not default_spatial,
              str([d.get("name") for d in default_spatial]))

        # A non-spatial OLS needs no weights at all.
        code, res = run("OLS", weights="none")
        check("no-weights OLS runs", code == 0 and res["status"] == "ok",
              res.get("error", {}).get("message", ""))
        spatial_diag = [d for d in res.get("diagnostics", [])
                        if d.get("group") == "spatial dependence"]
        check("no-weights OLS has no spatial diagnostics", not spatial_diag,
              str([d.get("name") for d in spatial_diag]))

        # Moran's I and the White test are nested in other option blocks.
        # Asking for one on its own must warn, not silently compute nothing.
        code, res = run("OLS", {"moran": True})
        warned = " ".join(res.get("warnings") or [])
        check("Moran without spat_diag warns",
              code == 0 and res["status"] == "ok"
              and not any(d.get("name") == "moran_res" for d in res.get("diagnostics", []))
              and "moran" in warned.lower(), warned[:90])
        code, res = run("OLS", {"white_test": True, "nonspat_diag": False})
        warned = " ".join(res.get("warnings") or [])
        check("White test without nonspat_diag warns",
              code == 0 and res["status"] == "ok"
              and not any(d.get("name") == "white" for d in res.get("diagnostics", []))
              and "white" in warned.lower(), warned[:90])

        # ... and the tests do appear when their parent option is on.
        code, res = run("OLS", {"spat_diag": True, "moran": True})
        moran = next((d for d in res.get("diagnostics", [])
                      if d.get("name") == "moran_res"), None)
        check("Moran's I present when requested",
              code == 0 and res["status"] == "ok" and moran is not None
              and moran.get("stat") is not None and moran.get("p") is not None
              and np.isfinite([moran["stat"], moran["p"]]).all(), str(moran))

        code, res = run("OLS", {"white_test": True})
        white = next((d for d in res.get("diagnostics", [])
                      if d.get("name") == "white"), None)
        check("White test present when requested",
              code == 0 and res["status"] == "ok" and white is not None
              and white.get("stat") is not None and white.get("p") is not None
              and np.isfinite([white["stat"], white["p"]]).all(), str(white))

        # White standard errors drop the White test.  spreg's model.warning is
        # carried through; the solver no longer adds a second note, so exactly
        # one warning may mention the White test.
        for white_options, white_weights in (
                ({"white_test": True, "robust": "white"}, "spatial"),
                ({"white_test": True, "robust": "hac"}, "kernel")):
            code, res = run("OLS", white_options, weights=white_weights)
            white_notes = [w for w in res.get("warnings") or []
                           if "white test" in w.lower()]
            check("White test with %s warns" % white_options["robust"],
                  code == 0 and res["status"] == "ok"
                  and not any(d.get("name") == "white" for d in res.get("diagnostics", []))
                  and len(white_notes) == 1
                  and "estimated by" in white_notes[0].lower(),
                  " ".join(white_notes)[:120])

        # HAC turns the spatial diagnostics off; a direct protocol job has to
        # hear about it rather than get a report that silently omits them.
        code, res = run("OLS", {"robust": "hac", "spat_diag": True, "moran": True},
                        weights="kernel")
        warned = " ".join(res.get("warnings") or [])
        check("HAC disables spatial tests with a warning",
              code == 0 and res["status"] == "ok"
              and not any(d.get("name") in ("lm_lag", "moran_res")
                          for d in res.get("diagnostics", []))
              and "hac" in warned.lower()
              and ("spatial" in warned.lower() or "moran" in warned.lower()),
              warned[:120])

        # Asking for an option that needs weights without sending any should
        # name the option, not fall through to spreg's generic message.
        code, res = run("OLS", {"spat_diag": True}, weights="none")
        message = res.get("error", {}).get("message", "")
        check("spatial tests without weights give a clear error",
              code == 2 and res["status"] == "error"
              and "weights matrix" in message.lower()
              and "must be provided" not in message.lower(), message[:100])
        code, res = run("OLS", {"slx_lags": 1}, weights="none")
        message = res.get("error", {}).get("message", "")
        check("SLX without weights gives a clear error",
              code == 2 and res["status"] == "error"
              and "weights matrix" in message.lower()
              and "must be provided" not in message.lower(), message[:100])

        # HAC is computed from a kernel matrix: ones on the diagonal, sent as is.
        code, res_hac = run("OLS", {"robust": "hac"}, weights="kernel")
        check("kernel weights with HAC run", code == 0 and res_hac["status"] == "ok",
              res_hac.get("error", {}).get("message", ""))
        hac_se = np.asarray((res_hac.get("coefficients") or {}).get("std_err", []),
                            dtype=float)

        code, res_white = run("OLS", {"robust": "white"})
        check("White standard errors run", code == 0 and res_white["status"] == "ok",
              res_white.get("error", {}).get("message", ""))
        white_se = np.asarray((res_white.get("coefficients") or {}).get("std_err", []),
                              dtype=float)
        differs = (hac_se.shape == white_se.shape and hac_se.size > 0
                   and np.isfinite(hac_se).all() and np.isfinite(white_se).all()
                   and not np.allclose(hac_se, white_se))
        check("HAC standard errors differ from White", differs,
              "max|diff|=%.3g" % (np.abs(hac_se - white_se).max()
                                  if hac_se.shape == white_se.shape else float("nan")))

        # A kernel matrix is HAC's gwk only, and only in its stored form.
        code, res = run("OLS", weights="kernel")
        message = res.get("error", {}).get("message", "")
        check("kernel weights without HAC refused",
              code != 0 and res["status"] == "error"
              and "hac" in message.lower() and "kernel" in message.lower(),
              message[:80])

        def refused_transform(value: str):
            job = json.loads(json.dumps(spec))
            job["options"] = {"robust": "hac"}
            job["weights"] = dict(kernel_weights)
            job["weights"]["transform"] = value
            write_job_dir(jobdir, job, arrays)
            code = cmd_run(jobdir)
            result = read_json(os.path.join(jobdir, "result.json"))
            return code, result.get("error", {}).get("message", "")

        code, message = refused_transform("b")
        check("kernel weights reject transform 'b'",
              code == 2 and "kernel" in message.lower() and "transform" in message.lower(),
              message[:80])
        code, message = refused_transform("r")
        check("kernel weights reject transform 'r'",
              code == 2 and "kernel" in message.lower() and "transform" in message.lower(),
              message[:80])
        code, message = refused_transform("x")
        check("kernel weights reject unknown transform",
              code == 2 and "transform" in message.lower(), message[:80])

        # An ordinary (zero-diagonal) matrix is not a kernel: say so, clearly.
        code, res = run("OLS", {"robust": "hac"})
        message = res.get("error", {}).get("message", "")
        check("HAC with ordinary weights refused",
              code != 0 and res["status"] == "error" and "kernel" in message.lower(),
              message[:80])

        # The other models whose spreg signature takes `robust` and `gwk`.
        # HAC must actually change the standard errors, not merely return ok.
        for model, needs_iv in (("OLS_Regimes", False), ("TSLS", True),
                                ("TSLS_Regimes", True)):
            code, res = run(model, {"robust": "hac"}, weights="kernel", iv=needs_iv)
            hac_ok = code == 0 and res["status"] == "ok"
            check("%s with HAC runs" % model, hac_ok,
                  res.get("error", {}).get("message", ""))
            code, res_w = run(model, {"robust": "white"}, iv=needs_iv)
            model_hac_se = np.asarray((res.get("coefficients") or {}).get("std_err", []),
                                      dtype=float)
            model_white_se = np.asarray((res_w.get("coefficients") or {}).get("std_err", []),
                                        dtype=float)
            same_shape = model_hac_se.shape == model_white_se.shape
            check("%s HAC std_err differs from White" % model,
                  hac_ok and code == 0 and res_w["status"] == "ok"
                  and same_shape and model_hac_se.size > 0
                  and np.isfinite(model_hac_se).all() and np.isfinite(model_white_se).all()
                  and not np.allclose(model_hac_se, model_white_se),
                  "max|diff|=%.3g" % (np.abs(model_hac_se - model_white_se).max()
                                      if same_shape else float("nan")))

        # "none" means unadjusted.  spreg's default for GM_Lag_Regimes is
        # White, so the solver has to pass robust=None rather than omit it.
        code, res_none = run("GM_Lag_Regimes", {"robust": "none"})
        code, res_white = run("GM_Lag_Regimes", {"robust": "white"})
        none_se = np.asarray((res_none.get("coefficients") or {}).get("std_err", []),
                             dtype=float)
        gm_white_se = np.asarray((res_white.get("coefficients") or {}).get("std_err", []),
                                 dtype=float)
        same_shape = none_se.shape == gm_white_se.shape
        check("GM_Lag_Regimes none is not White",
              code == 0 and res_none["status"] == "ok" and res_white["status"] == "ok"
              and same_shape and none_se.size > 0 and np.isfinite(none_se).all()
              and not np.allclose(none_se, gm_white_se),
              "max|diff|=%.3g" % (np.abs(none_se - gm_white_se).max()
                                  if same_shape else float("nan")))

        # A direct spreg call with robust=None is the unadjusted reference.
        import scipy.sparse as sp
        import libpysal.weights as libw
        from spreg.twosls_sp_regimes import GM_Lag_Regimes
        direct_w = libw.WSP(sp.csr_matrix((vals, cols_idx, indptr),
                                          shape=(n, n))).to_W()
        direct_w.transform = "r"
        direct = GM_Lag_Regimes(y, x, regime.reshape(-1), None, None, direct_w,
                                robust=None, w_lags=1, lag_q=True, slx_lags=0,
                                sig2n_k=True, spat_diag=True,
                                constant_regi="many", cols2regi="all")
        direct_se = np.asarray(direct.std_err, dtype=float)
        same_shape = none_se.shape == direct_se.shape
        check("GM_Lag_Regimes none matches unadjusted",
              same_shape and np.allclose(none_se, direct_se, rtol=1e-6, atol=1e-8),
              "max|diff|=%.3g" % (np.abs(none_se - direct_se).max()
                                  if same_shape else float("nan")))

        # The registry no longer offers the ML linear estimators; GM_Lag is its
        # lag model.  It takes no `method` option - the log-Jacobian method is
        # an ML-only option, so passing one would now fail validation.
        code, res = run("GM_Lag")
        spatial = (res.get("spatial_parameters") or [{}])[0]
        lag = spatial.get("estimate")
        check("GM_Lag runs", code == 0 and res["status"] == "ok",
              res.get("error", {}).get("message", ""))
        # GM_Lag is IV/2SLS, so its lag coefficient is not bounded by ML
        # feasibility; on this DGP the true value is small, so (-1, 1) still
        # catches a coefficient read from the wrong column.
        check("GM_Lag reports a lag parameter in (-1, 1)",
              spatial.get("role") == "lag" and lag is not None
              and -1.0 < float(lag) < 1.0,
              "role=%s lag=%s" % (spatial.get("role"), lag))

        code, res = run("OLS_Regimes")
        check("OLS_Regimes runs", code == 0 and res["status"] == "ok",
              res.get("error", {}).get("message", ""))
        check("regimes table regimized",
              any("0_" in nm for nm in (res.get("coefficients") or {}).get("names", [])),
              str((res.get("coefficients") or {}).get("names", [])[:3]))

        # Probit stores its optimizer status as a bool in model.warning.  A fit
        # stopped after one iteration must say it did not converge, not leak a
        # bare "True" into the report.
        code, res = run("Probit", {"maxiter": 1}, y_array="ybin")
        probit_warnings = list(res.get("warnings") or [])
        check("Probit non-convergence warns readably",
              code == 0 and res["status"] == "ok"
              and any("did not converge" in w.lower() for w in probit_warnings)
              and not any(w.strip().lower() == "true" for w in probit_warnings),
              " | ".join(probit_warnings)[:140])

        # `robust` is an enum; an unknown value has to be rejected with a message
        # that names the offending option.
        code, res = run("OLS", {"robust": "bogus"})
        check("bad option reported as an error", code != 0 and res["status"] == "error",
              res.get("error", {}).get("message", "")[:70])
        check("bad option names the option",
              "robust" in res.get("error", {}).get("message", ""),
              res.get("error", {}).get("message", "")[:70])

        broken = json.loads(json.dumps(spec))
        broken["protocol"] = 99
        write_job_dir(jobdir, broken, arrays)
        code = cmd_run(jobdir)
        res = read_json(os.path.join(jobdir, "result.json"))
        check("protocol mismatch refused", code == 2 and "protocol" in res["error"]["message"],
              res["error"]["message"][:70])

        broken = json.loads(json.dumps(spec))
        write_job_dir(jobdir, broken, arrays)
        path = os.path.join(jobdir, "job.json")
        doc = read_json(path)
        doc["arrays"]["y"]["nbytes"] = 7                      # inconsistent descriptor
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(doc, fh, indent=2)
        code = cmd_run(jobdir)
        res = read_json(os.path.join(jobdir, "result.json"))
        check("inconsistent array refused", code == 2 and res["status"] == "error",
              res["error"]["message"][:70])
    finally:
        shutil.rmtree(jobdir, ignore_errors=True)

    report["ok"] = not failures
    print(json.dumps({"selftest": "passed" if not failures else "failed",
                      "failures": failures}, indent=2))
    return 0 if not failures else 1


def write_job_dir(jobdir: str, spec: Dict[str, Any], arrays: Dict[str, Any]) -> None:
    """Write job.json + data.bin.  The same layout the C++ side uses."""
    import numpy as np

    os.makedirs(jobdir, exist_ok=True)
    offsets: Dict[str, Any] = {}
    offset = 0
    with open(os.path.join(jobdir, "data.bin"), "wb") as fh:
        for name, arr in arrays.items():
            arr = np.ascontiguousarray(arr)
            fh.write(arr.tobytes(order="C"))
            offsets[name] = {"dtype": {"float64": "f8", "int64": "i8", "int32": "i4",
                                       "uint8": "u1"}[arr.dtype.name],
                             "shape": [int(s) for s in arr.shape],
                             "offset": offset, "nbytes": int(arr.nbytes)}
            offset += int(arr.nbytes)
    spec = dict(spec)
    spec["arrays"] = offsets
    with open(os.path.join(jobdir, "job.json"), "w", encoding="utf-8") as fh:
        json.dump(spec, fh, indent=2)
        fh.write("\n")


def cmd_list_models(out: Optional[str] = None) -> int:
    text = json.dumps({"protocol": PROTOCOL_VERSION, "engine": engine_info(),
                       "models": REG.list_models()}, indent=2) + "\n"
    if out:
        with open(out, "w", encoding="utf-8") as fh:
            fh.write(text)
    else:
        print(text, end="")
    return 0


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="GeoDa spreg solver")
    parser.add_argument("--job", metavar="DIR", help="job directory to run")
    parser.add_argument("--selftest", action="store_true", help="run the end-to-end protocol test")
    parser.add_argument("--list-models", action="store_true", help="print the model registry")
    parser.add_argument("--engine-info", action="store_true", help="print versions")
    # GeoDa waits for a file rather than for this process to exit, because the
    # event loop that would deliver the exit code is not running while a dialog
    # is blocked on us; --out is how it gets an answer it can poll for.
    parser.add_argument("--out", metavar="FILE",
                        help="write the answer of --engine-info / --list-models to FILE")
    args = parser.parse_args(argv)

    if args.engine_info:
        text = json.dumps(engine_info(), indent=2) + "\n"
        if args.out:
            with open(args.out, "w", encoding="utf-8") as fh:
                fh.write(text)
        else:
            print(text, end="")
        return 0
    if args.list_models:
        return cmd_list_models(args.out)
    if args.selftest:
        return cmd_selftest()
    if args.job:
        return cmd_run(args.job)
    parser.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main())
