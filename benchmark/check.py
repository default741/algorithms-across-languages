"""Build the programs of a study, run their tests and check that all results agree.

Usage: python3 benchmark/check.py [STUDY [PROGRAM ...]]     (default: every study)
"""

import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from common import BUILD, Study, empty_folder, environment, expand, load_study, run, study_names


def check(study: Study, key: str) -> tuple[bool, str, dict]:
    """Test one program. Return whether it passed, a message and its result."""
    program = study.programs[key]
    folder = study.folder / program.folder
    workload = study.workload()
    scale = min(study.sizes)
    try:
        tests = empty_folder(BUILD / study.key / "test" / key)
        for command in program.test:
            run(expand(command, tests, study.folder), folder)
        out = empty_folder(BUILD / study.key / "check" / key)
        for command in program.build:
            run(expand(command, out, study.folder), folder)

        data = tests / "input"
        workload.write_input(data, scale)
        start = expand(program.run, out, study.folder)
        options = [*study.arguments, "0", "1"]  # no warm-up, one run
        result = json.loads(run([*start, str(data), *options], folder))
        failed = subprocess.run(
            [*start, "no_such_file", *options], cwd=folder, env=environment(), capture_output=True
        )
        if failed.returncode != 1 or failed.stdout or not failed.stderr:
            raise RuntimeError(f"a missing file gave exit status {failed.returncode}")
        largest = workload.difference(result, scale)
    except (RuntimeError, subprocess.TimeoutExpired) as error:
        return False, f"FAILED\n{error}", {}
    passed = largest <= study.tolerance
    state = "agrees" if passed else "DOES NOT AGREE"
    return passed, f"tests passed, {state} (largest relative difference {largest:.1e})", result


def check_study(study: Study, keys: list[str]) -> bool:
    """Check some programs of a study, or one per language, and print the outcome."""
    unknown = [key for key in keys if key not in study.programs]
    if unknown:
        raise SystemExit(f"{study.key} has no program {', '.join(unknown)}")
    keys = keys or [program.key for program in study.main_programs()]
    print(f"{study.title}:")
    with ThreadPoolExecutor(max_workers=4) as pool:
        outcomes = dict(zip(keys, pool.map(lambda key: check(study, key), keys), strict=True))
    for key, (_, message, _) in outcomes.items():
        print(f"  {study.programs[key].name:<8} {message}")

    fields = study.result_fields
    results = {json.dumps([r[name] for name in fields]) for _, _, r in outcomes.values() if r}
    if len(results) == 1:
        print(f"  Identical in every bit: {', '.join(fields)}.")
    elif results:
        print(f"  There are {len(results)} different results within the tolerance:")
        print("\n".join(sorted(results)))
    return all(passed for passed, _, _ in outcomes.values())


def main() -> int:
    """Check the study and programs named on the command line, or every study."""
    names = sys.argv[1:2] or study_names()
    passed = [check_study(load_study(name), sys.argv[2:]) for name in names]
    return 0 if all(passed) else 1


if __name__ == "__main__":
    sys.exit(main())
