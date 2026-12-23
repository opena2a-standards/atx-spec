#!/usr/bin/env bash
# Tests for scripts/check_conformance_profiles.py.
#
# The delivered tree is asserted to exit 0 and to report how far its historical
# profile sits from the lifetime bound and the required-suites rule. Every
# failing shape the check is supposed to catch is built in a scratch tree, from
# a profiles file of two cases and a core.md of four lines, and asserted to
# exit 1 naming the case and the rule. Every value is made up; no credential,
# key or live service is involved. Shell rather than pytest so it runs with
# nothing installed: bash and python3 are all this needs.
#
#   bash scripts/test_conformance_profiles.sh
#
# Output is TAP-ish: one line per leaf test. Exit 0 when every test passes.

set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
OUT="$TMP/out.txt"

COUNT=0
FAILED=0
N=0
ROOT_DIR=""

ok() {  # ok <leaf test name>
    COUNT=$((COUNT + 1))
    printf 'ok %d - %s\n' "$COUNT" "$1"
}

not_ok() {  # not_ok <leaf test name> <why>
    COUNT=$((COUNT + 1))
    FAILED=$((FAILED + 1))
    printf 'not ok %d - %s\n' "$COUNT" "$1"
    printf '  ---\n  reason: %s\n  ---\n' "$2"
}

run_check() {  # run_check <root>
    python3 -B "$REPO/scripts/check_conformance_profiles.py" --root "$1" > "$OUT" 2>&1
}

# The scratch tree. `old` is the historical profile: one case that pins ACCEPT
# on a credential issued in 2026 to expire in 2099. `new` is the current one:
# that case with an expiresAt seven days after its issuedAt. The Python given
# as $1 changes the tree before it is written; it sees doc (the profiles
# file), old and new (the two profiles), case (the one case of new), fresh()
# (a copy of that case under another id) and core (the lines of core.md).
cat > "$TMP/tree.py" <<'EOF'
import copy
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
BASE = {"id": "baseline-valid", "atcVersion": "1.0", "suites": ["Ed25519"],
        "issuedAt": "2026-12-21T00:00:00Z", "expiresAt": "2026-12-28T00:00:00Z",
        "clock": "2026-12-22T00:00:00Z", "expected": {"verifyResult": "ACCEPT"}}
case = copy.deepcopy(BASE)
old_case = dict(copy.deepcopy(BASE), issuedAt="2026-05-23T00:00:00Z",
                expiresAt="2099-12-31T23:59:59Z", clock="2026-05-24T00:00:00Z")
old = {"status": "historical", "cases": [old_case]}
new = {"status": "current", "notCarried": [], "cases": [case]}
doc = {
    "bounds": {"credentialTtlSeconds": 604800, "clockSkewSeconds": 60},
    "stepCategories": {"1": ["PARSE_ERROR", "UNSUPPORTED_VERSION"], "2": ["EXPIRED"],
                       "3": ["UNTRUSTED_ISSUER"], "4": ["SIGNATURE_INVALID"],
                       "5": ["SIGNATURE_INVALID"], "6": ["REVOKED"],
                       "7": ["INSUFFICIENT_SIGNER_AUTHORITIES"]},
    "profiles": {"old": old, "new": new},
}
core = [
    "### 1.3 Local verification algorithm",
    "",
    "2. Check the lifetime bound. A verifier MUST reject an ATX whose `expiresAt` lies "
    "more than 604,860 seconds after its `issuedAt`.",
    "",
    "## 12. Conformance",
    "",
    "**Profiles.** `schemas/conformance-profiles-v1.json` holds the historical profile, "
    "`old`, and the current profile, `new`.",
]
write_profiles = True


def fresh(case_id):
    made = copy.deepcopy(BASE)
    made["id"] = case_id
    new["cases"].append(made)
    return made


def reject(target, category):
    target["expected"] = {"verifyResult": "REJECT", "rejectCategory": category}


