#!/usr/bin/env bash
# Tests for scripts/check_pointers.py.
#
# Every failing shape the check is supposed to catch is built here in a scratch
# tree and asserted to exit 1 naming the file, the line and the rule; the
# delivered tree itself is asserted to exit 0. Shell rather than pytest so it
# runs with nothing installed: bash and python3 are all this needs.
#
#   bash scripts/test_pointers.sh
#
# Output is TAP-ish: one line per leaf test. Exit 0 when every test passes.

set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ATP='ATP-SPEC v1.0.0-rc1 §8.1'
SCHEMA='https://specs.opena2a.org/schemas/atp/revocation-list-v1.schema.json'
HMA_README='https://github.com/opena2a-org/hackmyagent/blob/main/README.md'
AIP_SPEC='https://github.com/opena2a-standards/agent-identity-protocol/blob/main/AIP-SPEC.md'
HMA_ROW="Its static, semantic and adversarial checks gate trust level; the [HackMyAgent README]($HMA_README) states how many of each it ships."
AIM_ROW="It computes the trust score specified in [AIP §6.1]($AIP_SPEC), a multi-factor algorithm, which feeds into ATX trust score."
BROKER='AAP broker profile §6.8'
BROKER_PROFILE='https://github.com/opena2a-standards/agent-authorization-protocol/blob/main/AAP-BROKER-PROFILE.md'
BROKER_LINK="[$BROKER]($BROKER_PROFILE#68-presentation-binding)"
STOLEN="**Stolen credentials replay (T-5004 Credential Reuse).** Deployments where impersonation matters MUST pair ATX presentation with proof of the presenter's identity, in the form $BROKER_LINK defines: a signature under the agent's AIP identity key on a network binding, and the OS peer credentials of the presenting process on a local socket."
BEARER="Presenting it proves what was attested about the agent build, not that the presenter is that agent, so a deployment pairs ATX presentation with proof of the presenter's identity, as $BROKER_LINK defines it: over a network, a proof-of-possession channel such as the AIP challenge; on a local socket, the OS peer credentials of the presenting process."
SUITES="A \`1.1\` credential that declares no ML-DSA-65 entry is a signature failure (\`SIGNATURE_INVALID\`), whether or not the entries it declares verify. The rule comes from §1.1, which requires an ML-DSA-65 signature, and from the sentence of §13 that rejects a \`1.1\` credential declaring none. It is not a requirement of the family signature gate (AAP §9.4), so a verifier checks it in addition to the gate."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
OUT="$TMP/out.txt"

COUNT=0
FAILED=0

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
    python3 -B "$REPO/scripts/check_pointers.py" --root "$1" > "$OUT" 2>&1
}

run_check_within() {  # run_check_within <seconds> <root>: exit 124 when it takes longer
    python3 -B - "$1" "$REPO/scripts/check_pointers.py" "$2" > "$OUT" 2>&1 <<'PYEOF'
import subprocess, sys
limit, script, root = float(sys.argv[1]), sys.argv[2], sys.argv[3]
try:
    sys.exit(subprocess.run([sys.executable, "-B", script, "--root", root], timeout=limit).returncode)
except subprocess.TimeoutExpired:
    print(f"still running after {limit:g} s")
    sys.exit(124)
PYEOF
}

new_tree() {  # new_tree <name> -> path to an empty scratch tree
    mkdir -p "$TMP/$1"
    printf '%s' "$TMP/$1"
}

expect_fail() {  # expect_fail <leaf name> <root> <rule> <where>
    local name="$1" root="$2" rule="$3" where="$4" rc
    run_check "$root"
    rc=$?
    if [ "$rc" -ne 1 ]; then
        not_ok "$name" "expected exit 1, got $rc: $(head -c 400 "$OUT" | tr '\n' ' ')"
        return
    fi
    if ! grep -qF -- "$where [$rule]" "$OUT"; then
        not_ok "$name" "exit 1 but '$where [$rule]' not reported: $(head -c 400 "$OUT" | tr '\n' ' ')"
        return
    fi
    ok "$name"
}

expect_pass() {  # expect_pass <leaf name> <root>
    local name="$1" root="$2" rc
    run_check "$root"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        ok "$name"
    else
        not_ok "$name" "expected exit 0, got $rc: $(head -c 400 "$OUT" | tr '\n' ' ')"
    fi
}

