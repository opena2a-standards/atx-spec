#!/usr/bin/env python3
"""Assert the current conformance profile is the answer key of core.md 1.3.

schemas/conformance-profiles-v1.json holds two answer keys for the local
verification algorithm of core.md section 1.3. The historical profile records
the verdicts the atx-conformance fixtures pin as shipped. Every one of its
cases that pins ACCEPT carries an expiresAt in 2099 beside an issuedAt in 2026,
which the lifetime bound of section 1.3 step 2 rejects, and six of them declare
atcVersion 1.1 with no ML-DSA-65 entry, which the required-suites rule of step
5 rejects. A verifier that applied the current text therefore disagreed with
the only answer key there was. The current profile is the key the current text
agrees with, and this check holds it to that.

A case names what the verifier is given: the credential's atcVersion, the
algorithm of each signature it declares (suites), its issuedAt and expiresAt,
and the verifier's clock. A case of the current profile that rejects for a
reason those members do not show names it in fault, as the step of section 1.3
at which the case is built to fail and the category of that failure. The check
works out each case's outcome from those members, taking the first step that
rejects:

  step 1  a fault of step 1 (PARSE_ERROR or UNSUPPORTED_VERSION);
  step 2  expiresAt more than the credential TTL plus the clock-skew bound
          after issuedAt (EXPIRED, whatever the clock), then the clock more
          than the skew bound past the earlier of expiresAt and issuedAt plus
          the TTL (EXPIRED);
  step 3  a fault of step 3 (UNTRUSTED_ISSUER);
  step 4  no Ed25519 entry declared, or a fault of step 4 (SIGNATURE_INVALID);
  step 5  atcVersion 1.1 with no ML-DSA-65 entry declared, or a fault of step 5
          (SIGNATURE_INVALID);
  step 6  a fault of step 6 (REVOKED);
  step 7  a fault of step 7 (INSUFFICIENT_SIGNER_AUTHORITIES);
  step 8  ACCEPT.

It fails, naming the profile, the case and a rule in brackets, unless:

  - the file is a JSON object of the shape above, with bounds that give the
    seven-day TTL and the skew bound core.md states [file], [shape], [bound];
  - at least one profile has status "historical" [historical] and exactly one
    has status "current" [current];
  - each case of the current profile pins the outcome worked out for it. The
    rule names what decided that outcome: [lifetime] and [window] for step 2,
    [suites] for the declared suites of steps 4 and 5, [fault] for the fault
    the case names, and [accept] when no step rejects and the case pins REJECT;
  - a fault names a step from 1 to 7 and a category that step yields, and no
    case of the current profile pins a category that no step yields, such as
    REVOCATION_UNKNOWN, which step 6 does not name [category];
  - no case of the current profile carries an issuedAt more than the skew bound
    after its clock: step 2 rejects it and core.md names no category for a
    credential that is not yet valid [window];
  - every case of a historical profile is a case of the current profile or is
    named in its notCarried list with a reason, and not both [carried];
  - the core.md section 12 line opening with **Profiles.** names the file and
    each profile in backticks and says "historical" and "current" [unnamed].

A historical profile is not held to the steps: it records what was shipped.
For each one the check prints how many of its cases keep their pinned verdict
(ACCEPT or REJECT) under the lifetime bound alone and under the required-suites
rule alone, so the disagreement that made the profile historical stays
measured. Those lines do not change the exit status.

The check reads no fixture and no key; the signed fixtures are in
opena2a-standards/atx-conformance.

    python3 scripts/check_conformance_profiles.py [--root <tree>]

--root names the tree whose core.md and schemas/conformance-profiles-v1.json
are read (default: this repository); scripts/test_conformance_profiles.sh uses
it on scratch trees.

Exit 0 when every rule holds, 1 otherwise, 2 on a usage error.
"""

import argparse
import datetime
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PROFILES = "schemas/conformance-profiles-v1.json"