exec(sys.argv[2])
(root / "schemas").mkdir(parents=True, exist_ok=True)
(root / "core.md").write_text("\n".join(core) + "\n", encoding="utf-8")
if write_profiles:
    (root / "schemas" / "conformance-profiles-v1.json").write_text(
        doc if isinstance(doc, str) else json.dumps(doc, indent=2), encoding="utf-8")
EOF

tree() {  # tree <python that changes the scratch tree>; sets ROOT_DIR to a new tree
    N=$((N + 1))
    ROOT_DIR="$TMP/t$N"
    mkdir -p "$ROOT_DIR"
    python3 -B "$TMP/tree.py" "$ROOT_DIR" "$1" || printf 'tree.py failed for: %s\n' "$1" >&2
}

expect_fail() {  # expect_fail <leaf name> <rule> <text the report names> <python>
    local name="$1" rule="$2" text="$3" rc
    tree "$4"
    run_check "$ROOT_DIR"
    rc=$?
    if [ "$rc" -ne 1 ]; then
        not_ok "$name" "expected exit 1, got $rc: $(head -c 400 "$OUT" | tr '\n' ' ')"
        return
    fi
    if ! grep -F -- "[$rule]" "$OUT" | grep -qF -- "$text"; then
        not_ok "$name" "exit 1 but no [$rule] line names '$text': $(head -c 400 "$OUT" | tr '\n' ' ')"
        return
    fi
    ok "$name"
}

expect_pass() {  # expect_pass <leaf name> <python>
    local name="$1" rc
    tree "$2"
    run_check "$ROOT_DIR"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        ok "$name"
    else
        not_ok "$name" "expected exit 0, got $rc: $(head -c 400 "$OUT" | tr '\n' ' ')"
    fi
}

expect_line() {  # expect_line <leaf name> <text a line of the last report holds>
    if grep -qF -- "$2" "$OUT"; then
        ok "$1"
    else
        not_ok "$1" "'$2' not reported: $(head -c 400 "$OUT" | tr '\n' ' ')"
    fi
}

# --- the delivered tree -----------------------------------------------------

run_check "$REPO"
rc=$?
if [ "$rc" -eq 0 ]; then
    ok "the repository's own profiles pass"
else
    not_ok "the repository's own profiles pass" "expected exit 0, got $rc: $(head -c 400 "$OUT" | tr '\n' ' ')"
fi
expect_line "the historical profile keeps 45 of 58 verdicts under the lifetime bound alone" \
    "atx-2026-05 (historical): 58 cases; 45/58 keep their pinned verdict under the lifetime bound alone"
expect_line "the historical profile keeps 52 of 58 verdicts under the required-suites rule alone" \
    "52/58 under the required-suites rule alone"
expect_line "the current profile is reported as the answer key" "atx-2026-12 (current): 58 cases"

# The kept historical profile is what the fault was: taken as the current
# answer key, each of its 13 accepted cases conflicts with the lifetime bound.
cat > "$TMP/promote.py" <<'EOF'
import json
import pathlib
import sys

source, target = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
doc = json.loads((source / "schemas" / "conformance-profiles-v1.json").read_text(encoding="utf-8"))
del doc["profiles"]["atx-2026-12"]
doc["profiles"]["atx-2026-05"]["status"] = "current"
(target / "schemas").mkdir(parents=True)
(target / "schemas" / "conformance-profiles-v1.json").write_text(json.dumps(doc), encoding="utf-8")
(target / "core.md").write_text((source / "core.md").read_text(encoding="utf-8"), encoding="utf-8")
EOF
mkdir -p "$TMP/promoted"
python3 -B "$TMP/promote.py" "$REPO" "$TMP/promoted"
run_check "$TMP/promoted"
rc=$?
lifetime_lines="$(grep -cF -- '[lifetime] pins ACCEPT but core.md 1.3 gives REJECT EXPIRED' "$OUT")"
if [ "$rc" -eq 1 ] && [ "$lifetime_lines" -eq 13 ]; then
    ok "the historical profile taken as current fails [lifetime] on its 13 accepted cases"