# write_core <root> <item 5 references> <section 3.3 references>
#            [<section 1.5 text>] [<section 10 authorization bullet text>]
#            [<section 8 HackMyAgent row text>] [<section 8 AIM row text>]
#            [<section 8 Build plugin row text>]
# Sections 1.5, 10, 8 and 3.1 follow section 4 so the line numbers above them
# stay put; the check finds a section by its opening line, wherever it sits. In
# the section 8 table the HackMyAgent row is line 36 and the AIM row line 38.
# Section 3.1 item 8, on line 44, and section 4.2 item 4, on line 49, cite the
# threshold step; a test that needs one bare rewrites that line. The section 1.3
# step 5 threshold bullet, on line 55, cites section 1.3b, whose heading is line
# 58 and whose paragraph, line 60, names the terms it defines; a test that needs
# either without them rewrites that line. The section 12 Coverage paragraph, line
# 62, names the fixture that pins the threshold; it has no heading of its own, so
# a section a test appends is still the next one after section 1.3b. A test that
# needs the paragraph without the fixture rewrites that line. The section 13
# stolen credentials paragraph, line 64, cites AAP broker profile section 6.8
# and names both presentation binding forms; it has no heading either, and a
# test that needs it without them rewrites that line. The section 1.3 step 5
# required-suites bullet, line 67, follows that paragraph under a step 5 item of
# its own, line 66, with no heading, so the line numbers above it stay put: it
# cites sections 1.1 and 13 and says its rule is not the family signature
# gate's. The bullet after it, line 68, cites both sections and states a
# rejection under the gate, so a required-suites bullet that leaves a citation
# out, or a section that runs on into the next bullet, fails on its own; a test
# that needs another required-suites bullet rewrites line 67 with write_suites.
# A tree with no README.md, docs/conformance.md, docs/use-cases.md or
# sovereign-federation.md also gets the default one from write_readme,
# write_conformance, write_use_cases or write_sovereign.
write_core() {
    local purpose="${4-Neither is permission: that is a broker policy decision under AAP.}"
    local authz="${5-AAP is the authorization layer. ATX presents the credential.}"
    local hma="${6-$HMA_ROW}"
    local aim="${7-$AIM_ROW}"
    local build="${8-Translates every CI build into a build attestation and ATX request.}"
    cat > "$1/core.md" <<EOF
## 2. The Agent Trust Protocol (ATP)

4. **The federation protocol.** How nodes propagate revocations.
5. **The revocation list format.** $2

Text after the list.

## 3. The five planes

### 3.3 Revocation flow

Revocation speed is the measure.

$3

1. Revocation trigger fires.

## 4. Developer reported trust

$ATP and $SCHEMA, cited outside both sections.

### 1.5 Declared purpose (optional)

$purpose

## 10. What ATX is not

* **ATX is not an identity system.** AIM is.
* **ATX is not a runtime authorization system.** $authz
* **ATX is not a centralized database.** AAP is named in this bullet, not the one above.

## 8. Product integration map

| Product | Role | What it contributes |
|---|---|---|
| HackMyAgent | The scanner at issuance | $hma |
| Build plugin | The CA interface | $build |
| AIM | Identity issuance and runtime enforcement | $aim |
| CryptoServe | PQC hygiene at issuance | ML-DSA-65 signature on every ATX. OASB levels L1, L2, L3. |

### 3.1 Issuance flow

7. Issuing node verifies attestation signature.
8. Issuing node constructs ATX. Requests threshold cosignatures from 2 of 3 key holders; a verifier rejects fewer (§1.3 step 5).
9. Issuing node returns signed ATX.

### 4.2 The build plugin as trust anchor

4. **ATX issuance request.** Issuing node issues the ATX, signs with threshold keys (§1.3 step 5 says when a verifier checks their threshold), logs issuance.
5. **After issuance.** The threshold is checked in §1.3 step 5, cited outside item 4.

### 1.3 Local verification algorithm

5. Verify every remaining declared signature.
   - Threshold key sets. The member keys and the threshold m are the ones the authority's DID document declares in its \`thresholdKeySets\` member (§1.3b).
6. Check agentDid. The declaration is defined in §1.3b, cited outside the bullet.

### 1.3b Threshold key set declaration

An authority's DID document declares its threshold key sets in a \`thresholdKeySets\` member. Each set lists its member keys in \`members\` and its threshold m in \`threshold\`.

**Coverage.** The \`threshold-1of3-cosignature\` fixture pins the rejection of a credential carrying fewer signatures than the threshold of §1.3 step 5.

$STOLEN

5. Verify every remaining declared signature under the family signature gate.
   - Required suites under \`atcVersion\` 1.1. $SUITES
   - Declared entries. An ML-DSA-65 entry that does not verify is rejected under the family signature gate (AAP §9.4); §1.1 and §13 are cited in this bullet, not in the one above.
EOF
    [ -e "$1/README.md" ] || write_readme "$1"
    [ -e "$1/docs/conformance.md" ] || write_conformance "$1"
    [ -e "$1/docs/use-cases.md" ] || write_use_cases "$1"
    [ -e "$1/sovereign-federation.md" ] || write_sovereign "$1"
}

# write_sovereign <root> [<text after the threshold paragraph's first sentence>]
#                 [<section 2.2 HSM item>]
# Section 2.4 cites the threshold step and the declaration's section outside the
# paragraph, so a paragraph that leaves either out fails on its own. Section 2.2
# follows it, so the paragraph stays on line 5; its HSM item is line 13, and the
# item after it cites the step, so an HSM item that leaves it out fails on its
# own.
SOVEREIGN_REST="Its DID document declares the key set and its threshold (core.md §1.3b), and a verifier rejects a credential that carries too few of its signatures (core.md §1.3 step 5)."
write_sovereign() {
    local rest="${2-$SOVEREIGN_REST}"
    local hsm="${3-* 3 HSMs (2 of 3 threshold signing; core.md §1.3 step 5 says when a verifier checks the threshold)}"
    cat > "$1/sovereign-federation.md" <<EOF
# ATX sovereign federation

### 2.3 Key custody

Threshold signing means that no single HSM holds the full signing capability. $rest

### 2.4 Identity binding to the sovereign

The threshold is checked in core.md §1.3 step 5 and declared as core.md §1.3b defines, cited outside the paragraph.

### 2.2 Minimum viable sovereign deployment

$hsm
* 2 active issuing nodes; core.md §1.3 step 5 is cited in this item, not the one above.
EOF
}

# write_readme <root> [<use case 3 "where it stops" text>]
# Use case 1's bearer artifact paragraph, line 7, cites AAP broker profile
# section 6.8, so AAP is named there, before use case 3. A test that needs the
# paragraph without the citation or a binding form rewrites that line.
write_readme() {
    local stops="${2-They are not permission. That is a broker policy decision under AAP.}"
    cat > "$1/README.md" <<EOF
# atx-spec

## Use cases

### A stranger's agent calls you and you cannot phone home on every request

$BEARER

### An auditor asks what each agent was allowed to attempt, and what scanned it

Where it stops today: $stops

## Contributing

AAP is named here too, after use case 3.
EOF
}

# write_conformance <root> [<threshold fixture text>]
# The fixture paragraph is line 3; the next paragraph cites the threshold step
# outside it, so a paragraph that leaves it out fails on its own.
write_conformance() {
    local fixture="${2-three verifying signatures from a threshold key set held by one authority, which pin that each signature verifies and not the threshold of core.md §1.3 step 5.}"
    mkdir -p "$1/docs"
    cat > "$1/docs/conformance.md" <<EOF
# Conformance

Byte-stable conformance fixtures live in atx-conformance: $fixture

Conformance targets are defined in core.md §12, which cites §1.3 step 5 too.
EOF
}

# write_use_cases <root> [<text after the bearer artifact paragraph's first sentence>]
# The paragraph is line 5; the next paragraph names both binding forms and cites
# AAP broker profile section 6.8 outside it, so a paragraph that leaves out
# either fails on its own.
write_use_cases() {
    local rest="${2-$BEARER}"
    mkdir -p "$1/docs"
    cat > "$1/docs/use-cases.md" <<EOF
# Use cases

### A stranger's agent calls you and you cannot phone home on every request

Where it stops today: an ATX is a bearer artifact. $rest

The AIP challenge and the OS peer credentials of $BROKER_LINK are named in this paragraph, not in the one above.
EOF
}

# write_suites <root> <text>
# Rewrites the section 1.3 step 5 required-suites bullet of core.md, line 67,
# to its title followed by <text>. The text passes through the environment, so
# it may hold a line break, a backtick or a "&" verbatim.
write_suites() {
    SUITES_TEXT="$2" awk '/^   - Required suites under /{print "   - Required suites under `atcVersion` 1.1. " ENVIRON["SUITES_TEXT"]; next} {print}' \
        "$1/core.md" > "$1/core.tmp" && mv "$1/core.tmp" "$1/core.md"
}

# --- the delivered tree -----------------------------------------------------

expect_pass "the repository's own core.md, README.md, docs/conformance.md, docs/use-cases.md and sovereign-federation.md pass" "$REPO"

# --- pointer ----------------------------------------------------------------

T="$(new_tree both)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
expect_pass "both sections citing both references pass" "$T"

T="$(new_tree section-3-3-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "No pointer here."
expect_fail "section 3.3 without the pointer fails, even when a later section has it" \
    "$T" pointer "core.md:10"

T="$(new_tree section-3-3-no-schema)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP."
expect_fail "section 3.3 naming the section but not the schema fails" \
    "$T" pointer "core.md:10"

T="$(new_tree item-5-no-schema)"
write_core "$T" "Specified in $ATP." "Wire format: $ATP; schema \`$SCHEMA\`."
expect_fail "item 5 naming the section but not the schema fails, even when a later section has it" \
    "$T" pointer "core.md:4"

T="$(new_tree wrapped)"
write_core "$T" "Specified in ATP-SPEC
   v1.0.0-rc1 §8.1, schema \`$SCHEMA\`." "Wire format: ATP-SPEC v1.0.0-rc1
§8.1; schema \`$SCHEMA\`."
expect_pass "a reference may wrap across a soft line break" "$T"

# --- authorization layer ----------------------------------------------------

T="$(new_tree authz-other-layer)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`." \
    "Neither is permission: that is a broker policy decision under AAP." \
    "ARC is. ATX presents the credential. ARC enforces the policy."
expect_fail "a section 10 authorization bullet naming another layer fails, even when the next bullet names AAP" \
    "$T" pointer "core.md:29"

T="$(new_tree purpose-no-layer)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`." \
    "Capability scope answers \"is this action permitted?\"."
expect_fail "section 1.5 not naming AAP fails, even when section 10 does" \
    "$T" pointer "core.md:22"

T="$(new_tree purpose-permitted)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`." \
    "Neither is permission: that is a broker policy decision under AAP. An observer asks \"does this permitted action serve the declared objective?\"."
expect_fail "section 1.5 calling an action permitted in a sentence that does not name AAP fails, even when it names AAP elsewhere" \
    "$T" permission "core.md:22"

T="$(new_tree purpose-permitted-by-aap)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`." \
    "Neither is permission: whether an action is permitted is a broker policy decision under AAP."
expect_pass "section 1.5 calling an action permitted in the sentence that names AAP passes" "$T"

T="$(new_tree readme-no-layer)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_readme "$T" "They are not permission."
expect_fail "README use case 3 not naming AAP fails, even when the sections around it do" \
    "$T" pointer "README.md:9"

T="$(new_tree no-readme)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
rm "$T/README.md"
expect_fail "a tree with no README.md fails instead of passing vacuously" \
    "$T" pointer "README.md"

# --- forge lab --------------------------------------------------------------

# lab_tree <name> <text> -> a passing tree whose README.md gains <text> as a
# paragraph on line 17, after the default README's 15 lines and a blank one.
lab_tree() {
    local t
    t="$(new_tree "$1")"
    write_core "$t" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
    printf '\n%s\n' "$2" >> "$t/README.md"
    printf '%s' "$t"
}

LAB='[forge lab](https://specs.opena2a.org/lab/forge)'

T="$(lab_tree lab-same-checks "Why you can check this yourself: the $LAB runs the same checks in a browser.")"
expect_fail "a sentence saying the forge lab runs the same checks fails" "$T" lab "README.md:17"

T="$(lab_tree lab-url-only "Or try to forge one in your browser at [specs.opena2a.org/lab/forge](https://specs.opena2a.org/lab/forge).")"
expect_fail "a sentence naming the lab only by its URL fails" "$T" lab "README.md:17"

T="$(lab_tree lab-name-only "What you can do today: the forge lab lets you present a credential past its lifetime.")"
expect_fail "a sentence naming the lab only by name fails" "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-next-sentence "The $LAB runs the same checks in a browser. What it signs is not an ATX credential.")"
expect_fail "the caveat in the next sentence does not count" "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-words-only "The forge lab runs the conformance checks and rejects anything that is not an ATX credential.")"
expect_fail "the caveat words describing what the lab rejects, not what it signs, fail" \
    "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-other-signer "The forge lab checks what you signed and rejects anything that is not an ATX credential.")"
expect_fail "the caveat words after something other than the lab signs fail" \
    "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-sign-noun "The forge lab, a sign of progress, rejects anything that is not an ATX credential.")"
expect_fail "the caveat words after 'sign' used as a noun fail" "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-after-other-verb "The forge lab signs real ATX credentials and rejects anything that is not an ATX credential.")"
expect_fail "the caveat words after the lab signs something and then rejects something else fail" \
    "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-after-clause "The $LAB signs real credentials; it rejects anything that is not an ATX credential.")"
expect_fail "the caveat words in a later clause about what the lab rejects fail" "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-after-then "The forge lab signs real credentials, then rejects anything that is not an ATX credential.")"
expect_fail "the caveat words after 'then' and another verb fail" "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-after-ing "The forge lab signs real credentials, rejecting anything that is not an ATX credential.")"
expect_fail "the caveat words after an -ing verb fail" "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-longer-noun "The forge lab signs a simplified object, not an ATX credential issuer.")"
expect_fail "the caveat words opening a longer noun phrase fail" "$T" lab "README.md:17"

T="$(lab_tree lab-caveat-what-signs "What the forge lab signs is not an ATX credential.")"
expect_pass "a sentence saying what the lab signs is not an ATX credential passes" "$T"

T="$(lab_tree lab-caveat-something "The forge lab signs something that is not an ATX credential.")"
expect_pass "a caveat after 'something that is' passes" "$T"

T="$(lab_tree lab-caveat "The $LAB signs a simplified object, not an ATX credential, so its verdicts are not conformance results.")"
expect_pass "a sentence naming the lab with the caveat passes" "$T"

T="$(lab_tree lab-caveat-past "The forge lab signed a simplified object, not an ATX credential.")"
expect_pass "a caveat after what the lab signed passes" "$T"

T="$(lab_tree lab-caveat-url-subject "The lab at [specs.opena2a.org/lab/forge](https://specs.opena2a.org/lab/forge) signs a simplified object, not an ATX credential.")"
expect_pass "a caveat after what a link to the lab by its URL signs passes" "$T"

T="$(lab_tree lab-caveat-relative "The forge lab lets you expire a simplified object it signs, which is not an ATX credential.")"
expect_pass "a caveat in a relative clause after what the lab signs passes" "$T"

T="$(lab_tree lab-caveat-wrapped "The $LAB signs a simplified object, not an
ATX credential.")"
expect_pass "the caveat may wrap across a soft line break" "$T"

T="$(lab_tree lab-wrapped-line "Conformance results come from the suite.
The $LAB runs the same checks in a browser.")"
expect_fail "a mention on a continuation line reports that line" "$T" lab "README.md:18"

T="$(lab_tree lab-other-file "No mention here.")"
mkdir -p "$T/docs"
printf '# Labs\n\nThe forge lab verifies credentials in a browser.\n' > "$T/docs/labs.md"
expect_fail "a mention in any other Markdown file fails" "$T" lab "docs/labs.md:3"

T="$(lab_tree lab-history "No mention here.")"
printf '# Changelog\n\nThe forge lab ran the same checks in a browser.\n' > "$T/CHANGELOG.md"
mkdir -p "$T/errata"
printf 'The forge lab ran the same checks in a browser.\n' > "$T/errata/ATX-E-0001.md"
expect_pass "CHANGELOG.md and errata/ record history and are not checked" "$T"

T="$(lab_tree lab-hidden-dir "No mention here.")"
mkdir -p "$T/.suite"
printf 'The forge lab runs the same checks in a browser.\n' > "$T/.suite/README.md"
expect_pass "hidden directories such as a CI checkout of the suite are not checked" "$T"

T="$(lab_tree lab-not-utf8 "No mention here.")"
printf 'The forge lab \377 runs the same checks.\n' > "$T/notes.md"
expect_fail "a Markdown file that is not UTF-8 fails" "$T" lab "notes.md"

# Each failure's line was found by counting newlines from the start of its
# block, which took time quadratic in the number of failures in one block.
T="$(lab_tree lab-many-failures "No mention here.")"
python3 -B - "$T/README.md" <<'PYEOF'
import sys
with open(sys.argv[1], "a", encoding="utf-8") as f:
    f.write("\n" + "The forge lab runs.\n" * 120000)
PYEOF
run_check_within 10 "$T"
rc=$?
if [ "$rc" -eq 1 ] && grep -qF "README.md:120018 [lab]" "$OUT"; then
    ok "a 2.4 MB paragraph of 120,000 failing lab sentences is checked in time, the last on its own line"
else
    not_ok "a 2.4 MB paragraph of 120,000 failing lab sentences is checked in time, the last on its own line" \
        "expected exit 1 within 10 s reporting README.md:120018, got $rc: $(head -c 400 "$OUT" | tr '\n' ' ')"
fi

# --- figure -----------------------------------------------------------------

ITEM5="Specified in $ATP, schema \`$SCHEMA\`."
S33="Wire format: $ATP; schema \`$SCHEMA\`."
PURPOSE="Neither is permission: that is a broker policy decision under AAP."
AUTHZ="AAP is the authorization layer. ATX presents the credential."

T="$(new_tree hma-stale-count)"
write_core "$T" "$ITEM5" "$S33" "$PURPOSE" "$AUTHZ" \
    "209 static plus 29 semantic plus 164 adversarial checks gate trust level; see the [HackMyAgent README]($HMA_README)."
expect_fail "a HackMyAgent row restating a check count fails, even beside the README link" \
    "$T" figure "core.md:36"

T="$(new_tree hma-current-count)"
write_core "$T" "$ITEM5" "$S33" "$PURPOSE" "$AUTHZ" \
    "Its 317 static checks gate trust level; see the [HackMyAgent README]($HMA_README)."
expect_fail "a HackMyAgent row restating the count its README states today still fails" \
    "$T" figure "core.md:36"

T="$(new_tree hma-no-link)"
write_core "$T" "$ITEM5" "$S33" "$PURPOSE" "$AUTHZ" \
    "Its checks gate trust level." "$AIM_ROW" \
    "Translates every CI build into a request; the [HackMyAgent README]($HMA_README) is linked in this row."
expect_fail "a HackMyAgent row without the README link fails, even when the next table row has it" \
    "$T" pointer "core.md:36"

T="$(new_tree aim-stale-count)"
write_core "$T" "$ITEM5" "$S33" "$PURPOSE" "$AUTHZ" "$HMA_ROW" \
    "8 factor trust feeds into ATX trust score, per [AIP §6.1]($AIP_SPEC)."
expect_fail "an AIM row restating a factor count fails, even beside the AIP §6.1 link" \
    "$T" figure "core.md:38"

T="$(new_tree aim-hyphenated-count)"
write_core "$T" "$ITEM5" "$S33" "$PURPOSE" "$AUTHZ" "$HMA_ROW" \
    "The 9-factor trust score of [AIP §6.1]($AIP_SPEC) feeds into ATX trust score."
expect_fail "an AIM row restating a hyphenated factor count fails" \
    "$T" figure "core.md:38"

T="$(new_tree aim-no-section)"
write_core "$T" "$ITEM5" "$S33" "$PURPOSE" "$AUTHZ" "$HMA_ROW" \
    "Its trust score, specified in [AIP]($AIP_SPEC), feeds into ATX trust score."
expect_fail "an AIM row linking AIP without naming §6.1 fails" \
    "$T" pointer "core.md:38"

T="$(new_tree aim-section-number)"
write_core "$T" "$ITEM5" "$S33" "$PURPOSE" "$AUTHZ" "$HMA_ROW" \
    "Its AIP §6.1 multi-factor trust score ([spec]($AIP_SPEC)) feeds into ATX trust score."
expect_pass "a section number ahead of multi-factor in the AIM row is not a count" "$T"

T="$(new_tree no-hma-row)"
write_core "$T" "$ITEM5" "$S33"
grep -v '^| HackMyAgent |' "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "a map with no HackMyAgent row fails instead of passing vacuously" \
    "$T" pointer "core.md"

# --- threshold ----------------------------------------------------------------

T="$(new_tree issuance-threshold-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^8\. Issuing node constructs ATX\..*$/8. Issuing node constructs ATX. Requests threshold cosignatures from 2 of 3 key holders./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
sed 's/^9\. Issuing node returns signed ATX\.$/9. Issuing node returns signed ATX. The threshold is checked in §1.3 step 5./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "section 3.1 item 8 stating 2 of 3 without the verifier's step fails, even when item 9 cites it" \
    "$T" pointer "core.md:44"

T="$(new_tree build-plugin-threshold-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^4\. \*\*ATX issuance request\.\*\*.*$/4. **ATX issuance request.** Issuing node issues the ATX, signs with threshold keys, logs issuance./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "section 4.2 item 4 signing with threshold keys without the verifier's step fails, even when item 5 cites it" \
    "$T" pointer "core.md:49"

T="$(new_tree conformance-threshold-fixture-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_conformance "$T" "baseline valid, threshold 2-of-3 cosignature, revoked."
expect_fail "docs/conformance.md's threshold fixture described as 2-of-3 without the verifier's step fails, even when the next paragraph cites it" \
    "$T" pointer "docs/conformance.md:3"

T="$(new_tree no-conformance-doc)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
rm "$T/docs/conformance.md"
expect_fail "a tree with no docs/conformance.md fails instead of passing vacuously" \
    "$T" pointer "docs/conformance.md"

T="$(new_tree sovereign-threshold-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_sovereign "$T" "The sovereign defines the threshold (typically 2 of 3 or 3 of 5)."
expect_fail "the sovereign threshold paragraph without the verifier's step fails, even when section 2.4 cites it" \
    "$T" pointer "sovereign-federation.md:5"

T="$(new_tree sovereign-hsm-threshold-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_sovereign "$T" "$SOVEREIGN_REST" "* 3 HSMs (2 of 3 threshold signing)"
expect_fail "the sovereign section 2.2 HSM item stating 2 of 3 without the verifier's step fails, even when the next item cites it" \
    "$T" pointer "sovereign-federation.md:13"

T="$(new_tree sovereign-threshold-wrapped)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_sovereign "$T" "Its DID document declares the set (core.md §1.3b), and a verifier rejects fewer signatures than the threshold (core.md §1.3
step 5)."
expect_pass "the threshold step may wrap across a soft line break" "$T"

T="$(new_tree no-sovereign)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
rm "$T/sovereign-federation.md"
expect_fail "a tree with no sovereign-federation.md fails instead of passing vacuously" \
    "$T" pointer "sovereign-federation.md"

# --- threshold key set declaration ------------------------------------------

T="$(new_tree step5-declaration-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^   - Threshold key sets\..*$/   - Threshold key sets. The member keys and the threshold m are the ones the DID document of the authority declares (§1.3 step 3)./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "the section 1.3 step 5 threshold bullet without the declaration's section fails, even when item 6 cites it" \
    "$T" pointer "core.md:55"

T="$(new_tree no-step5-bullet)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
grep -v '^   - Threshold key sets\.' "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "a core.md with no section 1.3 step 5 threshold bullet fails instead of passing vacuously" \
    "$T" pointer "core.md"

T="$(new_tree sovereign-declaration-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_sovereign "$T" "Its DID document declares the key set and its threshold, and a verifier rejects a credential that carries too few of its signatures (core.md §1.3 step 5)."
expect_fail "the sovereign threshold paragraph citing the verifier's step but not the declaration's section fails, even when section 2.4 cites it" \
    "$T" pointer "sovereign-federation.md:5"

T="$(new_tree declaration-no-threshold)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^An authority.s DID document declares its threshold key sets.*$/An authority declares its sets in a `thresholdKeySets` member. Each set lists its member keys in `members`./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "section 1.3b that names \`thresholdKeySets\` but not \`threshold\` fails" \
    "$T" definition "core.md:58"

T="$(new_tree declaration-no-members)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^An authority.s DID document declares its threshold key sets.*$/An authority declares its sets in a `thresholdKeySets` member, each with a `threshold`./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
printf '\n### 1.4 ATX versus TLS certificate\n\nThe `members` of a set are named here, outside section 1.3b.\n' >> "$T/core.md"
expect_fail "section 1.3b not naming \`members\` fails, even when the next section names it" \
    "$T" definition "core.md:58"

T="$(new_tree declaration-no-member-name)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^An authority.s DID document declares its threshold key sets.*$/Each set lists its member keys in `members` and its threshold m in `threshold`./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "section 1.3b not naming the \`thresholdKeySets\` member fails" \
    "$T" definition "core.md:58"

T="$(new_tree no-declaration-section)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^### 1\.3b Threshold key set declaration$/### Threshold key set declaration/' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "a core.md with no section 1.3b fails, although the bullet and section 2.3 cite it" \
    "$T" definition "core.md"

# --- threshold fixture in section 12 Coverage ------------------------------

T="$(new_tree coverage-threshold-fixture-bare)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^\*\*Coverage\.\*\*.*$/**Coverage.** The threshold cosignature fixture pins a credential carrying all three of its signatures, so a verifier that never counts signatures against the threshold of §1.3 step 5 passes it./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
printf '\n%s\n' 'The `threshold-1of3-cosignature` fixture is named in this paragraph, not in Coverage.' >> "$T/core.md"
expect_fail "section 12 Coverage not naming the fixture that pins the threshold fails, even when the next paragraph names it" \
    "$T" pointer "core.md:62"

T="$(new_tree coverage-threshold-fixture-other)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^\*\*Coverage\.\*\*.*$/**Coverage.** The `threshold-2of3-cosignature` fixture pins the acceptance of a credential carrying three signatures under no threshold./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "section 12 Coverage naming only the threshold fixture that sets no threshold fails" \
    "$T" pointer "core.md:62"

T="$(new_tree coverage-threshold-fixture)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^\*\*Coverage\.\*\*.*$/**Coverage.** No fixture exercises step 7. The `threshold-2of3-cosignature` fixture pins the acceptance of a credential carrying three signatures under no threshold, and `threshold-1of3-cosignature` pins the rejection of that credential cut to one of them under a verifier state that requires two./' \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_pass "section 12 Coverage naming the fixture that pins the threshold after other sentences passes" "$T"

# --- presentation binding ---------------------------------------------------

# Each paragraph as it read when it named only a proof-of-possession channel.
STOLEN_KEY_ONLY="**Stolen credentials replay (T-5004 Credential Reuse).** Deployments where impersonation matters MUST pair ATX presentation with a proof-of-possession channel (AIP identity keys); ATX alone does not provide one."
BEARER_KEY_ONLY="Presenting it proves what was attested about the agent build, not that the presenter is that agent, so a deployment pairs ATX presentation with a proof-of-possession channel such as the AIP challenge."

T="$(new_tree stolen-key-only)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed "s|^\*\*Stolen credentials replay.*\$|$STOLEN_KEY_ONLY|" "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "the section 13 stolen credentials paragraph naming only the AIP key fails for the local socket form" \
    "$T" binding "core.md:64"
expect_fail "the section 13 stolen credentials paragraph naming only the AIP key fails for the section 6.8 pointer" \
    "$T" pointer "core.md:64"

T="$(new_tree stolen-no-peer-credentials)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed "s|^\*\*Stolen credentials replay.*\$|**Stolen credentials replay.** Deployments MUST pair ATX presentation with a signature under the agent's AIP identity key, in the form $BROKER_LINK defines.|" \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
printf '\n%s\n' 'On a local socket, the OS peer credentials of the presenting process are named in this paragraph, not in the one above.' >> "$T/core.md"
expect_fail "the section 13 stolen credentials paragraph citing section 6.8 without the local socket form fails, even when the next paragraph names it" \
    "$T" binding "core.md:64"

T="$(new_tree stolen-no-aip)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed "s|^\*\*Stolen credentials replay.*\$|**Stolen credentials replay.** Deployments MUST pair ATX presentation with the OS peer credentials of the presenting process, in the form $BROKER_LINK defines.|" \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "the section 13 stolen credentials paragraph naming only the local socket form fails, even when the AIM row names AIP" \
    "$T" binding "core.md:64"

T="$(new_tree stolen-no-pointer)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed "s|^\*\*Stolen credentials replay.*\$|**Stolen credentials replay.** Deployments MUST pair ATX presentation with a signature under the agent's AIP identity key on a network binding, and the OS peer credentials of the presenting process on a local socket.|" \
    "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
printf '\n%s\n' "Both forms are defined in $BROKER_LINK, cited in this paragraph, not in the one above." >> "$T/core.md"
expect_fail "the section 13 stolen credentials paragraph naming both forms without citing section 6.8 fails, even when the next paragraph cites it" \
    "$T" pointer "core.md:64"

T="$(new_tree no-stolen-paragraph)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
grep -v '^\*\*Stolen credentials replay' "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "a core.md with no section 13 stolen credentials paragraph fails instead of passing vacuously" \
    "$T" pointer "core.md"

T="$(new_tree readme-key-only)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed "s|^Presenting it proves what was attested.*\$|$BEARER_KEY_ONLY|" "$T/README.md" > "$T/README.tmp" && mv "$T/README.tmp" "$T/README.md"
expect_fail "the README bearer artifact paragraph naming only the AIP challenge fails for the local socket form" \
    "$T" binding "README.md:7"
expect_fail "the README bearer artifact paragraph naming only the AIP challenge fails for the section 6.8 pointer" \
    "$T" pointer "README.md:7"

T="$(new_tree use-cases-key-only)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_use_cases "$T" "$BEARER_KEY_ONLY"
expect_fail "the docs/use-cases.md bearer artifact paragraph naming only the AIP challenge fails for the local socket form, even when the next paragraph names it" \
    "$T" binding "docs/use-cases.md:5"
expect_fail "the docs/use-cases.md bearer artifact paragraph naming only the AIP challenge fails for the section 6.8 pointer, even when the next paragraph cites it" \
    "$T" pointer "docs/use-cases.md:5"

T="$(new_tree use-cases-wrapped)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_use_cases "$T" "A deployment pairs ATX presentation with proof of the presenter's identity, as $BROKER_LINK defines it: over a network, the AIP challenge; on a local socket, the OS peer
credentials of the presenting process."
expect_pass "a binding form may wrap across a soft line break" "$T"

T="$(new_tree no-use-cases)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
rm "$T/docs/use-cases.md"
expect_fail "a tree with no docs/use-cases.md fails instead of passing vacuously" \
    "$T" pointer "docs/use-cases.md"

# --- required suites under atcVersion 1.1 -----------------------------------

# The bullet as it read when it put its rule under the family signature gate.
SUITES_UNDER_GATE="A \`1.1\` credential that declares no ML-DSA-65 entry is a signature failure (\`SIGNATURE_INVALID\`) under the family signature gate (§13, Cryptographic agility), whether or not the entries it declares verify: the check is on the declared set, not the verified set, and a \`PARSE_ERROR\` (step 1) or \`EXPIRED\` (step 2) precedes it."

T="$(new_tree suites-under-gate)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_suites "$T" "$SUITES_UNDER_GATE"
expect_fail "the section 1.3 step 5 required-suites bullet stating its rejection under the family signature gate fails, although the sentence says \"not\"" \
    "$T" gate "core.md:67"
expect_fail "the section 1.3 step 5 required-suites bullet citing section 13 but not section 1.1 fails, even when the next bullet cites it" \
    "$T" pointer "core.md:67"

T="$(new_tree suites-under-gate-cited)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_suites "$T" "A \`1.1\` credential that declares no ML-DSA-65 entry is a signature failure (\`SIGNATURE_INVALID\`) under the family signature gate, whether or not the entries it declares verify, as §1.1 and §13 require."
expect_fail "a required-suites bullet citing sections 1.1 and 13 that states its rejection under the family signature gate fails" \
    "$T" gate "core.md:67"

T="$(new_tree suites-under-aap-section)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_suites "$T" "A \`1.1\` credential that declares no ML-DSA-65 entry is rejected under AAP §9.4, as §1.1 and §13 require."
expect_fail "a required-suites bullet that names the gate by AAP section 9.4 in its rejection fails" \
    "$T" gate "core.md:67"

T="$(new_tree suites-gate-requires)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_suites "$T" "A \`1.1\` credential that declares no ML-DSA-65 entry is a signature failure (\`SIGNATURE_INVALID\`), as §1.1 and §13 require. The family signature gate requires that entry too."
expect_fail "a required-suites bullet saying the family signature gate requires the entry fails, even when its rejection names no gate" \
    "$T" gate "core.md:67"

T="$(new_tree suites-no-requirement)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_suites "$T" "A \`1.1\` credential that declares no ML-DSA-65 entry is a signature failure (\`SIGNATURE_INVALID\`), as the sentence of §13 that rejects it states."
expect_fail "a required-suites bullet that names no gate but cites only section 13 fails, even when the next bullet cites section 1.1" \
    "$T" pointer "core.md:67"

T="$(new_tree suites-next-bullet-gate)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
expect_pass "a rejection under the family signature gate in the bullet after the required-suites bullet does not fail it" "$T"

T="$(new_tree suites-gate-does-not-wrapped)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
write_suites "$T" "A \`1.1\` credential that declares no ML-DSA-65 entry is a signature failure (\`SIGNATURE_INVALID\`): §1.1 requires that entry and
     §13 rejects a credential without it. The family signature gate (AAP §9.4) does not require it."
expect_pass "a required-suites bullet whose citations wrap across a soft line break and that says the gate does not require the entry passes" "$T"

T="$(new_tree no-required-suites-bullet)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
grep -v '^   - Required suites under ' "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "a core.md with no section 1.3 step 5 required-suites bullet fails instead of passing vacuously" \
    "$T" pointer "core.md"

# --- vacuous pass -----------------------------------------------------------

T="$(new_tree renamed)"
write_core "$T" "Specified in $ATP, schema \`$SCHEMA\`." "Wire format: $ATP; schema \`$SCHEMA\`."
sed 's/^### 3.3 Revocation flow$/### 3.3 Revoking/' "$T/core.md" > "$T/core.tmp" && mv "$T/core.tmp" "$T/core.md"
expect_fail "a renamed section heading fails instead of passing vacuously" \
    "$T" pointer "core.md"

T="$(new_tree empty)"
expect_fail "a tree with no core.md fails instead of passing vacuously" \
    "$T" pointer "core.md"

# --- summary ----------------------------------------------------------------

printf '1..%d\n' "$COUNT"
if [ "$FAILED" -ne 0 ]; then
    printf '# %d of %d test(s) failed\n' "$FAILED" "$COUNT"
    exit 1
fi
printf '# %d test(s) passed\n' "$COUNT"