# The category a rejection at each step of core.md 1.3 carries.
STEP_CATEGORIES = {
    1: ("PARSE_ERROR", "UNSUPPORTED_VERSION"),
    2: ("EXPIRED",),
    3: ("UNTRUSTED_ISSUER",),
    4: ("SIGNATURE_INVALID",),
    5: ("SIGNATURE_INVALID",),
    6: ("REVOKED",),
    7: ("INSUFFICIENT_SIGNER_AUTHORITIES",),
}
CATEGORIES = {c for cats in STEP_CATEGORIES.values() for c in cats}
SUITES = ("Ed25519", "ML-DSA-65")
TTL_SECONDS = 7 * 24 * 3600
TIMESTAMP_RE = re.compile(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$")


def parse_time(value):
    """Seconds since the epoch for an RFC 3339 UTC timestamp, or None."""
    if not isinstance(value, str) or not TIMESTAMP_RE.match(value):
        return None
    try:
        moment = datetime.datetime.strptime(value, "%Y-%m-%dT%H:%M:%SZ")
    except ValueError:
        return None
    return int(moment.replace(tzinfo=datetime.timezone.utc).timestamp())


def case_shape(case, current):
    """Return a list of what is wrong with the shape of one case."""
    if not isinstance(case, dict):
        return ["is not an object"]
    wrong = []
    if not isinstance(case.get("id"), str) or not case.get("id"):
        wrong.append("has no id")
    if not isinstance(case.get("atcVersion"), str):
        wrong.append("has no atcVersion string")
    suites = case.get("suites")
    if not isinstance(suites, list) or any(s not in SUITES for s in suites):
        wrong.append("suites is not a list of " + " and ".join(SUITES))
    for member in ("issuedAt", "expiresAt", "clock"):
        if parse_time(case.get(member)) is None:
            wrong.append(f"{member} is not a timestamp of the form 2026-01-01T00:00:00Z")
    expected = case.get("expected")
    if not isinstance(expected, dict) or expected.get("verifyResult") not in ("ACCEPT", "REJECT"):
        wrong.append("expected.verifyResult is not ACCEPT or REJECT")
    elif expected["verifyResult"] == "REJECT" and not isinstance(expected.get("rejectCategory"), str):
        wrong.append("pins REJECT with no rejectCategory")
    elif expected["verifyResult"] == "ACCEPT" and "rejectCategory" in expected:
        wrong.append("pins ACCEPT with a rejectCategory")
    if "fault" in case:
        fault = case["fault"]
        if not current:
            pass
        elif (not isinstance(fault, dict) or isinstance(fault.get("step"), bool)
              or not isinstance(fault.get("step"), int) or not isinstance(fault.get("category"), str)):
            wrong.append("fault is not an object with an integer step and a category")
    return wrong


def lifetime(case):
    return parse_time(case["expiresAt"]) - parse_time(case["issuedAt"])


def outcome(case, ttl, skew):
    """Work out (verdict, category, rule) for a case of the current profile."""
    fault = case.get("fault")
    issued = parse_time(case["issuedAt"])
    expires = parse_time(case["expiresAt"])
    clock = parse_time(case["clock"])
    for step in range(1, 8):
        if step == 2:
            if expires - issued > ttl + skew:
                return "REJECT", "EXPIRED", "lifetime"
            if clock > min(expires, issued + ttl) + skew:
                return "REJECT", "EXPIRED", "window"
        if step == 4 and "Ed25519" not in case["suites"]:
            return "REJECT", "SIGNATURE_INVALID", "suites"
        if step == 5 and case["atcVersion"] == "1.1" and "ML-DSA-65" not in case["suites"]:
            return "REJECT", "SIGNATURE_INVALID", "suites"
        if fault is not None and fault["step"] == step:
            return "REJECT", fault["category"], "fault"
    return "ACCEPT", None, "accept"


def pinned(case):
    expected = case["expected"]
    return expected["verifyResult"], expected.get("rejectCategory")


def show(verdict, category):
    return verdict if category is None else f"{verdict} {category}"


def check_current(name, profile, bounds, problems):
    ttl, skew = bounds
    for case in profile["cases"]:
        where = f"{PROFILES}: {name}/{case['id']}"
        fault = case.get("fault")
        if fault is not None:
            step, category = fault["step"], fault["category"]
            if step not in STEP_CATEGORIES:
                problems.append(f"{where} [category] fault names step {step}; a case is built to "
                                "fail at one of steps 1 to 7 of core.md 1.3")
                continue
            if category not in STEP_CATEGORIES[step]:
                problems.append(f"{where} [category] fault names {category} at step {step}, which "
                                "yields " + " or ".join(STEP_CATEGORIES[step]))
                continue
        verdict, category = pinned(case)
        if category is not None and category not in CATEGORIES:
            problems.append(f"{where} [category] pins {category}, which no step of core.md 1.3 "
                            "yields")
            continue
        if parse_time(case["issuedAt"]) > parse_time(case["clock"]) + skew:
            problems.append(f"{where} [window] issuedAt is more than {skew} seconds after the "
                            "clock; core.md names no category for a credential not yet valid")
            continue
        got_verdict, got_category, rule = outcome(case, ttl, skew)
        if (got_verdict, got_category) == (verdict, category):
            continue
        why = {
            "lifetime": f"expiresAt lies {lifetime(case)} seconds after issuedAt, more than "
                        f"the {ttl + skew} of core.md 1.3 step 2",
            "window": "the clock is past the validity window of core.md 1.3 step 2",
            "suites": "the declared suites " + json.dumps(case["suites"]) + " fail "
                      + ("the required-suites rule of core.md 1.3 step 5"
                         if "Ed25519" in case["suites"] else
                         "core.md 1.3 step 4, which verifies an Ed25519 signature"),
            "fault": f"the case names a fault at step {fault['step'] if fault else '?'}",
            "accept": "no step of core.md 1.3 rejects the case as described",
        }[rule]
        problems.append(f"{where} [{rule}] pins {show(verdict, category)} but core.md 1.3 gives "
                        f"{show(got_verdict, got_category)}: {why}")


def check_carried(name, profile, historical, problems):
    current_ids = {case["id"] for case in profile["cases"]}
    not_carried = profile.get("notCarried", [])
    listed = set()
    if not isinstance(not_carried, list):
        problems.append(f"{PROFILES}: {name} [shape] notCarried is not a list")
        not_carried = []
    for entry in not_carried:
        if (not isinstance(entry, dict) or not isinstance(entry.get("id"), str)
                or not isinstance(entry.get("reason"), str) or not entry["reason"].strip()):
            problems.append(f"{PROFILES}: {name} [carried] a notCarried entry is not an object "
                            "with an id and a reason")
            continue
        listed.add(entry["id"])
    historical_ids = set()
    for old_name, old in historical:
        for case in old["cases"]:
            historical_ids.add(case["id"])
            if case["id"] in current_ids and case["id"] in listed:
                problems.append(f"{PROFILES}: {name}/{case['id']} [carried] is a case of the "
                                "profile and is named in its notCarried list")
            elif case["id"] not in current_ids and case["id"] not in listed:
                problems.append(f"{PROFILES}: {name}/{case['id']} [carried] is a case of "
                                f"{old_name} that the profile neither carries nor names in "
                                "notCarried")
    for case_id in sorted(listed - historical_ids):
        problems.append(f"{PROFILES}: {name}/{case_id} [carried] is named in notCarried and is a "
                        "case of no historical profile")


def agreement(profile, ttl, skew):
    """Count the cases of a historical profile that keep their pinned verdict."""
    total = len(profile["cases"])
    under_lifetime = under_suites = 0
    for case in profile["cases"]:
        verdict = case["expected"]["verifyResult"]
        if not (verdict == "ACCEPT" and lifetime(case) > ttl + skew):
            under_lifetime += 1
        if not (verdict == "ACCEPT" and case["atcVersion"] == "1.1"
                and "ML-DSA-65" not in case["suites"]):
            under_suites += 1
    return total, under_lifetime, under_suites


def profiles_line(text):
    """Return (line number, text) of the section 12 line opening **Profiles.**"""
    in_section = False
    for number, line in enumerate(text.splitlines(), 1):
        if line.startswith("## "):
            in_section = bool(re.match(r"##\s+12\.", line))
        elif in_section and line.startswith("**Profiles.**"):
            return number, line
    return None, ""


def stated_bound(text):
    """The lifetime bound core.md 1.3 step 2 states in seconds, or None."""
    for line in text.splitlines():
        if line.startswith("2. ") and "lifetime bound" in line:
            match = re.search(r"more than ([\d,]+) seconds", line)
            if match:
                return int(match.group(1).replace(",", ""))
    return None


def check(root):
    problems, notes = [], []
    path = root / PROFILES
    try:
        document = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, ValueError, RecursionError) as error:
        return [f"{PROFILES} [file] cannot be read as JSON: {error}"], notes
    try:
        core = (root / "core.md").read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as error:
        return [f"core.md [file] cannot be read: {error}"], notes

    profiles = document.get("profiles") if isinstance(document, dict) else None
    bounds = document.get("bounds") if isinstance(document, dict) else None
    if not isinstance(profiles, dict) or not isinstance(bounds, dict):
        return [f"{PROFILES} [file] is not an object with bounds and profiles"], notes
    ttl, skew = bounds.get("credentialTtlSeconds"), bounds.get("clockSkewSeconds")
    if (isinstance(ttl, bool) or isinstance(skew, bool) or not isinstance(ttl, int)
            or not isinstance(skew, int) or skew < 0):
        return [f"{PROFILES} [file] bounds does not give credentialTtlSeconds and "
                "clockSkewSeconds as integers"], notes
    if ttl != TTL_SECONDS:
        problems.append(f"{PROFILES} [bound] credentialTtlSeconds is {ttl}; the credential TTL "
                        f"of core.md 1.2 is seven days, {TTL_SECONDS} seconds")
    stated = stated_bound(core)
    if stated != ttl + skew:
        problems.append(f"{PROFILES} [bound] the bounds give a lifetime bound of {ttl + skew} "
                        f"seconds and core.md 1.3 step 2 states "
                        f"{'none' if stated is None else stated}")
    step_categories = document.get("stepCategories")
    if step_categories != {str(step): list(cats) for step, cats in STEP_CATEGORIES.items()}:
        problems.append(f"{PROFILES} [category] stepCategories is not the category of each step "
                        "that this check applies")

    historical, current = [], []
    for name, profile in profiles.items():
        status = profile.get("status") if isinstance(profile, dict) else None
        if status not in ("historical", "current") or not isinstance(profile.get("cases"), list):
            problems.append(f"{PROFILES}: {name} [shape] is not an object with a status of "
                            "historical or current and a list of cases")
            continue
        sound, seen = True, set()
        for index, case in enumerate(profile["cases"]):
            label = case.get("id") if isinstance(case, dict) and isinstance(case.get("id"), str) \
                else f"case {index + 1}"
            for wrong in case_shape(case, status == "current"):
                problems.append(f"{PROFILES}: {name}/{label} [shape] {wrong}")
                sound = False
            if label in seen:
                problems.append(f"{PROFILES}: {name}/{label} [shape] the id is used twice")
                sound = False
            seen.add(label)
        if sound:
            (historical if status == "historical" else current).append((name, profile))

    if problems:
        return problems, notes
    if not historical:
        problems.append(f"{PROFILES} [historical] no profile has status historical; the verdicts "
                        "the fixtures pin as shipped are kept under a name")
    if len(current) != 1:
        problems.append(f"{PROFILES} [current] {len(current)} profiles have status current; "
                        "exactly one is the answer key of this revision")
    for name, profile in current:
        check_current(name, profile, (ttl, skew), problems)
        check_carried(name, profile, historical, problems)
    for name, profile in historical:
        total, under_lifetime, under_suites = agreement(profile, ttl, skew)
        notes.append(f"{name} (historical): {total} cases; {under_lifetime}/{total} keep their "
                     f"pinned verdict under the lifetime bound alone, {under_suites}/{total} "
                     "under the required-suites rule alone")
    for name, profile in current:
        notes.append(f"{name} (current): {len(profile['cases'])} cases, each pinning the outcome "
                     "of core.md 1.3")

    number, line = profiles_line(core)
    if number is None:
        problems.append("core.md [unnamed] section 12 has no line opening with **Profiles.**")
    else:
        for needed in [PROFILES] + [name for name, _ in historical + current]:
            if f"`{needed}`" not in line:
                problems.append(f"core.md:{number} [unnamed] the Profiles paragraph does not "
                                f"name `{needed}`")
        for word in ("historical", "current"):
            if not re.search(rf"\b{word}\b", line):
                problems.append(f"core.md:{number} [unnamed] the Profiles paragraph does not say "
                                f"\"{word}\"")
    return problems, notes


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", type=pathlib.Path, default=ROOT,
                        help="tree whose core.md and profiles file are read")
    args = parser.parse_args(argv)
    if not args.root.is_dir():
        parser.error(f"--root {args.root} is not a directory")
    problems, notes = check(args.root)
    for note in notes:
        print(note)
    if problems:
        print("conformance profiles do not hold:\n")
        for problem in problems:
            print(f"  - {problem}")
        return 1
    print("conformance profiles: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