else
    not_ok "the historical profile taken as current fails [lifetime] on its 13 accepted cases" \
        "exit $rc with $lifetime_lines such lines: $(head -c 400 "$OUT" | tr '\n' ' ')"
fi
expect_line "the historical profile taken as current fails [category] on REVOCATION_UNKNOWN" \
    "atx-2026-05/v1_1-crl-required-none-held-hybrid [category] pins REVOCATION_UNKNOWN"

# --- the scratch tree as built ------------------------------------------------

expect_pass "a current case with a seven-day lifetime that pins ACCEPT passes" "pass"

# --- lifetime -----------------------------------------------------------------

expect_fail "a current case that expires in 2099 and pins ACCEPT fails" lifetime "new/baseline-valid" \
    "case['expiresAt'] = '2099-12-31T23:59:59Z'"
expect_fail "a lifetime of 604,861 seconds that pins ACCEPT fails" lifetime "604861 seconds" \
    "case['expiresAt'] = '2026-12-28T00:01:01Z'"
expect_pass "a lifetime of 604,860 seconds that pins ACCEPT passes" \
    "case['expiresAt'] = '2026-12-28T00:01:00Z'"
expect_pass "a lifetime of 604,861 seconds that pins REJECT EXPIRED passes" \
    "case['expiresAt'] = '2026-12-28T00:01:01Z'; reject(case, 'EXPIRED')"
expect_fail "a 2099 expiry that pins the signature failure of a later step fails" lifetime \
    "pins REJECT SIGNATURE_INVALID but core.md 1.3 gives REJECT EXPIRED" \
    "case['expiresAt'] = '2099-12-31T23:59:59Z'; case['fault'] = {'step': 4, 'category': 'SIGNATURE_INVALID'}; reject(case, 'SIGNATURE_INVALID')"
expect_pass "a 2099 expiry that pins the parse error of step 1 passes" \
    "case['expiresAt'] = '2099-12-31T23:59:59Z'; case['fault'] = {'step': 1, 'category': 'PARSE_ERROR'}; reject(case, 'PARSE_ERROR')"

# --- window -------------------------------------------------------------------

expect_fail "a clock 61 seconds past expiresAt that pins ACCEPT fails" window "new/baseline-valid" \
    "case['expiresAt'] = '2026-12-21T23:58:59Z'"
expect_pass "a clock 60 seconds past expiresAt that pins ACCEPT passes" \
    "case['expiresAt'] = '2026-12-21T23:59:00Z'"
expect_pass "a clock 61 seconds past expiresAt that pins REJECT EXPIRED passes" \
    "case['expiresAt'] = '2026-12-21T23:58:59Z'; reject(case, 'EXPIRED')"
expect_fail "a clock eight days after issuedAt under a lifetime at the bound fails" window "new/baseline-valid" \
    "case['expiresAt'] = '2026-12-28T00:01:00Z'; case['clock'] = '2026-12-28T00:01:01Z'"
expect_fail "an issuedAt 61 seconds after the clock fails" window "names no category" \
    "case['clock'] = '2026-12-20T23:58:59Z'; reject(case, 'EXPIRED')"

# --- suites -------------------------------------------------------------------

expect_fail "an atcVersion 1.1 case with no ML-DSA-65 entry that pins ACCEPT fails" suites "required-suites rule" \
    "case['atcVersion'] = '1.1'"
expect_pass "an atcVersion 1.1 case with no ML-DSA-65 entry that pins SIGNATURE_INVALID passes" \
    "case['atcVersion'] = '1.1'; reject(case, 'SIGNATURE_INVALID')"
expect_pass "an atcVersion 1.1 case with both suites that pins ACCEPT passes" \
    "case['atcVersion'] = '1.1'; case['suites'] = ['Ed25519', 'ML-DSA-65']"
expect_fail "an atcVersion 1.1 case with no ML-DSA-65 entry that pins the step 7 rejection fails" suites \
    "pins REJECT INSUFFICIENT_SIGNER_AUTHORITIES but core.md 1.3 gives REJECT SIGNATURE_INVALID" \
    "case['atcVersion'] = '1.1'; case['fault'] = {'step': 7, 'category': 'INSUFFICIENT_SIGNER_AUTHORITIES'}; reject(case, 'INSUFFICIENT_SIGNER_AUTHORITIES')"
expect_pass "that case with an ML-DSA-65 entry passes" \
    "case['atcVersion'] = '1.1'; case['suites'] = ['Ed25519', 'ML-DSA-65']; case['fault'] = {'step': 7, 'category': 'INSUFFICIENT_SIGNER_AUTHORITIES'}; reject(case, 'INSUFFICIENT_SIGNER_AUTHORITIES')"
expect_fail "a case with an ML-DSA-65 entry and no Ed25519 entry that pins ACCEPT fails" suites "step 4" \
    "case['suites'] = ['ML-DSA-65']"
expect_pass "an atcVersion 1.0 case with one Ed25519 entry passes beside one that rejects" \
    "reject(fresh('v1_1-ed25519-only'), 'SIGNATURE_INVALID'); new['cases'][1]['atcVersion'] = '1.1'"

# --- fault, accept and category -------------------------------------------------

expect_fail "a case that names a fault and pins ACCEPT fails" fault "new/baseline-valid" \
    "case['fault'] = {'step': 6, 'category': 'REVOKED'}"
expect_pass "a case that names a step 6 fault and pins REVOKED passes" \
    "case['fault'] = {'step': 6, 'category': 'REVOKED'}; reject(case, 'REVOKED')"
expect_fail "a case that names a step 3 fault and pins another category fails" fault \
    "pins REJECT REVOKED but core.md 1.3 gives REJECT UNTRUSTED_ISSUER" \
    "case['fault'] = {'step': 3, 'category': 'UNTRUSTED_ISSUER'}; reject(case, 'REVOKED')"
expect_fail "a case nothing rejects that pins REJECT fails" accept "new/baseline-valid" \
    "reject(case, 'SIGNATURE_INVALID')"
expect_fail "a case that pins REVOCATION_UNKNOWN fails" category "pins REVOCATION_UNKNOWN, which no step" \
    "reject(case, 'REVOCATION_UNKNOWN')"
expect_fail "a fault of REVOCATION_UNKNOWN at step 6 fails" category "which yields REVOKED" \
    "case['fault'] = {'step': 6, 'category': 'REVOCATION_UNKNOWN'}; reject(case, 'REVOCATION_UNKNOWN')"
expect_fail "a fault of EXPIRED at step 5 fails" category "names EXPIRED at step 5" \
    "case['fault'] = {'step': 5, 'category': 'EXPIRED'}; reject(case, 'EXPIRED')"
expect_fail "a fault at step 8 fails" category "names step 8" \
    "case['fault'] = {'step': 8, 'category': 'REVOKED'}; reject(case, 'REVOKED')"
expect_fail "a stepCategories table that adds REVOCATION_UNKNOWN fails" category "stepCategories" \
    "doc['stepCategories']['6'].append('REVOCATION_UNKNOWN')"

# --- historical, current and carried --------------------------------------------

expect_fail "a file with no historical profile fails" historical "no profile has status historical" \
    "del doc['profiles']['old']; core[-1] = core[-1].replace('\`old\`', 'none')"
expect_fail "a file with no current profile fails" current "0 profiles have status current" \
    "del doc['profiles']['new']"
expect_fail "a file with two current profiles fails" current "2 profiles have status current" \
    "doc['profiles']['newer'] = copy.deepcopy(new)"
expect_fail "a historical case the current profile drops without a reason fails" carried "new/baseline-valid" \
    "case['id'] = 'renamed'"
expect_pass "a historical case named in notCarried with a reason passes" \
    "case['id'] = 'renamed'; new['notCarried'] = [{'id': 'baseline-valid', 'reason': 'made up'}]"
expect_fail "a notCarried entry with no reason fails" carried "an id and a reason" \
    "case['id'] = 'renamed'; new['notCarried'] = [{'id': 'baseline-valid', 'reason': ' '}]"
expect_fail "a case both carried and named in notCarried fails" carried "is named in its notCarried list" \
    "new['notCarried'] = [{'id': 'baseline-valid', 'reason': 'made up'}]"
expect_fail "a notCarried entry that names no historical case fails" carried "new/unknown-case" \
    "new['notCarried'] = [{'id': 'unknown-case', 'reason': 'made up'}]"
expect_pass "a historical profile that pins ACCEPT on a 2099 expiry is not held to the steps" \
    "old['cases'].append(dict(old['cases'][0], id='second', atcVersion='1.1')); fresh('second')"

# --- unnamed and bound ------------------------------------------------------------

expect_fail "a Profiles paragraph that does not name the current profile fails" unnamed '`new`' \
    "core[-1] = core[-1].replace('\`new\`', 'new')"
expect_fail "a Profiles paragraph that does not name the historical profile fails" unnamed '`old`' \
    "core[-1] = core[-1].replace('\`old\`', 'the old one')"
expect_fail "a Profiles paragraph that does not name the file fails" unnamed 'schemas/conformance-profiles-v1.json' \
    "core[-1] = core[-1].replace('schemas/', '')"
expect_fail "a Profiles paragraph that does not say historical fails" unnamed '"historical"' \
    "core[-1] = core[-1].replace('historical', 'earlier')"
expect_fail "a core.md with no Profiles paragraph fails" unnamed "no line opening with" \
    "core.pop()"
expect_fail "a Profiles paragraph outside section 12 fails" unnamed "no line opening with" \
    "core[4] = '## 11. Architectural commitments'"
expect_fail "a skew bound core.md step 2 does not state fails" bound "604920" \
    "doc['bounds']['clockSkewSeconds'] = 120"
expect_fail "a credential TTL other than seven days fails" bound "credentialTtlSeconds is 604740" \
    "doc['bounds'] = {'credentialTtlSeconds': 604740, 'clockSkewSeconds': 120}"

# --- file and shape ---------------------------------------------------------------

expect_fail "a tree with no profiles file fails" file "cannot be read as JSON" \
    "write_profiles = False"
expect_fail "a profiles file that is not JSON fails" file "cannot be read as JSON" \
    "doc = '{\"profiles\": '"
expect_fail "a profiles file with no bounds fails" file "bounds and profiles" \
    "del doc['bounds']"
expect_fail "a case with no expiresAt fails" shape "expiresAt is not a timestamp" \
    "del case['expiresAt']"
expect_fail "a case with a date that does not exist fails" shape "issuedAt is not a timestamp" \
    "case['issuedAt'] = '2026-02-30T00:00:00Z'"
expect_fail "a case that pins REJECT with no category fails" shape "pins REJECT with no rejectCategory" \
    "case['expected'] = {'verifyResult': 'REJECT'}"
expect_fail "a case with a suite this check does not know fails" shape "suites is not a list" \
    "case['suites'] = ['Ed25519', 'RSA']"
expect_fail "an id used twice fails" shape "the id is used twice" \
    "fresh('baseline-valid')"
expect_fail "a profile with a status of neither kind fails" shape "status of historical or current" \
    "old['status'] = 'legacy'"

# --- usage ------------------------------------------------------------------------

python3 -B "$REPO/scripts/check_conformance_profiles.py" --root "$TMP/does-not-exist" > "$OUT" 2>&1
rc=$?
if [ "$rc" -eq 2 ]; then
    ok "a --root that is not a directory exits 2"
else
    not_ok "a --root that is not a directory exits 2" "got $rc"
fi

echo
echo "summary: $((COUNT - FAILED)) pass, $FAILED fail ($COUNT tests)"
[ "$FAILED" -eq 0 ]
