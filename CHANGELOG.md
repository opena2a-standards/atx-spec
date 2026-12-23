# Changelog

All notable changes to the ATX architecture specifications are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Document
versions follow the OpenA2A spec-family ladder `MAJOR.MINOR.PATCH-{draft|rcN|final}`;
the ATX **credential wire format** version (`atcVersion` `1.0` / `1.1`) is a separate
identifier registered in `core.md` §14.

## [Unreleased]

### Added

- `schemas/conformance-profiles-v1.json` publishes two answer keys for the local verification
  algorithm of `core.md` §1.3, and §12 gains a Profiles paragraph that names them. The only
  answer key there was, the verdicts the atx-conformance fixtures pin, conflicted with the
  current text on every credential it accepts: all 13 fixtures that pin ACCEPT carry an
  `expiresAt` of `2099-12-31T23:59:59Z` beside an `issuedAt` in 2026, a lifetime past the 604,860
  seconds of §1.3 step 2, so 45 of the 58 fixtures keep their pinned verdict under that bound
  alone, and six of the 13 declare `atcVersion` 1.1 with no ML-DSA-65 entry, so 52 of the 58 keep
  it under the required-suites rule of step 5 alone. That key is now the historical profile,
  `atx-2026-05`, recorded from the 58 fixtures of atx-conformance 96552f8 and retained unchanged
  for a verifier of the revision the fixtures cite. The current profile, `atx-2026-12`, is the
  answer key of §1.3 as it reads: each case carries an `issuedAt` of `2026-12-21T00:00:00Z`, an
  `expiresAt` within the bound and a verifier clock one day later unless the case is about
  expiry, each `atcVersion` 1.1 case declares an ML-DSA-65 entry, a revocation list names the
  agent by `agentDid`, and a rejection carries the category of the first step that rejects, so
  the four one-authority cases reach step 7 and pin `INSUFFICIENT_SIGNER_AUTHORITIES`. It carries
  55 of the historical cases and adds `lifetime-at-bound` (604,860 seconds, accepted),
  `lifetime-beyond-bound` (604,861 seconds, `EXPIRED`) and `v1_1-ed25519-only`
  (`SIGNATURE_INVALID`). It does not carry the three `v1_1-crl-*` cases that pin
  `REVOCATION_UNKNOWN`, because step 6 as written names no such outcome: they are named in its
  `notCarried` list, no verdict is pinned for them, and they stay in the historical profile.
  The file holds case descriptions and verdicts, no credential and no key; signing fixtures for
  the current profile is atx-conformance work and not part of this change. The Verifier clock
  paragraph of §12 says "every shipped fixture" where it said "every current fixture".
  `docs/conformance.md` points to the two profiles. No requirement of §1.3 changes.
- `scripts/check_conformance_profiles.py` + `scripts/test_conformance_profiles.sh`: each case of
  the current profile pins the outcome the check works out for it from the case's `atcVersion`,
  declared suites, `issuedAt`, `expiresAt`, clock and named fault, taking the first step of §1.3
  that rejects, or the check fails as `[lifetime]`, `[window]`, `[suites]`, `[fault]` or
  `[accept]`; a category no step yields, `REVOCATION_UNKNOWN` among them, fails as `[category]`;
  a file with no historical profile fails as `[historical]`, one without exactly one current
  profile as `[current]`, a historical case the current profile neither carries nor names in
  `notCarried` as `[carried]`, bounds that differ from the bound §1.3 step 2 states as `[bound]`,
  and a §12 Profiles paragraph that does not name the file and each profile as `[unnamed]`. A
  historical profile is not held to the steps; the check prints how many of its cases keep their
  pinned verdict under each of the two rules alone. Against the tree at c48266d the check exits 1
  as `[file]`, there being no profiles file; it passes on this tree. It exits 2 on a usage error,
  needs only python3 and is not yet run by CI. The test runs 61 cases with bash and python3, one
  of which takes the historical profile as the current one and finds `[lifetime]` on its 13
  accepted cases; against the tree at c48266d 6 of them fail, the cases that read the delivered
  tree.
- The `schemas` workflow (`.github/workflows/validate.yml`) gains three steps in its existing
  job, which runs on every pull request and push to main. Each step runs one check against the
  tree and then its test: `scripts/check_naming.py` and `scripts/test_naming.sh`,
  `scripts/check_pointers.py` and `scripts/test_pointers.sh`, and
  `scripts/check_revocation_cursor.py` and `scripts/test_revocation_cursor.sh`. (#33)
- `scripts/check_purpose_fold.py` + `scripts/test_purpose_fold.sh`: the `core.md` paragraph that
  says "Inside `declaredPurpose`" and "duplicate member" says `A` to `Z` and names U+212A and
  U+017F, each with the letter it folds to (`k`, `s`) in backticks within 80 characters after
  the code point, or the check fails as `[ascii]` or `[unnamed]`; a `core.md` paragraph that
  names `declaredPurpose` and says "differ only in ASCII letter case" fails as `[ascii-only]`.
  With `--suite <atx-conformance checkout>` the code points and their letters are read from the
  rows of the `foldKey` function of `verifiers/go/verifier/verify.go` written as
  `case r == '<rune>':`, the rune as one character or a `\u` or `\U` escape, whose next line that
  is not blank starts with `b.WriteRune('<ASCII letter>')`. A row of that form for a character
  outside ASCII that `core.md` does not name fails as `[unnamed]` when it is the last row of that
  form for its character; an earlier row for the same character, and a row for an ASCII
  character, are not checked. A fold written in another form is not read, and `core.md` is not
  checked against it, for example two runes in one `case`, a `\x` or octal escape,
  `b.WriteString`, a `b.WriteRune` of a letter outside ASCII, a `default` branch that calls
  `unicode.ToLower`, or `strings.ToLower` of the whole name before the loop. A `foldKey` with no
  row of that form for a character outside ASCII fails as `[suite]`, and so does a `verify.go`
  that cannot be read or has no `func foldKey`. Against the
  tree at 39aae1b the check reports `[unnamed]` twice at `core.md:211` and `[ascii-only]` at
  `core.md:684`, and exits 1; it passes on this tree, with and without `--suite` pointed at
  atx-conformance 88615df. It exits 2 on a usage error, needs only python3 and is not yet run by
  CI. The test runs 19 cases with bash and python3; against the tree at 39aae1b 1 of them fails,
  the case that reads the delivered tree. (#169)

- `scripts/check_a2a_citations.py` + `scripts/test_a2a_citations.sh`: a paragraph of a Markdown
  file outside `CHANGELOG.md` and `errata/` that cites a2aproject/A2A#1876 also cites #1885 and
  says duplicate, duplicates or duplicated, or the check fails as `[duplicate]`, because #1876 was
  closed as a duplicate of #1885. A paragraph is the text between blank lines; the docstring lists
  the citation forms the check reads and a rewording it does not catch. A file that is not UTF-8,
  or that cannot be read, is reported as a failure. Against the tree at a79c4c3 the check reports
  `[duplicate]` at `core.md:710` and exits 1; it passes on this tree, where 1 paragraph cites
  #1876. It exits 2 on a usage error, needs only python3 and is not yet run by CI. The test runs
  41 cases with bash and python3; against the tree at a79c4c3 1 of them fails, the case that reads
  the delivered tree. (#166)
- `scripts/check_command_blocks.py` + `scripts/test_command_blocks.sh`: a `cd` to a relative path in
  a fenced `sh`, `bash`, `shell` or `zsh` block of the Markdown documents lands in the directory the
  block starts in, or in or below a directory that an earlier `git clone` or `mkdir` of the same
  block made, or the check fails as `[unmade]`. Each block is read as if it ran from an empty
  directory of its own, so a block does not inherit the clone of the block before it; the
  docstring states how a line is read and when a `cd` is not checked. `CHANGELOG.md` and `errata/`
  are not read. Against the tree at 32da8ab the check reports `[unmade]` at
  `docs/use-cases.md:156`, the cross-issuer-key block, and exits 1; it passes on this tree, where
  it reads 3 shell blocks and 3 `cd` commands. It exits 2 on a usage error, needs only python3 and
  is not yet run by CI. The test runs 50 cases with bash and python3; against the tree at 32da8ab 1
  of them fails, the case that reads the delivered tree. (#150)
- `scripts/check_tbs_member_names.py` + `scripts/test_tbs_member_names.sh`: each TBS key that
  `schemas/atx-credential-v1.1.schema.json` types as an object with `additionalProperties` false
  (a closed object) has a sentence of `core.md` §1.3a.2 that names it and each member the schema
  lists for it in backticks and says "exactly", "none of", "no other" or "any other", or the check
  fails as `[unstated]`; the rule that holds that sentence also has a sentence that names the
  object and says "reject" and `SIGNATURE_INVALID`, or "verbatim", or the check fails as
  `[outcome]`. The keys are read from the included-keys block of §1.3a.2 and typed from the
  schema, so a closed object the schema adds to the TBS joins them; in this tree they are
  `behavioralProfile` and `scanSummary`. A schema that types no TBS key as a closed object fails
  as `[none]`. Against the `core.md` of dff1236 the check reports `[unstated]` for `scanSummary`
  and exits 1; it passes on this tree. It exits 2 on a usage error, needs only python3 and is not
  yet run by CI. The test runs 30 cases with bash and python3; against the `core.md` of dff1236 1
  of them fails, the case that reads the delivered tree. (#113)
- `scripts/check_tbs_timestamps.py` + `scripts/test_tbs_timestamps.sh`: each TBS member, at any
  depth, that `schemas/atx-credential-v1.1.schema.json` types with format `date-time` is named in
  backticks in a sentence of `core.md` §1.3a.2 that says "UTC" and "whole second" or "whole
  seconds", or the check fails as `[missing]`. The members are read from the included-keys block
  of §1.3a.2 and typed from the schema, so a timestamp the schema adds to the TBS joins them; in
  this tree they are `issuedAt`, `expiresAt` and `behavioralProfile.generatedAt`. A sentence
  outside §1.3a.2 does not count, and a schema that types no TBS member as a `date-time` fails as
  `[none]`. With `--suite`, the `expected.canonicalHex` of each atx-conformance `jcs-vectors`
  vector is parsed, and a value of one of those members that is not a `YYYY-MM-DDTHH:MM:SSZ`
  string fails as `[vector]`, as does a TBS that leaves out one that is a top-level key. Against
  the `core.md` of 6a7c32a the check reports `[missing]` for `issuedAt` and `expiresAt`; it passes
  on this tree, and against atx-conformance at 4bdeb7f it reads 20 such values in the 8 vectors.
  The check exits 1 on a failure and 2 on a usage error, needs only python3 and is not yet run by
  CI; the test runs 39 cases with bash and python3, one of them against a real suite checkout when
  `ATX_CONFORMANCE_SUITE` names one. (#106)
- `scripts/check_profile_forms.py` + `scripts/test_profile_forms.sh`: `core.md` §1.3a.2 states
  the form of each `behavioralProfile` member that `schemas/atx-credential-v1.1.schema.json`
  types as integer or as a `date-time` string, or rule 1 defers it to text that does. The
  sentences of §1.3a.2 that name an integer member hold "fraction" and "exponent" between them
  (`[integer-form]`), and those that name a date-time member hold "RFC 3339", "offset" and
  "fraction" (`[date-time-form]`). A sentence of rule 1 that decides a member as another member is
  decided or read ("decided as", "as it reads", "as the verifier decides", "as the verifier
  reads") names at least one schema member in backticks after those words, each of the kind of
  the member it decides and named by sentences of `core.md` that hold the words of that kind
  (`[deferred]`); a member whose deferrals all pass needs no statement of its own. On the previous
  `core.md` the check reports `[deferred]` for `issuedAt`, `expiresAt` and `trustLevel`,
  `[date-time-form]` for `generatedAt` and `[integer-form]` for `observationDays`, and exits 1; on
  this one it exits 0. It exits 2 on a usage error, needs only python3 and is not yet run by CI.
  The test runs 36 cases with bash and python3; against the previous `core.md` 1 of them fails,
  the case that reads the delivered tree. (#105)
- `scripts/check_tbs_numbers.py` + `scripts/test_tbs_numbers.sh`: a sentence that names the TBS
  and says which JSON numbers it holds and no others ("the only JSON numbers in the TBS", "no
  JSON numbers other than") names in backticks each TBS member that
  `schemas/atx-credential-v1.1.schema.json` types as integer or number, `trustScore` apart, and
  names no member the TBS does not hold as a JSON number, other than an object that holds one.
  The members are read from the included-keys block of `core.md` §1.3a.2 and typed from the
  schema, so a numeric member the schema adds joins them, and §1.3a.2 has to hold such a
  sentence. With `--suite`, the `expected.canonicalHex` of each atx-conformance `jcs-vectors`
  vector is parsed, and a JSON number at any other member fails. Markdown files outside
  `CHANGELOG.md` and `errata/` are read. The check exits 1 on a failure and 2 on a usage error,
  needs only python3 and is not yet run by CI; the test runs 39 cases with bash and python3, one
  of them against a real suite checkout when `ATX_CONFORMANCE_SUITE` names one. (#96)
- `scripts/check_revocation_fixture_key.py` + `scripts/test_revocation_fixture_key.sh`: when the
  revocation list (`verifierState.crl`) of an atx-conformance fixture names the revoked agent by
  a member other than the one `core.md` §1.3 step 6 looks up, a sentence of the §12 Coverage
  paragraph names both in backticks, or the check fails as `[unnamed]` (`--suite <path>`). It
  fails as `[stale]` when a Coverage sentence that names the step 6 member also names, in
  backticks, an agent member that no fixture's list uses. A missing step 6 member, Coverage
  paragraph or `fixtures/*.json`, a suite in which no fixture carries a revocation list, a
  fixture that is not JSON and a list whose entries are not an array of objects each fail.
  Against atx-conformance at af921e5 the check reports `[unnamed]` for `agentId` on the previous
  `core.md` and passes on this one. Of the test's 20 cases, one runs the delivered `core.md`
  against a real suite checkout and is skipped unless `ATX_CONFORMANCE_SUITE` names one; the
  others use scratch suites. The check needs only python3 and is not yet run by CI. (#55)
- `scripts/check_review_marker.py` + `scripts/test_review_marker.sh`: each backticked path or
  glob in `.pre-push-review-not-required`, a span that holds a `/` and no whitespace, matches a
  file or directory of the tree, or the check fails as `[unmatched]`; each file directly under
  `scripts/`, dotfiles aside, is matched by one of them, or it fails as `[unnamed]`; and while
  `scripts/` holds a file, no list that "no", "without" or "neither" opens has an item beginning
  with "tests", "test suite", "scripts", "checks", "runnable" or "executable", or it fails as
  `[denied]`. A tree without the file passes. Against the tree at 6d8bd98 the check reports
  `[denied]` for "test suite" and `[unnamed]` for each of the 41 files under `scripts/`; it passes
  on this tree. The check exits 1 on a failure and 2 on a usage error, needs only python3 and is
  not yet run by CI; the test runs 40 cases with bash and python3. (#99)
- `scripts/check_schema_refusals.py` + `scripts/test_schema_refusals.sh`: the sentences of the
  `core.md` §12 Issuer paragraph that say the credential schema refuses account for every
  atx-conformance fixture the schema refuses on its `signatures` member, an Ed25519-only fixture
  that declares `atcVersion` 1.1 through the phrase "Ed25519-only fixtures that declare
  `atcVersion` 1.1" and any other by name, and describe no refusal the suite does not have
  (`--suite <path>`). A missing `core.md`, Issuer paragraph or schema fails, as do a suite with no
  fixtures and a fixture that is not JSON or has no `atx` object. The tests build the failing
  shapes in scratch trees and in scratch suites made from the §1.1 example, and also run against
  a real suite checkout when `ATX_CONFORMANCE_SUITE` names one. The check needs python3 and the
  `jsonschema` package and is not yet run by CI.
- `core.md` §1.3b defines how an authority's DID document declares the threshold key sets that
  §1.3 step 5 checks: a `thresholdKeySets` member, an array of set objects that each hold exactly
  `members`, the `id`s of the verification methods whose public keys are the set's n member keys,
  and `threshold`, the threshold m, an integer from 1 to n. No public key appears twice across a
  document's sets, and a signature that verifies under a member's public key is a signature under
  that member key whatever verification method its `keyId` names. A verifier that finds the
  member malformed treats a signature under any key of that DID document as a signature failure,
  and never reads the member as absent. §1.3 step 5 and `sovereign-federation.md` §2.3 cite
  §1.3b, and §14 registers the member. A DID document without the member declares no threshold
  key set, and the threshold rule of step 5 then rejects nothing. The rejecting one-of-three
  fixture belongs in atx-conformance and is not part of this change. (#74)
- `scripts/check_readme_lead.py` + `scripts/test_readme_lead.sh`: between its `# ` title and
  its first `## ` heading, `README.md` holds one paragraph of one sentence, its description.
  Badge lines and comment-only lines do not count; a second paragraph is reported at its first
  line and a second sentence at the line it starts on, and a README with no title, no section
  heading after it or no description between them fails instead of passing. The check exits 1
  on a failure and 2 on a usage error, needs only python3 and is not yet run by CI; the test
  runs 38 cases with bash and python3.
- `scripts/check_validity_window.py` + `scripts/test_validity_window.sh`: a paragraph, list item,
  heading or table cell in a Markdown file outside `CHANGELOG.md` and `errata/` that names
  `expiresAt` and a check verb (check, verify, validate, compare or reject, in any form) also
  names `issuedAt`, because `core.md` §1.3 step 2 bounds an ATX by both. A list item does not
  borrow `issuedAt` from the next item, a nested item, the next paragraph or another table cell.
  A paragraph, list item, heading or table row that names an expiry or validity window check
  does not call it a single comparison or one comparison, because §1.3 step 2 compares the
  verifier's clock with two bounds; a table row is read whole, so a cost table's step and notes
  cells are read together (#76). Failures are reported as file and line, and a file that is not
  UTF-8 is reported as a failure. The check needs only python3 and is not yet run by CI.
- `scripts/test_conformance_counts.sh`: builds scratch trees and scratch suites of a known size
  and asserts that `scripts/check_conformance_counts.py` fails a stale count in each phrasing it
  reads, naming the file and line, and that `README.md`, `docs/conformance.md` and `core.md` agree
  with the count `core.md` section 12 states. The check takes `--root` for the scratch trees. The
  test needs only bash and python3 and is not yet run by CI.
- `scripts/check_references.py` + `scripts/test_references.sh`: no Markdown file outside
  `CHANGELOG.md` and `errata/` names `opena2a-org/<repo>`, in a URL or in link text, for a
  repository that lives under `opena2a-standards`; a link whose text cites a version such as
  `v1.0.0-rc1` and points at a GitHub repository points at that version's tag through
  `/blob/<version>/` or `/tree/<version>`; and `atxVersion` appears only in a sentence that also
  names the wire member `atcVersion`. Failures are reported as file and line, and a file that is
  not UTF-8 is reported as a failure. The check exits 1 on a failure and 2 on a usage error,
  needs only python3 and is not yet run by CI.
- The breadth class and sensitivity class of each `declaredPurpose` core category. Section
  1.5.3 said each of the 15 categories has both, and section 1.5.4 compares a computed breadth
  with the category's class, but no class value was published anywhere, so the measure could
  not be implemented from the text. Section 1.5.3 now tabulates both classes, and the same table
  is the registry file `schemas/purpose-category-classes-v1.json`. Breadth classes are `narrow`,
  `moderate` and `broad`; sensitivity classes are `standard`, `elevated` and `critical`; a custom
  category stays at `broad` and `critical` until reviewed, and `security-operations` and
  `device-control` are `broad`. Section 1.5.4 now states the measure in full: a capability's
  namespace is everything before its colon, a count of 0 or 1 distinct namespaces is `narrow`, 2
  is `moderate` and 3 or more is `broad`, and the effective class is the broader of that and the
  category's class. `schemas/purpose-breadth-vectors-v1.json` pins three computed breadths: the
  section 1.1 example kept at `moderate`, the section 1.5.4 declaration raised to `broad`, and a
  one-namespace `software-development` declaration not lowered from `broad`. The breadth measure
  is detection input and never an authorization input (section 1.5.1), so no verification verdict
  changes. Neither reference verifier in atx-conformance computes breadth yet.
- `scripts/test_purpose_classes.py`: asserts that the registry file, the section 1.5.3 table and
  the schema's category enum list the same categories in the same order with the same classes,
  that the custom default is the broadest and most sensitive class and the two dual-use
  categories are not narrow, and that each vector's `declaredPurpose` is valid under the schema
  and computes the breadth it pins. It needs python3 and `jsonschema` and is not yet run by CI.
- `scripts/check_signed_fields.py` + `scripts/test_signed_fields.sh`: no sentence in a Markdown
  file outside `CHANGELOG.md` and `errata/` may name a trust level and say it is capped, lowered
  or downgraded, or that it falls back, because section 1.3 says a verifier MUST NOT lower the
  signed level; and no sentence may name capabilities and use a verb form of authorize, because
  section 1.5 says capabilities are attested reach and not permission. A verb with a denial among
  the three words before it passes ("MUST NOT lower"), as does a comparison such as "level 3 or
  lower". A sentence does not cross a blank line, a heading, a list item or a table cell. Failures
  are reported as file and line, and a file that is not UTF-8 is reported as a failure. The check
  runs in time linear in the size of a paragraph, needs only python3 and is not yet run by CI.
- `scanSummary.techniques`, an optional ATX 1.1 member: the Threat Matrix technique IDs
  (`T-NNNN`) that the summarized scan results reference. Section 11 commitment 2 said scan
  results embedded in ATX reference those IDs, but the credential had no member to carry them
  and the schema's `scanSummary` admitted exactly its six members. The schema adds the member as
  an array of unique `T-NNNN` strings, and accepts `null` for it, which rule 6 treats as absent,
  as it accepts a `null` `declaredPurpose`. Section 1.3a.2 rule 6 signs it under 1.1 in the pattern
  rule 5 set for `declaredPurpose`: an absent, `null` or empty array is omitted from the TBS
  `scanSummary`, so every credential without it keeps its exact signed bytes and every pinned
  vector and signature stays valid, and any other present value is signed verbatim in wire
  order, which a verifier may not sort, deduplicate or drop. Section 1.3a.2 rule 2 says the
  member is not one of the six it requires. No verdict on an existing credential changes. The
  conformance fixtures that pin the member's bytes and its injected forms belong in
  atx-conformance and are not part of this change.
- `scripts/test_schema.sh`: takes the section 1.1 example, sets one `scanSummary` member, and
  asserts the schema accepts it or rejects it at the expected JSON path. It covers
  `scanSummary.techniques` (two IDs, an empty array and `null` accepted; a string, a repeated ID
  and malformed IDs rejected) and a member the schema does not define. It needs python3 and
  `jsonschema` and is not yet run by CI.
- `scripts/check_mediation.py` + `scripts/test_mediation.sh`: no Markdown file outside
  `CHANGELOG.md` and `errata/` has a verifier ask for a cosignature. A sentence that requests,
  queries, asks for, fetches or obtains a cosignature or countersignature, in a paragraph or list
  that names a verifier or verification, fails unless it names issuance or the issuing side or
  negates the verb. An `issuerChain` written out as a list that names the root authority together
  with other authorities names the root first, as `core.md` §1.3a.2 rule 4 requires, in prose or
  in JSON. `core.md` and `sovereign-federation.md` must each say what a verifier does with an
  untrusted issuer, so rewording that away fails rather than passing vacuously. Failures are
  reported as file and line, and a file that is not UTF-8 is reported as a failure. The check
  needs only python3 and is not yet run by CI.
- `scripts/check_scalability.py` + `scripts/test_scalability.sh`: a check that recomputes some of
  the figures `scalability.md` states and exits 1 when one of its rules fails. The rules are
  listed under Rules in the script's docstring, which also names figures the check does not read
  and three rewordings it does not catch. It needs only python3 and is not yet run by CI.
- `scripts/check_latency.py` + `scripts/test_latency.sh`: every Markdown file outside
  `CHANGELOG.md` and `errata/` that states a verification latency total states the figure that
  `scalability.md` §2.1 breaks down: under 5 ms on a warm cache and under 50 ms on a cold one. A
  bound counts as a total when its sentence names a warm cache, local verification, a cold cache
  or a cold start, or when it sits in a table row whose first cell is Verification; a per-step
  bound is not a total. A range stated for a total may not end above its figure. In a numbered
  list that states a warm cache total, each per-step bound stays below that total, since the
  steps add up to it. `core.md` must state both totals and `README.md` the warm one, so rewording
  them away fails rather than passing vacuously. Failures are reported as file and line, and a
  file that is not UTF-8 is reported as a failure. The check runs in time linear in the size of
  a paragraph. It needs only python3 and is not yet run by CI.
- `errata/`: published ATX text is now corrected through numbered errata rather
  than silent edits. An erratum is one file, `errata/ATX-E-NNNN.md`, whose
  frontmatter carries `id`, `status`, `class`, `affectsDocument`, `affectsWire`,
  `sections`, `oldText`, `newText`, `fixtures`, `filed` and `accepted` — the
  published text and its replacement verbatim, so a reader can apply the
  correction without judgement. Acceptance of an erratum is a document PATCH on
  the version ladder. A correction to informative text that adds or removes no
  BCP 14 statement is an entry in this changelog, not an erratum.
  `errata/README.md` is generated from those files by
  `scripts/gen_errata_index.py`, states that scope, and is named in `core.md`'s
  header together with the highest incorporated erratum. No erratum has been
  filed yet; this is the mechanism.
- `scripts/check_errata.py` + `scripts/test_errata.sh`, wired into
  `.github/workflows/conformance-counts.yml` after the count check and against
  the same atx-conformance checkout: an erratum whose class is not `editorial`
  cannot be accepted while it names no conformance fixture, or names one the
  suite does not contain — the corrected behaviour has to be observable, not
  just written down. The guard also fails an accepted erratum missing from this
  changelog, a stale index, a frontmatter key that is not in the contract, a
  duplicate or misnamed id, and a `security` erratum still `proposed` under a
  header that already claims it as incorporated. Public errata text names no
  implementation and no pass state, so the guard also fails a file under
  `errata/` that names an implementation on the roster `scripts/check_errata.py`
  commits: OpenA2A AIM (Agent Identity Management), matched case-sensitively as
  the whole word `AIM` or the phrase `Agent Identity Management`, and
  `@opena2a/atx-verify`, `atx-conformance Go`, `atx-conformance Python`,
  `AIM Java` and `Registry Go` in any case. The phrase may wrap across one line
  break but not across a blank line, and the IETF's Agent Identity Management
  System or Systems is a different name and passes. Each name is reported once
  per file, at its file and line, so `AIM Java` is not reported again as `AIM`,
  and a file under `errata/` that is not UTF-8 is reported as a failure rather
  than skipped. A name that is not on the roster passes, so the roster grows
  with the implementations. The public text says what the specification
  requires, and the conformance suite reports who passes.
- `scripts/check_naming.py` + `scripts/test_naming.sh`: every Markdown file in the repository
  must write OpenA2A AIM (Agent Identity Management) in full ahead of any bare AIM. Only text a
  reader sees counts as that expansion: the name inside an HTML comment or a link title, or split
  by a paragraph break, does not. No Markdown file may use either term in the check's `BANNED`
  list: one internal project name (WAI-ARIA, the W3C accessibility specification, is a different
  name and is allowed) and one two-word phrase naming an internal trust component, which fails in
  a descriptive use as well. Failures are reported as file and line, at most 20 per file followed
  by a count of the rest, and a file that is not UTF-8 is reported as a failure. The check exits 1
  on a failure and 2 on a usage error, needs only python3 and is run by CI with its test.
- `scripts/check_pointers.py` + `scripts/test_pointers.sh`: a section that describes a format or
  a decision specified elsewhere must name where it is specified in the section itself, since a
  reader who follows a link to the section does not read the document header. It covers `core.md`
  section 2 item 5 and section 3.3, which must both cite ATP-SPEC v1.0.0-rc1 §8.1 and the
  revocation-list schema `$id`, and `core.md` section 1.5, the section 10 bullet on runtime
  authorization and `README.md`'s third use case, which must each name AAP as the layer that
  decides whether an agent may touch a resource. Those three also call nothing permitted in a
  sentence that does not name AAP. A bulleted list item ends at the next bullet, so AAP named in a
  neighbouring bullet does not count. The HackMyAgent and AIM rows of the section 8 product
  integration map must link the HackMyAgent README and AIP §6.1, which own the check counts and
  the trust score factors, and state no count of checks, factors, payloads, rules or tests
  themselves; a table row ends at its own line, so a link in the next row does not count. A
  missing document or section fails rather than passing vacuously. The check also fails a
  sentence that names the forge lab at specs.opena2a.org/lab/forge, by name or by URL, in any
  Markdown file outside `CHANGELOG.md` and `errata/`, unless that same sentence says that what
  the lab signs is not an ATX credential, since the lab does not verify `JCS(TBS)` of a real
  credential; a file that is not UTF-8 also fails. The check needs only python3 and is run by CI
  with its test.
- `scripts/check_revocation_cursor.py` + `scripts/test_revocation_cursor.sh`: no Markdown file
  outside `CHANGELOG.md` and `errata/` may name a version number for the revocation list, because
  the ATP-SPEC v1.0.0-rc1 §8.1 revocation response has no field to carry one, and no sentence may
  name `agentId` and then the CRL or the revocation list, because each entry in that response
  names the revoked agent by `agentDid` and carries no `agentId`. Failures are reported as file
  and line. The check needs only python3 and is run by CI with its test.
- `scripts/check_revocation_list.py` + `scripts/test_revocation_list.sh`: no Markdown file
  outside `CHANGELOG.md` and `errata/` may say that the revocation list, its response body or its
  cache is signed, in a sentence that names a CRL or a revocation, unless that sentence names
  ATP 1.1, since the §8.1 response has no member for a signature. A file signed for transport,
  such as a CRL published as a signed file, is not that claim and passes. No byte figure stated
  for a revocation entry may be below 227 bytes, the §8.1 example entry as compact JSON, and no
  size stated for a number of revocations may be below that number times 227 bytes.
  `scalability.md` must state both sizes, so rewording them away fails rather than passing
  vacuously. Failures are reported as file and line, and a file that is not UTF-8 is reported as
  a failure. The check needs only python3 and is not yet run by CI.
- `scripts/check_atp_claims.py` + `scripts/test_atp_claims.sh`: no Markdown file outside
  `CHANGELOG.md` and `errata/` may name a negotiation in a sentence that also names ATP or the
  word version, because ATP-SPEC v1.0.0-rc1 defines no negotiation, and none may call a document
  a working group draft (`Working Group draft`, `working-group Internet-Draft` or `WG draft`, in
  any case), because no working group has adopted ATP. A sentence may wrap across lines but not
  across a blank line. Each rule goes in the change that cites the ATP section or the adopted
  draft that makes it obsolete. Failures are reported as file and line. The check needs only
  python3 and is not yet run by CI.
- `scripts/test_schema.py`: takes the §1.1 example credential, changes one member per case, and
  asserts that `schemas/atx-credential-v1.1.schema.json` accepts the result when `core.md` allows
  it and rejects it when `core.md` forbids it. The cases cover the taskScope and capability
  grammars, the keys and values of `capabilityJustification`, an absent, null or empty
  `declaredPurpose`, and the canonical empties of §1.3a.2 rules 1 and 2. It needs python3 and the
  `jsonschema` package, as `scripts/validate_examples.py` does, and is not yet run by CI.
- `scripts/check_coverage_index.py` + `scripts/test_coverage_index.sh`: the sections the
  `core.md` section 12 Coverage paragraph names (`§3.3`) must equal the sections the
  atx-conformance `notCovered` items cite ("section 3.3"), as the family spec-drift check
  `notcovered-index-agrees-with-spec` compares them, so the comparison runs with only the suite
  checked out (`--suite <path>`). A `notCovered` item that cites no section fails, and so does a
  missing Coverage paragraph, `conformance.json` or `notCovered` list. The tests build the
  failing shapes in scratch trees and also run against a real suite checkout when
  `ATX_CONFORMANCE_SUITE` names one. The check needs only python3 and is not yet run by CI.
- `core.md` §1.3 step 5 defines the threshold a verifier checks for a threshold key set held by
  one authority: n keys that each produce their own signature, of which at least m sign. The
  member keys and m are the ones the authority's DID document declares, as resolved in step 3,
  never a threshold the credential states or the number of signatures it carries. Once a
  signature has verified under a member key, the verifier MUST reject the credential unless
  signatures under at least m distinct member keys have verified, so a credential that carries
  one of the three signatures of a two-of-three set is rejected although that one verifies. A
  threshold scheme whose shares combine into one signature under one key is outside the rule.
  Step 7 still counts the set as one authority. Section 3.1 step 8 and `sovereign-federation.md`
  §2.3 name the step. Section 12 lists the threshold among the requirements no fixture
  exercises, and an implementation self-attests it until one does. A credential that carries
  signatures from at least m member keys verifies as before. The rejecting one-of-three fixture
  and the reference verifier checks belong in atx-conformance and are not part of this change.
- `scripts/check_pointers.py` + `scripts/test_pointers.sh`: `core.md` §3.1 step 8,
  `sovereign-federation.md` §2.3 and the fixture paragraph of `docs/conformance.md` each describe
  threshold signing or the suite's threshold fixture, and each must cite §1.3 step 5, where the
  verifier checks the threshold. Without the pointer, "2 of 3" reads as a threshold someone checks.

### Changed

- The stated conformance-suite count follows the suite to **58** fixtures: atx-conformance added
  `threshold-2of3-required-met` at 3355037. `README.md`, `docs/conformance.md` and §12 stated 57.
  Each now states 58 and names the suite revision the count is of, atx-conformance at `96552f8`
  (2026-12-08). Both fixture enumerations describe the added fixture, a credential whose two
  signatures meet a threshold of two. The Coverage paragraph listed the acceptance of a credential
  that meets its threshold among the parts of the threshold rule of §1.3 step 5 that no fixture
  exercises; it now lists two parts and says what the added fixture pins. No rule changes.
- `scripts/check_conformance_counts.py --write` rewrites each stated count and revision label from
  the suite's checked-out commit. The check now fails a document with no revision label, labels
  that differ, and, when the suite checkout holds the labelled commit, a label whose date is not
  that commit's or whose commit ships another number of fixtures. `scripts/test_conformance_counts.sh`
  covers both, and that the Coverage paragraph does not list the acceptance the added fixture pins.
- `scripts/check_pointers.py` passes a sentence naming the forge lab only when its caveat says
  what the lab signs: between "signs" or "signed" and "not an ATX credential" stand only the
  object signed, of up to eight words with no conjunction, clause opener, verb of judging or
  -ing form, then punctuation or a space and "which is", "that is", "it is", "this is", "is" or
  nothing, and punctuation or the end of the sentence follows the caveat. "The forge lab signs
  real ATX credentials and rejects anything that is not an ATX credential" passed, because the
  lab signed something before the caveat words; it now fails as `[lab]`, and so do "signs real
  credentials; it rejects anything that is not an ATX credential" and "signs a simplified
  object, not an ATX credential issuer". `scripts/test_pointers.sh` covers these cases and two
  sentences that pass. (#66)
- `CONTRIBUTING.md` has a section "License of contributions", which holds its statement that
  contributions are licensed under the Apache License 2.0, formerly a Ground rules item, and a
  section "Sign your work": every commit of a contribution carries a `Signed-off-by:` line by
  which the contributor certifies the Developer Certificate of Origin 1.1, quoted there. No
  contributor license agreement is asked for, and the code license does not license the
  project's names and logos.
- The remaining atx-conformance work for #44 is recorded at its size. Earlier entries recorded
  it as the six fixtures that §12 Coverage excepts: they declare `atcVersion` 1.1, carry Ed25519
  signatures only and pin ACCEPT, and the suite would regenerate them with an ML-DSA-65 entry.
  That counts only the fixtures whose pinned verdict the required-suites rule changes. Moving the
  suite's vendored schema to this repository's schema, which the suite also needs, fails 12 or
  13 fixtures, not six. Copied over that copy at 2ac8f91, the schema fails 13 of the suite's 25
  fixtures (`summary: 12 pass, 13 fail (25 fixtures)`): the twelve Ed25519-only fixtures that
  declare 1.1, four pinned ACCEPT and eight pinned REJECT, and `v1_1-hybrid-pq-only`, which lacks
  the Ed25519 signature. The move fails 12 if the suite's schema check expects the refusal of
  `v1_1-hybrid-pq-only`, which pins REJECT, and 13 if it does not. Each of the twelve needs an
  ML-DSA-65 entry, or the check must expect its refusal. Regenerating the six that pin ACCEPT
  leaves the schema refusing the rest. The fixtures, the vendored schema and the suite's schema
  check are in atx-conformance and are not part of this change. No normative text changes. (#44)
- `core.md` §1.3a.2 rule 6 says the entries of `scanSummary.techniques` are unique, as the
  schema's `uniqueItems` requires, and that a list repeating an ID is invalid and makes the
  credential non-conforming. It reconciles that with the sentence that a verifier does not
  deduplicate: removing a repeated ID would sign a list other than the one the credential
  carries, and uniqueness binds the issuer (§12), so a verifier MUST NOT reject a credential for
  a repeated ID, as rule 1 already says for the schema's other value constraints. Rule 1 names
  the technique IDs of rule 6 beside those constraints.
- `core.md` §1.3 step 2 makes the seven-day lifetime a verifier rule: a verifier MUST reject as
  `EXPIRED` an ATX whose `expiresAt` lies more than the seven-day credential TTL of §1.2 plus the
  family clock-skew bound of ATP §10.2 (604,860 seconds with the 60-second bound) after its
  `issuedAt`, whatever its clock reads. Step 2 already expired an ATX at the earlier of
  `expiresAt` and `issuedAt` plus the TTL, so a credential issued to live a year was accepted for
  its first seven days; it is now rejected outright. The skew allowance admits a lifetime up to
  that sum and does not extend the validity window. §3.2 step 2, the expiry row of
  `scalability.md` §2.1 and the `issuedAt` and `expiresAt` descriptions of
  `schemas/atx-credential-v1.1.schema.json` state the bound; a schema cannot compare two
  date-times, so the schema adds no constraint. Every atx-conformance fixture other than
  `expired` and `expired-beyond-skew` carries `expiresAt` `2099-12-31T23:59:59Z` beside an
  `issuedAt` in 2026, so the §12 Coverage paragraph states that the bound rejects each of them,
  that the requirement text governs for them until the suite regenerates them within seven days
  and adds a fixture that pins the rejection, and the Conformance suite paragraph no longer
  requires a pinned verdict the bound overrides; the Verifier clock paragraph no longer says step 2 rejects no
  fixture that pins ACCEPT. The fixtures and reference verifiers live in atx-conformance and are
  not part of this change.

- The warm cache verification bound is stated per implementation class. It was "under 5 ms"
  for every verifier, but the Python reference verifier measures 5.76 ms per hybrid
  verification and the Go one 0.20 ms. `README.md`, `core.md` §1.3, the §3 plane table and §3.2
  step 8, and `docs/use-cases.md` now say a native implementation verifies within 5 ms, that the
  Go reference verifier measures about 0.2 ms, and that the pure-Python one measures about 6 ms,
  above the bound. `scalability.md` §2.1 calls its step table the budget of a native
  implementation and adds a table of the measured figure for each reference verifier. The
  ML-DSA-65 "about three milliseconds" of `core.md` §1.3 step 5 and §3.2 step 5 is now that
  native budget. `scripts/check_latency.py` reads "within" and "at most" as bounds, and its new
  `[class]` rule fails a paragraph, list item or table row that states a warm cache bound
  without the word "native"; `scripts/test_latency.sh` has 26 cases, up from 20. The benchmarks
  behind these figures, and a CI job that prints the hardware they ran on, belong in
  atx-conformance and are not part of this change.

- The stated conformance-suite count follows the suite to **57** fixtures: atx-conformance added
  three at fc3f060 (`v1_1-scan-summary-case-variant-member`, `v1_1-scan-summary-extra-member`,
  `v1_1-scan-summary-extra-member-signed`), five at 1ba85c3 (`v1_1-two-authority-cosignature`
  and the four that carry its credential with signatures made by the keys of one authority:
  `v1_1-cosigner-named-not-signed`, `v1_1-one-authority-threshold-keys`,
  `v1_1-one-key-under-two-dids`, `v1_1-own-key-labelled-as-cosigner`) and five at f7f826e (the
  `v1_1-crl-*` fixtures, each `v1_1-baseline-valid-hybrid` under a verifier state that holds or
  requires a revocation list). `README.md` carried the verifier's summary line for 44,
  `docs/conformance.md` "44 fixtures" and "44 of 44 PASS", and §12 "44 fixtures"; each now
  states 57, and both fixture enumerations describe the thirteen. `v1_1-two-authority-cosignature`
  declares `atcVersion` 1.1, carries Ed25519 signatures only and pins ACCEPT, so the required-suites
  rule of §1.3 step 5 rejects it: the Coverage paragraph names it beside the other five such
  fixtures, and the pinned-verdict requirement now excepts six. The Issuer paragraph said every
  fixture carries signatures from a single authority, that all but `wrong-issuer` assert
  `trustLevel` 4, and that seven fixtures carry an ML-DSA-65 signature; it now names
  `v1_1-two-authority-cosignature` as the exception, the five `trustLevel` 3 fixtures, and twelve.
  The Coverage paragraph said no fixture carries signatures from more than one authority and the
  fixture format has no field for the required trust level; it now says the five step 7 fixtures
  set `requiredTrustLevel` 3 but are rejected by §1.3 step 5 before step 7 runs, so step 7 stays
  listed. It says every fixture that gives a revocation list keys its entries by `agentId`, and
  that three `v1_1-crl-*` fixtures pin `REVOCATION_UNKNOWN` for a list's `issuedAt` or
  `nextUpdate`, or for a required list that is not held, which step 6 as written does not state.
  The suite's `notCovered` list gained an item citing a `core.md` §1.6 for resource attestation
  statements; this document has no §1.6, and the Coverage paragraph now says so, which names §1.6
  there as the family check `notcovered-index-agrees-with-spec` and
  `scripts/check_coverage_index.py` require, and the copy of the suite's `notCovered` list in
  `scripts/test_coverage_index.sh` gains that item. Against atx-conformance at 8e6d653 the Go reference
  verifier reports `summary: 57 pass, 0 fail (57 fixtures)`, and
  `scripts/check_conformance_counts.py`, `scripts/check_coverage_index.py`,
  `scripts/check_schema_refusals.py` and `scripts/check_revocation_fixture_key.py` pass. The one
  change to normative text is the number of fixtures the pinned-verdict requirement excepts, five
  to six, which the required-suites rule already decided; no rule changes.
- `scripts/check_purpose_fold.py --suite` reads a `case r == '<rune>':` row of `foldKey` that is
  code when a block comment or a string literal that holds the text of such a row, or another
  such row, comes before it on its line. A match of a row runs on to the `b.WriteRune(` call of
  the next line that is not blank, and the check searched again from the end of each match, so it
  did not read a row that started inside a match that began earlier on its line. For a
  `verify.go` whose `foldKey` holds `case r == '\u017f':` followed by `b.WriteRune('s')`, then
  the line `/* case r == '\u212a': */ case r == '\u212a':` followed by `b.WriteRune('s')`, a
  file that `go vet` accepts, the check printed its pass line naming `U+017F to s` and exited 0
  with the `core.md` of this tree; it now reports `[unnamed]` for U+212A with `s` at
  `core.md:211` and exits 1. With `\u00b5` in place of the first `\u212a`, the check also
  exited 0; it now exits 1 with the same `[unnamed]` line, and no line names U+00B5. Each search
  after a match now starts just after the start of that match. `scripts/test_purpose_fold.sh`
  adds 12 cases and runs 61: a row in code after a block comment that holds a row for U+212A,
  against a scratch `core.md` and against the delivered one, after a block comment that holds a
  row for U+00B5, after an interpreted or a raw string that holds a row for U+212A, and after
  another row in code. On Python 3.9.6, 3.13.12 and 3.14.3, each under bash 3.2.57 and 5.3.9,
  every case passes. With the check of 819efd0, 11 of the added cases fail on Python 3.14.3. (#177)
- `scripts/check_purpose_fold.py --suite` reads only the `case r == '<rune>':` rows of `foldKey`
  that are code. It read rows in comments and string literals too, and the last row for a
  character replaced the earlier ones, so a row in a comment could replace the row the code runs.
  For a `verify.go` whose `foldKey` holds a row that maps U+212A to `s` and the U+017F row, then,
  after the loop, a block comment that holds a row that maps U+212A to `k`, the check printed its
  pass line naming `U+212A to k` and exited 0 with the `core.md` of this tree; it now reports
  `[unnamed]` for U+212A with `s` at `core.md:211` and exits 1. A block comment or a raw string
  that holds a row for U+00B5 no longer fails as `[unnamed]` for U+00B5. A row is now read only
  when its `case`, `r ==`, colon, `b.WriteRune(` and closing parenthesis are outside comments and
  string literals, and its two quoted runes are each one rune literal of the source.
  `scripts/test_purpose_fold.sh` adds 8 cases and runs 49. On Python 3.9.6, 3.13.12 and 3.14.3,
  each under bash 3.2.57 and 5.3.9, every case passes. With the check of 493b27c, the 8 added
  cases fail on Python 3.14.3. (#175)
- `scripts/check_purpose_fold.py --suite` reads `foldKey` up to the `}` that closes its body. It
  took the function to end at the first line after `func foldKey(` that starts with `}`, so a raw
  string or a block comment inside `foldKey` that holds such a line ended it there, and the
  `case r == '<rune>':` rows below that line were not read. For a `verify.go` whose `foldKey` holds
  the U+212A and U+017F rows, then a `const` set to a raw string whose second line is `}`, then a
  second loop whose switch holds a `case r == '<rune>':` row for U+00B5, its rune written as a `\u`
  escape, followed by `b.WriteRune('m')`, a file that `gofmt -l` does not list, the check printed
  its pass line and exited 0 with the `core.md` of this tree; it now reports `[unnamed]` for U+00B5
  at `core.md:211` and exits 1. The function now starts at the first line that starts with
  `func foldKey(` outside comments and string literals, and a brace in a comment, a string literal
  or a rune literal, or of an `interface` or `struct` type in the signature, does not open or close
  its body. A `foldKey` written on one line no longer takes in the rows of the function after it,
  and fails as `[suite]` when it holds no row of the form the check reads; a `func foldKey` with no
  `{` that opens its body on the line its signature ends on, or with no `}` that closes its body,
  fails as `[suite]`, naming the line of `func foldKey` in `verify.go`.
  `scripts/test_purpose_fold.sh` adds 14 cases and runs 41. On Python 3.9.6, 3.13.12 and 3.14.3,
  each under bash 3.2.57 and 5.3.9, every case passes. With the check of 0a43641, 9 of the added
  cases fail on Python 3.14.3. (#172)
- `scripts/check_purpose_fold.py` looks for the letter a code point outside ASCII folds to within
  80 characters after the code point and before the next U+ that four hex digits follow, the U
  and the digits in either case, so a letter in backticks after the next code point counts only
  for that code point. The `s` of the U+017F clause of `core.md` starts 65 characters after the
  first U+212A (`core.md:228-229`), so with `--suite` pointed at a tree whose `foldKey` maps
  U+212A to `s` and U+017F to `s`, the check passed and printed `core.md names ASCII A to Z and
  U+017F to s, U+212A to s`. It now exits 1 with `core.md:211 [unnamed]` for U+212A with `s`, and
  the `[unnamed]` line ends `within 80 characters after it and before the next code point`. With
  a `foldKey` that maps U+212A to `k` and U+017F to `s`, and without `--suite`, the check passes on
  this tree; with one that maps U+212A and U+017F to `k`, it exits 1 with `[unnamed]` for U+017F,
  before and after this change. `scripts/test_purpose_fold.sh` adds 8 cases and runs 27: a
  `foldKey` that maps U+212A to `s`, against a scratch `core.md` and against the delivered one,
  one that maps U+017F to `k`, against the delivered one, and a `core.md` whose fold paragraph
  gives u+212a the letter `s` and u+017f the letter `k`. The 27 cases pass on Python 3.9.6,
  3.13.12 and 3.14.3; with the check of 0a43641, 5 of the added cases fail. (#171)
- `core.md` §1.3a.2, Member names, names the two folds outside ASCII that the duplicate-member
  rule inside `declaredPurpose` applies: two member names of one object are a duplicate, and the
  credential a `PARSE_ERROR`, when they are equal once each ASCII letter `A` to `Z` is replaced
  by its lower-case letter, each U+212A KELVIN SIGN by `k` and each U+017F LATIN SMALL LETTER
  LONG S by `s`. The paragraph says these three replacements are the whole fold, that the fold
  reads no Unicode case table, and gives `statement` and `ſtatement` as an example pair. §1.5.5,
  "The declaration never rejects", cites that fold where it said "differ only in ASCII letter
  case". The rule named the ASCII fold alone, while the atx-conformance reference verifiers fold
  the two other letters too (`foldKey` at `verifiers/go/verifier/verify.go:979`, and
  `_fold_key` at `verifiers/python/verify.py:392`, whose docstring states the same table, at
  88615df). At 88615df the Go verifier rejects as `PARSE_ERROR` (duplicate member)
  `fixtures/v1_1-declared-purpose-valid.json` with a member `ſtatement`, or `taskScopes` with
  its `k` written as U+212A, added to `atx.declaredPurpose`, and rejects the control member
  `xstatement` as `SIGNATURE_INVALID`; a verifier written from `core.md` alone had no rejection
  ground for such a credential re-signed over its JCS(TBS). (#169)
- `core.md` section 2 says that two coordination issues were opened on a2aproject/A2A for the
  AIP + ATP + ATX spec set, and how each was closed: #1876 on 2026-06-15 as a duplicate of #1885,
  and #1885 on 2026-06-23, when it was converted to a discussion after a comment called it
  open-ended exploration rather than an actionable change to the A2A specification or SDKs. The
  paragraph said "The coordination issue we opened for that set, #1876, was closed as not planned
  on 2026-06-15.", which presented #1876 as the only coordination issue for the set and its
  closure as the outcome of the coordination. GitHub records that closure as not planned, and the
  comment posted when #1876 was closed says it is closed as a duplicate of #1885. The entry for
  #164 below repeats the earlier description of #1876. The paragraph uses no BCP 14 key word, and
  section 2 constrains implementations only where it uses one (`core.md`, Conventions and
  terminology), so no normative text changes. (#166)
- The stated conformance-suite count follows the suite to **44** fixtures: atx-conformance added
  one v1.0 fixture at 3b08dca. `fixtures/expired-beyond-skew.json` is
  `fixtures/baseline-valid.json` with its `expiresAt` moved to `2026-05-23T23:58:59Z`, 61 seconds
  before the verifier clock the fixture pins, `2026-05-24T00:00:00Z`, and its one Ed25519
  signature made over that `expiresAt`. It pins REJECT as `EXPIRED`: 61 seconds is one second past
  the 60-second family clock-skew bound of ATP §10.2 within which §1.3 step 2 evaluates expiry, so
  the credential is expired at every tolerance the bound allows. `README.md` carried the
  verifier's summary line for 43, `docs/conformance.md` "43 fixtures" and "43 of 43 PASS", and §12
  "43 fixtures"; each now states 44. The fixture joins both fixture enumerations beside the
  `expired` fixture, whose `expiresAt` is 508 days before that clock: §12 lists expiry at 508 days
  and at 61 seconds past `expiresAt`, and `docs/conformance.md` names `expired-beyond-skew` after
  `expired`. It carries one Ed25519 signature from one authority, asserts `trustLevel` 4 and pins
  `2026-05-24T00:00:00Z` as the verifier's clock, so the Issuer, verifier-clock and Coverage
  paragraphs of §12 hold as written. Against atx-conformance at 3b08dca both reference verifiers
  report `summary: 44 pass, 0 fail (44 fixtures)` and reject the fixture as `EXPIRED`; with the
  fixture's clock moved to `2026-05-23T12:00:00Z` the Python reference verifier accepts it, and
  with its `expiresAt` also moved one second later that verifier rejects it as
  `SIGNATURE_INVALID`. No normative text changes. (#167)
- The stated conformance-suite count follows the suite to **43** fixtures: atx-conformance added
  two v1.0 fixtures at f5f488a. `fixtures/foreign-did-method-valid.json` is
  `fixtures/baseline-valid-hybrid.json` re-signed with its `agentDid` and `publisherDid` named
  under `did:web` while its `issuerDid` stays `did:opena2a:authority:opena2a.org`, and pins
  ACCEPT; `fixtures/foreign-did-method-altered-after-signing.json` is that credential with its
  `agentDid` changed after signing, and pins REJECT as `SIGNATURE_INVALID`. `README.md` carried
  the verifier's summary line for 41, `docs/conformance.md` "41 fixtures" and "41 of 41 PASS", and
  §12 "41 fixtures"; each now states 43, and the two fixtures join both fixture enumerations as
  the last entries of the v1.0 set. Each of the two carries an Ed25519 and an ML-DSA-65 signature
  from one authority, asserts `trustLevel` 4 and pins `2026-05-24T00:00:00Z` as the verifier's
  clock, so the Issuer paragraph of §12 now says that seven fixtures, not five, carry an ML-DSA-65
  signature; the rest of that paragraph and the verifier-clock and Coverage paragraphs hold as
  written. Against atx-conformance at f5f488a both reference verifiers report
  `summary: 43 pass, 0 fail (43 fixtures)`, accept the first fixture and reject the second as
  `SIGNATURE_INVALID`. No normative text changes.
- `core.md` section 2 no longer says ATP is pushed into the A2A specification with A2A pull
  request 1496 already in flight. The sentence read "We push ATP into A2A spec as the trust binding
  A2A is missing today (PR 1496 already in flight)." It now says that ATP is intended to be
  proposed to A2A as that trust binding and that no A2A pull request proposes it yet; that
  a2aproject/A2A#1496 is a separate identity and trust framework proposal that names neither ATP
  nor ATX; that a2aproject/A2A#1850, a roadmap document, links ATP and ATX only as a spec set
  tracked separately; and that a2aproject/A2A#1876, the coordination issue opened for that set,
  was closed as not planned on 2026-06-15. Neither version of the paragraph uses a BCP 14 key
  word, and section 2 constrains implementations only where it uses one (`core.md`, Conventions
  and terminology), so no normative text changes. (#164)
- `scripts/check_tbs_numbers.py --suite` and `scripts/check_tbs_timestamps.py --suite` name the
  vector file, not `expected.canonicalHex`, when the file is what could not be read. With Python
  3.14.3, a vector file that holds the text `not json` printed
  `jcs-vectors/vectors/<name>.json [vector] cannot read expected.canonicalHex as JSON: Expecting
  value: line 1 column 1 (char 0)`, a vector file of the two bytes 0xff 0xfe the same lead with a
  codec error, and a `*.json` path that is a directory the same lead with `[Errno 21] Is a
  directory`. Each now prints `cannot read the file as JSON: ...`, the words each check already
  printed for a vector file nested deeper than `json.loads` reads; the check exits 1 and the vector
  after it is still read. The line says `cannot read expected.canonicalHex as JSON: ...` when the
  file is JSON and that value is not hexadecimal, its bytes are not UTF-8 or its text is not JSON,
  and for a JSON file that does not hold that value as a string, as with `{}`, `[]`,
  `{"expected": {}}` and `{"expected": {"canonicalHex": 7}}`. `scripts/test_tbs_numbers.sh` adds 7
  cases and runs 142, and `scripts/test_tbs_timestamps.sh` adds 7 and runs 92. On Python 3.9.6,
  3.13.12 and 3.14.3 every case passes or is skipped. With the checks of b019390, 4 of the added
  cases in each file fail on Python 3.14.3. (#160)
- `scripts/check_revocation_fixture_key.py --suite` reports a fixture nested deeper than
  `json.loads` reads on one failure line that names the fixture, as `scripts/check_tbs_numbers.py`
  reports a jcs-vector nested that deep, instead of stopping with a `RecursionError` traceback.
  With a suite whose `fixtures/` held one file, an array nested 232,474 deep, the check stopped
  with a traceback of 21 lines on Python 3.14.3 on macOS arm64 and of 16 lines on Python 3.9.6,
  and exited 1. It now prints `fixtures/<name>.json [fixture] cannot be read as JSON: it nests
  arrays or objects deeper than the json module of this Python can read`, followed by Python's
  reason in parentheses, exits 1, and still reads the fixtures after it; for that suite the
  `[missing]` line that no fixture gives the verifier a revocation list follows it, as it follows
  a fixture that is not JSON. `scripts/test_revocation_fixture_key.sh` adds 4 cases and runs 24,
  one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite checkout: a fixture of arrays
  and one of objects, each nested twice as deep as `json.loads` reads, the first beside a fixture
  whose revocation list is still reported and the second alone in its suite, each with a one-line
  count. The depth is found by bisection, as `scripts/test_tbs_numbers.sh` finds it, and the
  cases are skipped where `json.loads` reads 2,000,000 levels. On Python 3.9.6, 3.13.12 and
  3.14.3 every case passes or is skipped. With the check of b019390, the 4 added cases fail on
  each of them. (#159)
- `scripts/check_coverage_index.py --suite` reports a `conformance.json` whose arrays or objects
  nest deeper than `json.loads` reads on one failure line, as `scripts/check_tbs_numbers.py`
  reports a jcs-vector nested that deep, instead of stopping with a `RecursionError` traceback.
  With Python 3.14.3 on macOS arm64, a `conformance.json` of 232,438 nested arrays stopped the
  check with a 19-line traceback and exit 1; it now prints
  `conformance.json [notCovered] cannot be read as JSON: it nests arrays or objects deeper than
  the json module of this Python can read`, followed by Python's reason in parentheses, and
  exits 1. `scripts/test_coverage_index.sh` adds 2 cases and runs 14, one of them skipped unless
  `ATX_CONFORMANCE_SUITE` names a suite checkout: a `conformance.json` nested twice as deep as
  the deepest array `json.loads` reads here, which must fail naming the file with no traceback
  and one failure line. On Python 3.9.6 and 3.14.3 every case passes or is skipped; with the
  check of b019390, both added cases fail on each. (#158)
- `scripts/check_tbs_timestamps.py --suite` reports a jcs-vector nested deeper than
  `json.loads` reads, or one whose TBS holds a timestamp member inside arrays nested deeper than
  the check's walk follows, on one failure line that names the vector file, as
  `scripts/check_tbs_numbers.py` does, instead of stopping with a `RecursionError` traceback.
  With Python 3.14.3 on macOS arm64, a vector whose `expected.canonicalHex` is
  `{"issuedAt": X}`, with X the string `"2026-01-01T00:00:00Z"` inside 3,000 nested arrays,
  stopped the check in its walk of the TBS with a 20-line traceback; with Python 3.9.6, the same
  vector, and one with X inside 110,000 nested arrays, stopped it in `json.loads` with a 14-line
  traceback; each exited 1. The first now prints
  `jcs-vectors/vectors/<name>.json [vector] expected.canonicalHex nests deeper than the check can
  walk`, the second `jcs-vectors/vectors/<name>.json [vector] cannot read expected.canonicalHex
  as JSON: it nests arrays or objects deeper than the json module of this Python can read`, or
  `cannot read the file as JSON: ...` when the vector file itself is nested that deep. Each is
  followed by Python's reason in parentheses, the check exits 1, and the vectors after it are
  still read. The value a vector holds at a timestamp member is now shown cut to 60
  characters, as the check shows schema values: with Python 3.14.3, an `issuedAt` of 100,000
  objects each nested in the one before stopped `json.dumps` with a traceback. The values are
  all found before any is reported, so a vector the walk cannot finish reports no other failure.
  `scripts/test_tbs_timestamps.sh` adds 8 cases and runs 85, one of them skipped unless
  `ATX_CONFORMANCE_SUITE` names a suite checkout: a vector file and an `expected.canonicalHex`
  nested twice as deep as `json.loads` reads, an `issuedAt` inside arrays nested twice the
  recursion limit deep, and an `issuedAt` of objects nested 100 short of the deepest array
  `json.loads` reads, each beside a second vector whose failure is still reported, and each with
  a one-line count. The depths are taken as `scripts/test_tbs_numbers.sh` takes them, and the
  walk cases are skipped where `json.loads` reads no value nested that deep, as on Python 3.9.6.
  On Python 3.9.6, 3.13.12 and 3.14.3 every case passes or is skipped. With the check of
  624f0fc, 8 of the added cases fail on Python 3.14.3, 7 on 3.13.12 and 5 on 3.9.6. (#155)
- `docs/use-cases.md`: the command block of the use case "Your identity team asks where ATX sits
  beside what it runs" starts with `git clone https://github.com/opena2a-standards/atx-conformance`,
  as the block of the use case before it does. Without that line, run in a fresh shell from an
  empty directory, its `cd` failed and `go run` then exited 1 with `go.mod file not found`; run in
  the shell that the block before it leaves in `atx-conformance/verifiers/go`, its `cd` printed an
  error line that the quoted output does not show. Run either way against atx-conformance at
  88615df, its `go run` line now prints the output the section quotes; in the second shell the
  block first makes a second clone inside the first. (#150)
- `core.md` §12: the Coverage paragraph names five atx-conformance fixtures that declare
  `atcVersion` 1.1, carry Ed25519 signatures only and pin ACCEPT, the four it named and
  `v1_1-declared-purpose-integer-signed`, which atx-conformance added at 579e811, and the
  Conformance suite paragraph excepts the five from its pinned-verdict requirement. The
  required-suites rule of §1.3 step 5 rejects each of them as `SIGNATURE_INVALID` for declaring no
  ML-DSA-65 entry, so with four named, §12 required the pinned ACCEPT for that fixture while §1.3
  step 5 rejects it. At 88615df, 5 of the suite's 41 fixtures pin ACCEPT on an `atcVersion` 1.1
  credential that declares no ML-DSA-65 entry. (#149)
- `scripts/check_conformance_counts.py` also checks the fixtures `core.md` §12 excepts from the
  pinned-verdict requirement against the suite. It reads each fixture's `atx.atcVersion`, the
  algorithm of each `atx.signatures` entry and `expected.verifyResult`, and fails when a fixture
  that pins ACCEPT on an `atcVersion` 1.1 credential that declares no ML-DSA-65 entry is not named
  in backticks in a sentence of the Coverage paragraph that names the required-suites rule or says
  "excepts"; when a name in those sentences is not such a fixture of the suite; when a number of
  them stated in those sentences or in the sentence of the Conformance suite paragraph that says
  "excepts" ("other than the five that", "Five fixtures", "each of the five") differs from the
  number the suite ships; when the Conformance suite paragraph excepts none of them while the
  suite ships one; or when a fixture cannot be read as JSON. The conformance counts workflow runs
  the check against atx-conformance at main, so a fixture of that kind the suite adds makes the
  check exit 1 there until §12 names it. Against the `core.md` of 32da8ab and atx-conformance at
  88615df the check names `v1_1-declared-purpose-integer-signed` and the three numbers of §12
  that state four, and exits 1; on this tree it exits 0. `scripts/test_conformance_counts.sh`
  adds 22 cases and runs 45, one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite
  checkout. (#149)
- `core.md` §1.3a.2, Member names, states that inside `declaredPurpose` the strict parse of §1.3
  step 1 treats as a duplicate member two members of one object, at any depth, whose names are
  equal once ASCII letters `A` to `Z` are replaced by their lower-case letters (`category` and
  `Category`): a verifier rejects such a credential as `PARSE_ERROR` even when the signature
  covers both names, and an issuer does not emit one. §1.5.5 names this beside the duplicate-member
  and number-form outcomes it lists inside `declaredPurpose`. Before this, the paragraph compared
  names code point for code point and said the signature covers every name `declaredPurpose`
  holds, and did not say whether such a pair is a parse error. (#147)
- `core.md` §1.3 step 5, the required-suites bullet, names where its rule comes from: §1.1, which
  requires an ML-DSA-65 signature, and the sentence of §13, Cryptographic agility, that rejects an
  `atcVersion` 1.1 credential declaring none. It says the rule is not a requirement of the family
  signature gate (AAP §9.4), so a verifier checks it in addition to the gate. The bullet called
  such a credential a signature failure "under the family signature gate (§13, Cryptographic
  agility)", while §13 states the gate as requiring each declared entry to verify and a verifying
  Ed25519 entry beside an ML-DSA-65 entry, and not that an ML-DSA-65 entry be declared. The
  rejection, its `SIGNATURE_INVALID` code, the check on the declared set and the `PARSE_ERROR` and
  `EXPIRED` that precede it are unchanged, and no BCP 14 statement is added or removed.
  `scripts/check_pointers.py` requires the bullet to cite §1.1 and §13 (`[pointer]`), and each
  sentence of it that names the family signature gate or AAP §9.4 to say "not" and state no
  rejection (`[gate]`); against the `core.md` of 32da8ab it reports both at line 143 and exits 1,
  and on this tree it passes with 18 sections. A list item's section now also ends at a nested list
  item, as the script's description says, so the threshold bullet after the required-suites bullet
  is not read as part of it; the 17 sections the script read before are unchanged.
  `scripts/test_pointers.sh` adds 9 cases and runs 79. (#146)
- `scripts/check_tbs_timestamps.py`, `scripts/check_tbs_member_names.py` and
  `scripts/check_profile_forms.py` report a credential schema nested deeper than `json.loads`
  reads, and `check_tbs_timestamps.py` and `check_profile_forms.py` one nested deeper than their
  walk of the schema follows, on one line that names the schema file, as
  `scripts/check_tbs_numbers.py` does, instead of stopping with a `RecursionError` traceback.
  With Python 3.14.3 on macOS arm64, a schema whose
  `properties.revokedAt` is 5,000 object schemas, each nested in the one before through
  `properties` (`{"type": "object", "properties": {"a": ...}}`, innermost `{}`), stopped
  `check_tbs_timestamps.py` and `check_profile_forms.py` in their walk of the schema with a 24-line
  traceback; with Python 3.9.6, a schema whose `properties.issuedAt` is `{"$ref": X}`, with X an
  array nested 110,000 deep, stopped each of the three checks in `json.loads` with a 12-line
  traceback; each exited 1. The first now prints `schemas/atx-credential-v1.1.schema.json cannot
  be read as a JSON Schema:` and
  `` `revokedAt.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a.a...` nests deeper than the check can
  walk ``, the member where the walk stopped cut to 60 characters; the second prints
  `schemas/atx-credential-v1.1.schema.json cannot be read as JSON: it nests arrays or objects
  deeper than the json module of this Python can read`. Each is followed by Python's reason in
  parentheses and exits 1. The delivered tree still passes each check.
  `scripts/test_tbs_timestamps.sh` adds 4 cases and runs 77, one of them skipped unless
  `ATX_CONFORMANCE_SUITE` names a suite checkout, `scripts/test_profile_forms.sh` adds 4 and runs
  64, and `scripts/test_tbs_member_names.sh` adds 3 and runs 63: a schema nested deeper than
  `json.loads` reads, with a one-line count, in each file; schemas nested twice the recursion limit
  deep, which fail naming the member, with a one-line count, in the first two; and, in the third,
  the same schemas at a key the TBS leaves out, which pass, as the check reads only the `$ref`
  chain of each TBS key's own node. The cases take their depths as `scripts/test_tbs_numbers.sh`
  does, and the ones nested twice the recursion limit deep are skipped where `json.loads` reads no
  schema nested that deep, as on Python 3.9.6. On Python 3.9.6, 3.13.12 and 3.14.3 every case of
  the three files passes or is skipped. With the checks of 32da8ab, 4 of the added cases fail in
  `test_tbs_timestamps.sh` and in `test_profile_forms.sh` and 2 in `test_tbs_member_names.sh` on
  Python 3.13.12 and 3.14.3, and 2 in each file on 3.9.6. (#144)
- `core.md` §2 item 2, the DID method `did:opena2a`, cites `did-method-opena2a`
  Sections 3.1 and 3.1.1 for the `did:opena2a` string form, its ABNF and the unescaped form that
  signed ATX artifacts carry, and does not restate them. (opena2a-standards/did-method-opena2a#24)
- `sovereign-federation.md` §3.2 names the community root in its example trust list by the
  registry DID, `did:opena2a:registry:opena2a.org`, in place of `did:opena2a:authority:opena2a.org`,
  and §4.2 writes the same DID at element 0 of the mediated-path `issuerChain`, so the two sections
  name one root and a credential built as §4.2 describes verifies under the §3.2 list (`core.md`
  §1.3 step 4: a chain DID that is not a trusted issuer contributes no eligible key). The
  `chain-order` rule of `scripts/check_mediation.py` counts `did:opena2a:registry:opena2a.org` as a
  root form beside `did:opena2a:authority:opena2a.org` and the bare `opena2a.org`, so a chain that
  names the registry DID after another authority fails the rule instead of passing as a chain
  without the root; `scripts/test_mediation.sh` covers that case and a registry-first chain.
  (opena2a-standards/did-method-opena2a#20)
- The stated conformance-suite count follows the suite to **41** fixtures: atx-conformance added
  five v1.1 `declaredPurpose` fixtures, `fixtures/v1_1-declared-purpose-integer-*.json`, at
  579e811. `README.md` carried the verifier's summary line for 36, `docs/conformance.md` "36
  fixtures" and "36 of 36 PASS", and §12 "36 fixtures"; each now states 41. Both reference
  verifiers report `summary: 41 pass, 0 fail (41 fixtures)` against atx-conformance at 2328506.
  The fixture enumerations of `docs/conformance.md` and §12 are unchanged.
- `core.md` §13, Cryptographic agility: an `atcVersion` 1.1 credential that declares no ML-DSA-65
  entry is a signature failure (`SIGNATURE_INVALID`), whether or not the entries it declares
  verify. `atcVersion` 1.0, frozen legacy (§14), is not constrained. The reference verifiers and
  fixtures in atx-conformance are not part of this change. (#44)
- `core.md` §1.3 step 5 names the required-suites check under `atcVersion` 1.1, in a sub-bullet
  before the threshold bullet: the check is on the declared set, not the verified set, and a
  `PARSE_ERROR` (step 1) or `EXPIRED` (step 2) precedes it. (#44)
- `core.md` §1.5.5 and §12: a verifier never rejects a credential for what a present
  `declaredPurpose` declares, a sub-field missing or outside §1.5.2 or §1.5.3 and the subset rule
  of §1.5.2 included; the strict parse of §1.3 step 1 (a duplicate object member at any depth is a
  `PARSE_ERROR`) and the signing-form rules of §1.3a.2 (a number outside the integer form and range
  of rule 3 is `SIGNATURE_INVALID`) still apply to the object. That subset rule binds the issuer:
  a conforming issuer MUST NOT emit a `declaredPurpose` whose `capabilityJustification` has a key
  outside the credential's `capabilities`, and checks it before signing. The reference verifiers
  and fixtures in atx-conformance are not part of this change. (#51)
- `core.md` §12: the Coverage paragraph names the four atx-conformance fixtures that declare
  `atcVersion` 1.1, carry Ed25519 signatures only and pin ACCEPT (`v1_1-baseline-valid`,
  `v1_1-declared-purpose-empty-whitespace`, `v1_1-declared-purpose-valid` and
  `v1_1-no-transparency-log-index`), which §1.3 step 5 and §13 now reject for declaring no
  ML-DSA-65 entry; until the suite regenerates them the requirement text governs for them, and the
  pinned-verdict requirement of the Conformance suite paragraph excepts them. (#44)
- The stated conformance-suite count follows the suite to **36** fixtures. atx-conformance added
  `fixtures/v1_1-dotless-i-member.json` and `fixtures/v1_1-dotted-capital-i-member.json` at
  ecb603f, MUST-REJECT v1.1 credentials that each carry a member added after signing whose name is
  that of a member the credential carries with its `i` replaced by a letter outside ASCII:
  `ıssuedAt` (U+0131 LATIN SMALL LETTER DOTLESS I) beside `issuedAt`, and `İd` (U+0130 LATIN
  CAPITAL LETTER I WITH DOT ABOVE) beside `id`. §1.3a.2 names every member a v1.1 credential may
  hold and has a verifier reject a credential with a member of any other name as `PARSE_ERROR`. At
  6f600f5 it added four MUST-REJECT v1.1 credentials whose `behavioralProfile` was changed after
  signing: `fixtures/v1_1-behavioral-profile-case-variant-member.json` renames `observationDays`
  to `OBSERVATIONDAYS` and `fixtures/v1_1-behavioral-profile-extra-member.json` adds a fourth
  member, `riskLevel`, each in a credential signed with the baseline profile, while
  `fixtures/v1_1-behavioral-profile-member-outside-type.json` adds a profile whose
  `observationDays` is the JSON string `"14"` and `fixtures/v1_1-behavioral-profile-not-object.json`
  adds the JSON string `"sha256:ghi789"` as the profile, each to a credential signed with none.
  §1.3a.2 rule 1 makes each a signature failure (`SIGNATURE_INVALID`). `README.md` carried the
  verifier's summary line for 30; `docs/conformance.md` carried "30 fixtures" and "30 of 30 PASS";
  §12 carried "30 fixtures". Each follows the suite, and the six fixtures join both fixture
  enumerations: the two member-name fixtures beside the case-variant member fixture, and the four
  profile fixtures as the last entry of the `v1_1-*` family. Against atx-conformance at 6f600f5
  and at ea694e6 both reference verifiers report `summary: 36 pass, 0 fail (36 fixtures)`, and at
  ea694e6 both reject the two member-name fixtures as `PARSE_ERROR` and the four profile fixtures
  as `SIGNATURE_INVALID`. Each of the six carries one signature, an Ed25519 one, asserts
  `trustLevel` 4 and pins `2026-05-24T00:00:00Z` as the verifier's clock, so the Issuer and
  verifier-clock paragraphs of §12 hold for them as written: five fixtures still carry an ML-DSA-65
  signature. No normative text changes. (#138)
- `scripts/check_tbs_timestamps.py`, `scripts/check_tbs_member_names.py` and
  `scripts/check_profile_forms.py` follow a local `$ref` as RFC 6901 reads a JSON pointer written
  as a URI fragment, as `scripts/check_tbs_numbers.py` does since #131. Each split the `$ref` on
  `/` and looked each part up as an object member, without reading `~1` and `~0`, percent-decoding
  or indexing an array, and dropped the member under a `$ref` it could not follow without a
  message. With the schema of `issuedAt` moved to a `$defs` entry named `time/stamp` and
  `issuedAt` set to `{"$ref": "#/$defs/time~1stamp"}`, a valid pointer to it,
  `check_tbs_timestamps.py` exited 0 naming 2 date-time members (`behavioralProfile.generatedAt`,
  `expiresAt`); with `scanSummary` behind `"#/$defs/scan~1summary"`, `check_tbs_member_names.py`
  exited 0 naming 1 closed object (`behavioralProfile`); and with `behavioralProfile.generatedAt`
  behind `"#/$defs/gen~1at"`, `check_profile_forms.py` exited 0 naming 1 member
  (`observationDays`). The fragment is now percent-decoded as UTF-8, `~1` and `~0` in a reference
  token are read as `/` and `~`, and a token applied to an array names the element at that index
  when it is `0` or a decimal number with no leading zero, so on those trees the checks name 3, 2
  and 2, as on the delivered tree; a token such as `00` or `-`, or one past the end of the array,
  points at nothing. With `issuedAt`, `scanSummary` or `behavioralProfile.generatedAt` set to
  `{"$ref": "#/$defs/missing"}`, its check exited 0 without that member, and a `$ref` with a `~`
  not followed by `0` or `1`, or a `%` not followed by two hexadecimal digits, was looked up as
  written, so with a `$defs` entry of that name each check passed. A `$ref` the check cannot follow
  to a schema in this file (one that is not a string, does not start with `#/`, is not a JSON
  pointer as RFC 6901 writes one in a URI fragment, points at nothing or at a value that is not a
  schema, or leads back to itself) now stops it with exit 1 and a line that begins
  `schemas/atx-credential-v1.1.schema.json cannot be read as a JSON Schema:` and names the member,
  or the schema root, the `$ref` and why; each of the three `"#/$defs/missing"` trees prints one
  such line. `check_tbs_member_names.py` reads only the `$ref` chain of each TBS key's own node, so
  a `$ref` at a key the TBS leaves out is not read. In `check_tbs_timestamps.py` and
  `check_profile_forms.py` a recursive `$ref`, one to a pointer the walk already followed on the
  way to it, is not reported, and `check_tbs_timestamps.py` stops the walk where that pointer was
  first followed also when the `$ref` percent-encodes a letter of it. The delivered tree still
  passes each check. `scripts/test_tbs_timestamps.sh` adds 25 cases and runs 73, one of them
  skipped unless `ATX_CONFORMANCE_SUITE` names a suite checkout, and
  `scripts/test_tbs_member_names.sh` and `scripts/test_profile_forms.sh` each add 24 and run 60;
  on Python 3.9.6, 3.13.12 and 3.14.3 every case of the three files passes but that skip. With the
  checks of da5d2c9, 22 of the added cases fail in each file. (#137)
- `core.md` §13, Stolen credentials replay, names both forms in which a deployment binds an ATX
  presentation to its presenter, as AAP broker profile §6.8 defines them: on a network binding, a
  signature under the agent's AIP identity key, the key registered for the agent DID under AIP,
  since an ATX 1.1 credential carries no public key of the agent; on a local socket, the OS peer
  credentials of the presenting process, checked against the process identity the operator
  registered for that agent DID, with no key involved. It named only "a proof-of-possession
  channel (AIP identity keys)", which leaves out the local socket binding, where the broker
  profile binds the presenter with no key. No BCP 14 statement is added or removed: the
  paragraph's one MUST now names the form for each binding. The paragraphs of `README.md` and
  `docs/use-cases.md` that say where an ATX stops as a bearer artifact name the local socket form
  beside the AIP challenge and cite the same section. `scripts/check_pointers.py` checks that the
  three paragraphs cite AAP broker profile §6.8 and name both forms, AIP and peer credentials
  (`[binding]`), and `scripts/test_pointers.sh` adds 12 cases.
- `scripts/check_schema_refusals.py` names the `$ref` or `$dynamicRef` whose lookup failed when a
  fixture's validation reaches one that does not resolve, instead of searching the whole schema
  for one that names nothing in it. With Python 3.14.3 and jsonschema 4.26.0, that search ran
  inside the handler for the error jsonschema raised and resolved each reference against the base
  URI of the schema root. A schema with an array nested 1,200 deep in `$defs.aa.examples`, before a
  `$defs.zz` of `{"$ref": "#/$defs/nonexistent"}` that `scanSummary` reaches through its own
  `$ref`, stopped the check with a 78-line `RecursionError` traceback. With a `scanSummary` that
  declares its own `$id` and holds a `$ref` of `"#/$defs/x"` that resolves under it, beside a
  `trustLevel` of `{"$ref": "#/$defs/nonexistent"}`, the failure line named
  `$.properties.scanSummary['$ref']`. With a `$defs.unusedRef` of `{"$ref": "#/$defs/nonexistent"}`
  that nothing refers to, the `ValueError` jsonschema raises for a NaN `trustScore` under a
  `multipleOf` of 0.5 was reported as `[missing]`, naming `$['$defs'].unusedRef['$ref']`. The
  check's validator now looks a `$ref` or `$dynamicRef` up before jsonschema's code for it does,
  evaluates `unevaluatedItems` and `unevaluatedProperties` after the other keywords of their
  subschema, and is registered for the JSON Schema 2020-12 dialect while a fixture is validated,
  so it also validates a subschema that declares that `$schema`, such as the schema root where a
  `$ref` of `#` leads back to it. The first two schemas now fail as `[missing]` on one line that
  ends `$['$defs'].zz['$ref']: "#/$defs/nonexistent" does not resolve` and
  `$.properties.trustLevel['$ref']: "#/$defs/nonexistent" does not resolve`, and the NaN stops the
  check with jsonschema's `ValueError`, as it does without `$defs.unusedRef`. A lookup jsonschema
  makes itself, for `unevaluatedItems` or `unevaluatedProperties` or in a subschema that declares
  the `$schema` of another dialect, is reported by the reference that lookup was given, without a
  place. The repository's own tree still passes against the test's scratch suite.
  `scripts/test_schema_refusals.sh` adds 9 cases and runs 53, one of them skipped unless
  `ATX_CONFORMANCE_SUITE` names a suite checkout: a `$ref` that resolves under the `$id` of its
  subschema, which passes, and the same beside a `trustLevel` `$ref` to nothing; a `$ref` no
  fixture reaches before one a fixture reaches; the NaN under a `multipleOf` of 0.5; a `$ref`
  after an array nested twice the recursion limit deep, with a one-line count, skipped where
  `json.loads` does not read that depth; a `$ref` met under a `$ref` of `#`; and a `$ref` under a
  subschema that declares draft-07, with a one-line count. With the check of b769ad9, 5 of them
  fail. (#134)
- `scripts/check_tbs_numbers.py --suite` reports a `jcs-vectors` vector whose
  `expected.canonicalHex` holds `NaN`, `Infinity` or `-Infinity`, which RFC 8259 section 6 does
  not permit as JSON numbers, as a vector it cannot read as JSON. With Python 3.14.3, `json.loads`
  reads those tokens: a vector whose TBS is `{"trustLevel":NaN}` passed, as `abs(nan)` is not
  greater than 9007199254740991, and the check printed `TBS numbers ok` with exit 0, while
  `{"trustLevel":Infinity}` failed as a JSON number at `trustLevel` whose absolute value is greater
  than 9007199254740991. Each now fails with exit 1 as `[vector] cannot read
  expected.canonicalHex as JSON: NaN is not a JSON number (RFC 8259 section 6)`, naming the token
  it holds. The delivered tree still passes. `scripts/test_tbs_numbers.sh` adds 2 cases and runs
  135: on Python 3.13.12 and 3.14.3, 134 pass and 1 is skipped (`ATX_CONFORMANCE_SUITE` not set),
  and on 3.9.6 130 pass and 5 are skipped. The 2 cases are a vector whose TBS holds `NaN`, and
  vectors whose TBS holds `Infinity` and `-Infinity`, which are not reported as a JSON number.
  With the check of b769ad9, both fail. (#134)
- `core.md` §1.3a.2 states the member names of a v1.1 credential, in a new paragraph after the
  TBS exclusions: the members of the credential are exactly the TBS included keys and the
  excluded members, and the members of each `signatures` entry are exactly `algorithm`, `keyId`
  and `value`, compared code point for code point after JSON escapes are resolved. A verifier
  MUST reject a credential that has a member with any other name at its top level or in a
  `signatures` entry, whatever the member's value, at §1.3 step 1 (`PARSE_ERROR`), and an issuer
  MUST NOT emit one. §1.3 step 8 says that downstream use takes each value it acts on from the
  members the verifier read by their exact names, and that a relying party MUST NOT act on a
  value it obtains by decoding the credential's JSON again. JSON decoders differ in which names
  they treat as one, so without the rule a decoder could read a member the signature does not
  cover as one it covers. The reference verifiers and fixtures in atx-conformance are not part of
  this change. (#135)
- `scripts/check_tbs_numbers.py --suite` reports a `jcs-vectors` vector nested deeper than Python
  reads or walks on one `[vector]` line that names the vector file, instead of stopping with a
  `RecursionError` traceback. With Python 3.14.3 on macOS arm64, a vector file that is an array
  nested 300,000 deep stopped the check in `json.loads` with a 19-line traceback, and a vector
  whose `expected.canonicalHex` decodes to an object nested 5,000 deep, which `json.loads` reads,
  stopped it in the walk that finds the JSON numbers in the TBS with an 18-line traceback, each
  with exit 1. The first now prints `cannot read the file as JSON: it nests arrays or objects
  deeper than the json module of this Python can read` after the vector's path and `[vector]`, or
  `cannot read expected.canonicalHex as JSON` and the same words when the value nested that deep
  is the TBS; the second prints `expected.canonicalHex nests deeper than the check can walk`. Each
  is followed by Python's reason in parentheses and exits 1, and the vectors after it are still
  read. The delivered tree still passes. `scripts/test_tbs_numbers.sh` adds 6 cases and runs 116,
  one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite checkout: a vector file and an
  `expected.canonicalHex` nested deeper than `json.loads` reads, and an `expected.canonicalHex`
  nested deeper than the walk follows, each beside a vector that is still reported, with a
  one-line count. It takes the depths the schema cases take, and skips the 2 walk cases where
  `json.loads` reads no value nested that deep, as on Python 3.9.6. (#132)
- `scripts/check_tbs_numbers.py` follows a local `$ref` as RFC 6901 reads a JSON pointer written
  as a URI fragment. It split the `$ref` on `/` and looked each part up as an object member,
  without reading `~1` and `~0`, percent-decoding or indexing an array. With the schema of
  `scanSummary` moved to a `$defs` entry named `scan/summary` and `scanSummary` set to
  `{"$ref": "#/$defs/scan~1summary"}`, a valid pointer to it, the check reported that
  `scanSummary` has that `$ref`, `which is not a pointer to a schema in this file`, and exited 1,
  as it did for `"#/$defs/scan~0summary"` (an entry named `scan~summary`),
  `"#/$defs/scan%20summary"` (`scan summary`) and `"#/$defs/alts/0"` (an array `alts` that holds
  the schema). The fragment is now percent-decoded as UTF-8, `~1` and `~0` in a reference token
  are read as `/` and `~`, and a token applied to an array names the element at that index when
  it is `0` or a decimal number with no leading zero, so each of those four trees passes with the
  output of the delivered tree; a token such as `00` or `-`, or one past the end of the array,
  points at nothing. A `$ref` with a `%` not followed by two hexadecimal digits or with a `~` not
  followed by `0` or `1` was looked up as written, so with a `$defs` entry named `scan%summary` or
  `scan~2summary` the check passed; such a `$ref`, and one whose percent-encoded octets are not
  UTF-8, now stops the check with one line that says it `is not a JSON pointer (RFC 6901)` and
  why, and exit 1. The walk compares the pointers it has followed by their decoded reference
  tokens, so a recursive `$ref` that spells a pointer another way stops the walk where the pointer
  was first followed. The delivered tree still passes. `scripts/test_tbs_numbers.sh` adds 17
  cases and runs 133: on Python 3.13.12 and 3.14.3, 132 pass and 1 is skipped
  (`ATX_CONFORMANCE_SUITE` not set), and on 3.9.6 128 pass and 5 are skipped. (#131)
- `core.md` §12 Coverage says what the two threshold fixtures pin. The paragraph listed the
  threshold of a key set held by one authority (§1.3 step 5) among the requirements no fixture
  exercises, and said that a verifier that never counts signatures against that threshold, or that
  checks only the first signature, passes the threshold cosignature fixture. atx-conformance
  `fixtures/threshold-1of3-cosignature.json` pins the rejection of that fixture's credential cut to
  one of its three signatures under a verifier state that holds the authority's three Ed25519 keys
  and requires two of them, so a verifier that never counts accepts a credential the suite pins as
  rejected, as the Conformance suite paragraph of §12 already says. The Coverage paragraph now
  lists three parts of the step 5 rule that no fixture exercises: the member keys and the
  threshold as the authority's DID document declares them in `thresholdKeySets` (§1.3b), where
  `threshold-1of3-cosignature` supplies them in its verifier state instead; two signatures that
  verify under one member key counting once; and the acceptance of a credential that meets its
  threshold. It says that `threshold-2of3-cosignature` pins the acceptance of three signatures
  from one authority under a verifier state that sets no threshold, and that
  `threshold-1of3-cosignature` pins the rejection of that credential cut to one of them. The
  sentence that requires self-attestation is unchanged, its list included, and the sections the
  paragraph names, as `scripts/check_coverage_index.py` reads them, stay §1.3, §3.1, §3.3, §6.4
  and §7. No requirement, fixture or verdict changes. `scripts/check_pointers.py` requires the
  Coverage paragraph to name `threshold-1of3-cosignature`, and `scripts/test_pointers.sh` adds 3
  cases and runs 58. (#60)
- `scripts/check_tbs_numbers.py` reports a credential schema nested deeper than Python reads,
  writes or walks on one line, instead of stopping with a `RecursionError` traceback. With Python
  3.14.3 on macOS arm64, a root `properties` that is an array nested 200,000 deep stopped the check
  in `json.loads` with a 16-line traceback; one nested 110,000 deep, which `json.loads` reads,
  stopped it in the `json.dumps` call that wrote the value for the message, with a traceback of
  104,637 lines (104,634 beside a root `$ref`); and 2,000 object schemas nested through
  `properties` stopped the walk with a 24-line traceback, each with exit 1. The first now prints
  `schemas/atx-credential-v1.1.schema.json cannot be read as JSON: it nests arrays or objects
  deeper than the json module of this Python can read`, followed by Python's reason in
  parentheses. The check now writes the value it shows only until 60 characters are passed, so the
  second prints the usual line for a root `properties` that is not an object, with the value cut
  to 60 characters. The third names the member the walk stopped at, cut to 60 characters, and says
  it `nests deeper than the check can walk`. Each exits 1, and the delivered tree still passes.
  `scripts/test_tbs_numbers.sh` adds 8 cases and runs 89, one of them skipped unless
  `ATX_CONFORMANCE_SUITE` names a suite checkout. It takes the depths from the deepest array
  `json.loads` reads on the running Python and from its recursion limit, and skips the 2 read
  cases where `json.loads` reads 2,000,000 levels and the 2 walk cases where it reads no schema
  nested that deep, as on Python 3.9.6. (#124)
- `scripts/check_tbs_numbers.py` reports a `$ref` in the credential schema that its walk cannot
  follow. The walk returned without a message at a `$ref` that was not a string, did not start
  with `#/`, or pointed at nothing, so every member under it dropped out of the `[missing]` and
  `[unbounded]` rules: a root `$ref` of `"#/$defs/missing"` beside the root `properties` passed
  naming 0 TBS members, and a `scanSummary` of `{"$ref": "#/$defs/missing"}` passed naming 2,
  without `scanSummary.criticalFindings` and `scanSummary.highFindings`. A `$ref` that is not a
  string, is not a `#/` pointer (`"#"` and an external URI included), points at nothing or at a
  value that is not a schema, or leads back to itself through other `$ref`s now stops the check
  with one line naming the member, or the schema root, and the `$ref`, such as
  `schemas/atx-credential-v1.1.schema.json cannot be read as a JSON Schema: the schema root has
  "$ref": "#/$defs/missing", which is not a pointer to a schema in this file`, and exit 1. A `$ref`
  that the walk already followed for a schema holding the one where it meets that `$ref` again is
  recursion and still stops the walk there without a message.
  The delivered tree still passes. `scripts/test_tbs_numbers.sh` adds 10 cases: 7 for those
  shapes (`"#/$defs/missing"` at the root and at `scanSummary`, 5, an external URI, `"#"`,
  `"#/$defs/did/type"` and a two-`$ref` loop), a one-line count for the root and member `"#/$defs/missing"`, and a recursive `$ref`
  that passes, and runs 99, one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite
  checkout. (#125)
- `scripts/check_schema_refusals.py` reports a schema or fixture nested deeper than it can read or
  follow on one failure line per file, where it stopped with a `RecursionError` traceback. With
  Python 3.14.3 and jsonschema 4.26.0, an unused `$defs` member that nests 100 object schemas
  through `properties` stopped the check in `Draft202012Validator.check_schema()` with 2,704 lines
  of traceback (one that nests 90 passed); arrays nested 200,000 deep in the schema or in a fixture
  stopped it in `json.loads`; and a chain of 2,000 `$ref` at `agentId`, which every fixture
  reaches, stopped it in `iter_errors()` with 2,504 lines. Each exited 1. The 100-deep schema now
  fails as `[missing]` with `schemas/atx-credential-v1.1.schema.json [missing] cannot be read as a
  JSON Schema: it nests deeper than the check can follow when it compares it with the JSON Schema
  2020-12 metaschema; its deepest place is
  $.$defs.deepUnused.properties.a.properties.a.properties.a... (maximum recursion depth
  exceeded)`; the 200,000-deep schema and fixture fail as files that cannot be read as JSON; and
  with the `$ref` chain each fixture fails as `[fixture]` on one line and is left out of the
  `[stale]` rule, as whether the schema refuses it is not known. Each of them exits with 1. The
  repository's own tree still passes against the test's scratch suite.
  `scripts/test_schema_refusals.sh` adds 9 cases and runs 36, one of them skipped unless
  `ATX_CONFORMANCE_SUITE` names a suite checkout; with the check of f339902, 8 of them fail. (#127)
- `core.md` §1.3a.2 rules 2 and 3 state the integer form for `trustLevel`,
  `scanSummary.criticalFindings` and `scanSummary.highFindings`, decided from the number as the
  credential's JSON text writes it, as rule 1 decides it for `behavioralProfile.observationDays`,
  and give the outcome for a value outside it. Rules 2 and 3 bounded those three members to an
  absolute value of at most 9007199254740991 but stated no form, and the credential schema's
  `integer` type accepts `1.0` and `1e0` at each of them (`Draft202012Validator` reports no error
  for either), so a member written `1.0` had no stated outcome. Implementations write different
  bytes for such a number: Node.js 26.12.0 `JSON.stringify` writes the parsed
  `{"criticalFindings":1.0,"trustLevel":3e0}` as `{"criticalFindings":1,"trustLevel":3}`, and
  Python 3.14.3 `json.dumps` writes it as `{"criticalFindings": 1.0, "trustLevel": 3.0}`. Rule 3
  now says a verifier MUST reject a credential that carries one of the four TBS integers written
  with a fraction part or an exponent part, as it does one above that bound, as a signature failure
  (`SIGNATURE_INVALID`), and that an issuer MUST NOT emit one outside the integer form; rule 2
  counts such a `scanSummary` member as outside its type. `scripts/check_tbs_numbers.py` adds a
  `[form]` check: for each TBS member the schema types as integer or number, `trustScore` apart,
  a sentence of §1.3a.2 names it in backticks and says "fraction", "exponent", "reject" and
  `SIGNATURE_INVALID`. Against the `core.md` of f339902 it reports `[form]` for each of the four
  members and exits 1; it passes on this tree. `scripts/test_tbs_numbers.sh` adds 11 cases and
  runs 110, one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite checkout; against the
  `core.md` of f339902 1 of them fails, the case that reads the delivered tree. The
  atx-conformance fixtures for this outcome are not part of this change. (#129)
- `scripts/check_tbs_numbers.py` checks the JSON type of the schema root's own `properties`, where
  it looks up the TBS keys, also when the root has a `$ref`. The walk reads no other keyword of a
  node that has a `$ref`, so it did not check that `properties` then, and the lookup ran on what it
  held: a schema whose root has a `$ref` and a `properties` of 5, true, false or null stopped the
  check with a `TypeError` traceback and exit 1, and a `properties` of `["atcVersion"]` or
  `"atcVersion agentId"` was searched as a list or a string, so the check reported `[keys]` for 17
  or 16 of the 18 included keys and none for the keys that list or string holds. Each of those
  shapes now stops the check with one line, as it already did at a root without a `$ref`, such as
  `schemas/atx-credential-v1.1.schema.json cannot be read as a JSON Schema: the schema root has
  "properties": 5, which is not an object`, and exit 1. The delivered tree still passes.
  `scripts/test_tbs_numbers.sh` adds 5 cases, a root `properties` of 5, null and `["atcVersion"]`
  beside a `$ref`, and a one-line count for 5 with and without a `$ref`, and runs 68, one of them
  skipped unless `ATX_CONFORMANCE_SUITE` names a suite checkout; with the check of e212bad, 4 of
  them fail. (#119)
- `scripts/check_schema_refusals.py` checks the credential schema against the JSON Schema 2020-12
  metaschema with `Draft202012Validator.check_schema()` before it validates the fixtures. It built
  the validator without that check, so a `oneOf` of 5 at `scanSummary` or a `type` of 5 at
  `scanSummary.highFindings` stopped the check with a `TypeError` traceback from jsonschema's
  `iter_errors()`, and a `properties` of 5 at the schema root with an `AttributeError` traceback,
  each with exit 1. A schema the metaschema refuses now fails as `[missing]`, as a schema that is
  not JSON does, with exit 1 and one failure line that gives the first place the metaschema
  reports, as a JSON path, and the metaschema's message for it; where that message opens with the
  value in Python notation, the value is written as JSON, cut to 60 characters. For the `oneOf` of
  5 it reports `schemas/atx-credential-v1.1.schema.json [missing] cannot be read as a JSON Schema:
  $.properties.scanSummary.oneOf: 5 is not of type 'array'`. The repository's own tree still
  passes against the test's scratch suite. `scripts/test_schema_refusals.sh` adds 5 cases and runs
  27, one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite checkout; with the check of
  e212bad, 5 of them fail. (#120)
- `scripts/check_schema_refusals.py` reports a `$ref` or `$dynamicRef` of the credential schema
  that does not resolve on one line instead of stopping with a traceback. The JSON Schema 2020-12
  metaschema, which the check applies first, does not follow a `$ref`, so a schema whose
  `scanSummary` is `{"$ref": "#/$defs/nonexistent"}` passed it, and once a fixture's validation
  reached that `$ref`, jsonschema's `iter_errors()` raised `_WrappedReferencingError:
  PointerToNowhere` and the check stopped with a traceback and exit 1. A reference that does not
  resolve when a fixture's validation reaches it, a JSON pointer that names nothing in the schema
  such as that one or `#/allOf/x`, an anchor no subschema declares, or a document jsonschema
  cannot retrieve, now fails as `[missing]`, with exit 1 and one line that names the fixture and
  gives the first `$ref` or `$dynamicRef` in the schema that names nothing in it, as a JSON path
  written as jsonschema writes one, with its value written as JSON; when the schema has none, as
  for a reference to another document, the line gives what jsonschema reports it could not
  resolve.
  For that `scanSummary` it reports `schemas/atx-credential-v1.1.schema.json [missing] cannot
  validate fixtures/baseline-valid.json: $.properties.scanSummary['$ref']: "#/$defs/nonexistent"
  does not resolve` against the test's scratch suite. The repository's own tree still passes
  against the test's scratch suite. `scripts/test_schema_refusals.sh` adds 8 cases, a `$ref` to
  `#/$defs/nonexistent`, `#/allOf/x`, `#/additionalProperties/x` and `#nonexistent`, a `$ref`
  reached through another `$ref`, a `$dynamicRef` to `#/$defs/nonexistent`, a `$ref` that
  `unevaluatedProperties` looks up first, and a `$ref` to a `file:` document that does not exist,
  and runs 44, one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite checkout. (#128)
- `scripts/check_tbs_member_names.py` counts a sentence as the outcome for a closed object only
  when it is also about a member outside the set: it states the set itself, says "none of", "no
  other" or "any other", or says "not" and the one to three words between "is" and "only when" or
  "only if" in a sentence of the same rule that states the set; the `[outcome]` message names
  these. It counted a sentence of that rule that names the object in backticks and says "reject"
  and `SIGNATURE_INVALID`, or "verbatim", whatever it rejected, so the sentence of `core.md`
  §1.3a.2 rule 2 that rejects a `scanSummary` that is not an object, or holds one of the six
  members outside its type, met the `[outcome]` rule: with the sentences of rule 2 from "A
  verifier MUST reject a credential whose `scanSummary` holds a member with any other name"
  through "would ride a valid signature unsigned." deleted, the check exited 0. On that tree it
  now reports `[outcome]` for `scanSummary` at `core.md:269` and exits 1. The delivered tree still
  passes: rule 2 rejects a `scanSummary` member "with any other name", and rule 1 rejects a
  `behavioralProfile` that is "not well formed", the words its member-set sentence puts between
  "is" and "only when". `scripts/test_tbs_member_names.sh` adds 6 cases and runs 36; with the
  check of e212bad, 3 of them fail. (#121)
- `core.md` §1.3a.2 rule 3 states the outcome for a JSON number that the projection carries into
  the TBS at a member other than `trustLevel`, `scanSummary.criticalFindings`,
  `scanSummary.highFindings` and `behavioralProfile.observationDays`. Rules 5 and 6 carry a
  present `declaredPurpose` and a present `scanSummary.techniques` into the TBS verbatim,
  whatever they hold, and rule 3 bounded only those four integers, so a number inside either
  member written with a fraction or an exponent part, or of absolute value above
  9007199254740991, had no stated outcome. Implementations write different bytes for such a
  number: Node.js 26.12.0's `JSON.stringify`, which formats numbers by the ECMAScript algorithm
  RFC 8785 adopts, writes `9007199254740993`, `1.0` and `1e2` inside `declaredPurpose`, once
  parsed, as `9007199254740992`, `1` and `100`, while Python 3.14.3's `json` module writes them
  as `9007199254740993`, `1.0` and `100.0`. A verifier MUST reject a credential whose projection
  would carry such a number into the TBS, in `declaredPurpose`, in `scanSummary.techniques` or at
  any other member, as a signature failure (`SIGNATURE_INVALID`), and decides the form from the
  number as the credential's JSON text writes it, as rule 1 decides the integer form of
  `observationDays`, so `1.0`, `1e2` and `1E0` are outside it. A number in either member that is
  in the integer form and within that range is carried verbatim, as before, and rules 5 and 6
  point to rule 3 for a number they carry. `scripts/check_tbs_numbers.py` adds a `[verbatim]`
  rule: for each of `declaredPurpose` and `scanSummary.techniques`, a sentence of §1.3a.2 names it
  in backticks and says "fraction", "exponent", "9007199254740991", "reject" and
  "SIGNATURE_INVALID". `[range]` no longer counts a sentence that names one of them, so the
  sentence for those members does not stand in for the one for the four integers. Against the
  `core.md` of e212bad the check reports `[verbatim]` for both members and exits 1; it passes on
  this tree. `scripts/test_tbs_numbers.sh` adds 13 cases and runs 81, one of them skipped unless
  `ATX_CONFORMANCE_SUITE` names a suite checkout. The reference verifiers and fixtures in
  atx-conformance are not part of this change. (#122)
- `scripts/check_tbs_numbers.py` checks the JSON type of the `type`, `oneOf`, `anyOf`, `allOf` and
  `properties` of each node it walks in the credential schema. It passed `type` to `set.update()`
  and iterated `oneOf`, `anyOf` and `allOf` without that check, and looked the TBS keys up in the
  root `properties` the same way, so a schema that set the `type` of `scanSummary.highFindings` to
  5 or null, or the `oneOf` of `scanSummary` to 5, stopped the check with a `TypeError` traceback
  and exit 1. A `type` that is neither a string nor an array of strings, a `oneOf`, `anyOf` or
  `allOf` that is not an array, or a `properties` that is not an object now stops the check, as a
  schema that is not JSON does, with one line per place that names the schema, the member whose
  schema holds the node (or the schema root) and the keyword with its value, and exit 1. Four
  shapes the check passed before now fail the same way: a `type` of `["integer", 5]` at
  `scanSummary.highFindings`, a `type` of 5 at the schema root, a `oneOf` of `"abc"` at
  `scanSummary`, and a `properties` of `scanSummary` that is an array, which left
  `scanSummary.criticalFindings` and `scanSummary.highFindings` out of the check. The delivered
  tree still passes. `scripts/test_tbs_numbers.sh` adds 7 cases and runs 63, one of them skipped
  unless `ATX_CONFORMANCE_SUITE` names a suite checkout; with the check of 7ada649, 7 of them
  fail. (#117)
- `scripts/check_tbs_numbers.py` reads a `minimum`, `exclusiveMinimum`, `maximum` or
  `exclusiveMaximum` that the schema writes as an integer as the exact int Python's `json` module
  parses, without converting it to a float. It passed each one to `math.isfinite`, which converts
  an int to a float and raises `OverflowError` for one too large to convert, so a schema that set
  the `maximum` of `behavioralProfile.observationDays` to 1 followed by 400 zeros stopped the
  check with a traceback and exit 1; it now reports `[unbounded]` for that member and exits 1. The
  delivered tree still passes. `scripts/test_tbs_numbers.sh` adds 3 cases, a `maximum`, a
  `minimum`, and an `exclusiveMinimum` with an `exclusiveMaximum`, each 1 followed by 400 zeros or
  its negative, and runs 56, one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite
  checkout; with the check of e3c39fe, 3 of them fail. (#115)
- The stated conformance-suite count follows the suite to **30** fixtures. atx-conformance added
  `fixtures/v1_1-integer-outside-exact-range.json` at 7e1542e, a MUST-REJECT v1.1 credential that
  carries `scanSummary.criticalFindings` 9007199254740993 under an Ed25519 signature over the bytes
  an RFC 8785 serializer that reads each number as an IEEE 754 double writes for it, with
  9007199254740992 in that member, so the signature does not cover the count the credential
  carries. §1.3a.2 rule 3 has a verifier reject that member above 9007199254740991 (2^53 - 1) as a
  signature failure. `README.md` carried the verifier's summary line for 29; `docs/conformance.md`
  carried "29 fixtures" and "29 of 29 PASS"; §12 carried "29 fixtures". Each follows the suite, and
  the fixture joins both fixture enumerations as the last entry of the `v1_1-*` family. Against
  atx-conformance at 7e1542e both reference verifiers report
  `summary: 30 pass, 0 fail (30 fixtures)` and reject the new fixture as `SIGNATURE_INVALID`. No
  normative text changes.
- `core.md` §1.3a.2 rule 3 bounds the integers it names as the only JSON numbers of the TBS
  (`trustLevel`, `scanSummary.criticalFindings`, `scanSummary.highFindings` and
  `behavioralProfile.observationDays`) to an absolute value of at most 9007199254740991
  (2^53 - 1), and `schemas/atx-credential-v1.1.schema.json` gives the last three a `maximum` of
  that value, beside the `minimum` of 0 they had (`trustLevel` already had a `maximum` of 4). Rule
  3 said that leaving only those integers as JSON numbers removes the RFC 8785 ECMAScript
  number-formatting path from cross-language scope, which holds only in the range in which
  implementations agree exactly on the value of an integer (RFC 8259 §6). Outside it they can
  disagree: Node.js 26.12.0, whose `JSON.stringify` formats numbers by the ECMAScript algorithm
  RFC 8785 adopts, writes the parsed `9007199254740993` as `9007199254740992` and
  `1000000000000000000000` as `1e+21`, while Python 3.14.3's `json` module, which keeps the exact
  integer, writes each as given. An issuer MUST NOT emit one of the four outside the range, and a
  verifier MUST reject a credential that carries one there as a signature failure
  (`SIGNATURE_INVALID`): rule 1 makes such an `observationDays` not well formed, rule 2 makes such
  a `criticalFindings` or `highFindings` outside its type, and rule 3 states the rejection for all
  four. Rule 1 still bars a verifier from rejecting a credential on a negative `observationDays`
  within that range: the `minimum` of 0 binds the issuer. jsonschema 4.26.0 (draft
  2020-12) reported no error for the §1.1 example with any of the three set to `9007199254740993`
  or `1000000000000000000000`, and it now rejects each of those six at its `maximum`.
  `scripts/test_schema.py` adds 7 cases and runs 49, of which 5 fail against the schema of
  dff1236; `scripts/test_schema.sh` adds 3 and runs 14, of which 3 fail there: its two new
  rejections and the case that runs `scripts/test_schema.py`. `scripts/check_tbs_numbers.py` adds
  two rules: each schema node that types one of those members as integer or number types it as
  `integer`, with bounds that admit no integer of absolute value above 9007199254740991
  (`[unbounded]`), and a sentence of §1.3a.2 says "9007199254740991" and "reject" (`[range]`);
  with `--suite`, a value of one of those members above that absolute value in a `jcs-vectors`
  vector fails as `[vector]`. Against the `core.md` and schema of dff1236 the check reports
  `[unbounded]` for the three members and `[range]`, and exits 1; it passes on this tree.
  `scripts/test_tbs_numbers.sh` adds 14 cases and runs 53, one of them skipped unless
  `ATX_CONFORMANCE_SUITE` names a suite checkout; with the check, `core.md` and schema of dff1236,
  11 of them fail. The reference verifiers and fixtures in atx-conformance are not part of this
  change. (#112)
- The stated conformance-suite count follows the suite to **29** fixtures. atx-conformance added
  `fixtures/hybrid-pq-only.json` at 50cbe67, a MUST-REJECT v1.0 credential: the v1.0 hybrid
  baseline with its Ed25519 signature removed, so it carries one ML-DSA-65 signature that verifies
  and no Ed25519 signature. §13 requires a verifying Ed25519 entry beside an ML-DSA-65 entry and
  names no `atcVersion`; until this fixture the suite pinned that rule only under `atcVersion` 1.1,
  with `fixtures/v1_1-hybrid-pq-only.json`. `README.md` carried the verifier's summary line for 28;
  `docs/conformance.md` carried "28 fixtures" and "28 of 28 PASS"; §12 carried "28 fixtures" and,
  in its Issuer paragraph, "the four fixtures that carry an ML-DSA-65 signature", where five now
  do. Each follows the suite, and the fixture joins both fixture enumerations beside the hybrid
  case it is cut from. Against atx-conformance at a825ec2 both reference verifiers report
  `summary: 29 pass, 0 fail (29 fixtures)` and reject the new fixture as `SIGNATURE_INVALID`. No
  normative text changes.
- `core.md` §1.3a.2 rule 2: the member names a `scanSummary` may hold are exactly the six members
  and `techniques`, compared exactly, so a name that differs in case is a different member. An
  issuer MUST NOT emit a `scanSummary` member with any other name, and a verifier MUST reject a
  credential whose `scanSummary` holds one as a signature failure (`SIGNATURE_INVALID`), as rule 1
  does for a `behavioralProfile` whose member names are not exactly its three, and MUST NOT drop
  it when it rebuilds the signed bytes. Rule 2 rejected a `scanSummary` that is not an object or
  holds one of the six outside its type, and gave no outcome for a member with another name; the
  TBS `scanSummary` carries only the six and `techniques`, so such a member is in no signed byte,
  and a verifier that drops it accepts a credential carrying a member no signature covers. The
  schema's `additionalProperties` false on `scanSummary` already refused such a member, but rule 2
  did not require a verifier to. §13 names the case beside the other `scanSummary` signature
  failures. The projection of a `scanSummary` that holds only those members is unchanged. The
  reference verifiers and fixtures in atx-conformance are not part of this change. (#113)
- `core.md` §1.3a.2 rule 7: a wire value of `issuedAt`, `expiresAt` or
  `behavioralProfile.generatedAt` whose instant falls in UTC outside the years 0000 to 9999 has no
  `YYYY-MM-DDTHH:MM:SSZ` form, and a verifier MUST reject a credential that carries one rather than
  write a year of more than four digits, or a negative year, into the TBS. An `issuedAt` or
  `expiresAt` that is such a value does not parse, and the credential is rejected at §1.3 step 1;
  a `generatedAt` that is such a value makes the `behavioralProfile` not well formed (rule 1), a
  signature failure (`SIGNATURE_INVALID`). An issuer MUST NOT emit such a value. A numeric offset
  carries a valid RFC 3339 value there: `9999-12-31T23:59:59-01:00` is 10000-01-01T00:59:59 in UTC
  and `0000-01-01T00:00:00+01:00` falls in the year before 0000, and rule 7 stated no outcome for
  either. `scripts/check_tbs_timestamps.py` adds a `[range]` rule: a sentence of §1.3a.2 says
  "UTC", "0000", "9999" and "reject", or the check fails. Against the `core.md` of 0fa8214 it
  reports `[range]`, and it passes on this tree; `scripts/test_tbs_timestamps.sh` adds 9 cases for
  the rule and runs 48, one of them skipped unless `ATX_CONFORMANCE_SUITE` names a suite checkout.
  The reference verifiers in atx-conformance are not part of this change. (#109)
- `core.md` §1.3a.2 rule 7: in the TBS, `issuedAt` and `expiresAt` are each the instant its value
  in the credential denotes, written in UTC to whole seconds (`YYYY-MM-DDTHH:MM:SSZ`), as rule 1
  writes `behavioralProfile.generatedAt`. For all three the projection applies a time-zone offset
  and drops a fractional second instead of rounding it, so two wire values in the same UTC second
  have the same projection and the signature covers these members to the second. The section
  listed `issuedAt` and `expiresAt` among the TBS keys and stated no form for them. Built from the
  `tbs` of atx-conformance's `01-baseline` vector, a TBS that carries the wire value verbatim
  differs from the pinned bytes when that value is `2026-05-23T02:00:00.900+02:00`,
  `2026-05-23T02:00:00+02:00` or `2026-05-23T00:00:00.5Z` in `issuedAt`, or the same three shapes
  in `expiresAt`, and the UTC whole-second projection of each reproduces them. In atx-conformance
  at 4bdeb7f the Go verifier writes the three members with `UTC().Format(time.RFC3339)` and the
  Python verifier with `_format_rfc3339`; Go's `time.Parse(time.RFC3339)` followed by that format,
  and the Python verifier's `_parse_rfc3339` followed by `_format_rfc3339`, each map
  `2026-05-19T02:00:00.900+02:00`, `2026-05-19T00:00:00.999999999Z` and
  `2026-05-18T23:30:00-00:30` to `2026-05-19T00:00:00Z`. The suite's 8 `jcs-vectors` hold these
  members in that form, so no byte vector changes, and none of its 28 fixtures carries a numeric
  offset or a fractional second in them; fixtures that do belong in atx-conformance and are not
  part of this change. (#106)
- `schemas/atx-credential-v1.1.schema.json` accepts a `behavioralProfile` whose value is `null`,
  which `core.md` §1.3a.2 rule 1 treats as absent, as the schema accepts a `null`
  `scanSummary.techniques` (rule 6) and a `null` `declaredPurpose` (rule 5). The schema typed the
  member as an object only, so the §1.1 example with `"behavioralProfile": null` failed
  validation on its type, while the same example with the member omitted validated. The object
  constraints are unchanged, and the member now carries a description that says `null` is
  treated as absent. `scripts/test_schema.py` adds a case that accepts the `null` and two that
  reject an empty object and the string `"null"`; run against the schema at 6a7c32a, 1 of its 42
  cases fails, and all 42 pass on this tree. No normative text changes. (#107)
- `core.md` §1.3a.2 rule 1 states the two forms it used to decide by reference to text that
  states neither. It said `generatedAt` is in the RFC 3339 `date-time` form "decided as the
  verifier decides `issuedAt` and `expiresAt` (§1.3 step 2)", and §1.3 step 2 states a
  validity-window comparison and no date-time grammar; it said `observationDays` is read as an
  integer "decided as it reads `trustLevel`", and no sentence of `core.md` that names `trustLevel`
  says how a number written with a fraction or an exponent part is read. Three bullets of rule 1
  now state them. `generatedAt` matches the RFC 3339 §5.6 `date-time` production with an
  upper-case `T` and `Z` and a second from `00` to `59`, on a day of the Gregorian calendar, with
  optional fractional seconds and then `Z` or a numeric offset. `observationDays` is a JSON number
  written with neither a fraction part nor an exponent part (RFC 8259 §6), decided from the JSON
  text, so `14` is in that form and `14.0`, `1.4e1` and `14E0` are not. The projection writes
  `generatedAt` as the instant it names in UTC to whole seconds, subtracting a numeric offset and
  dropping fractional seconds without rounding, so the signature covers that second and not the
  offset or fractional digits the credential writes; a `generatedAt` whose instant falls outside
  the years `0000` to `9999` in UTC is not well formed. The credential schema's `integer` type
  accepts `14.0` and `1.4e1` (jsonschema 4.26.0, draft 2020-12), and Go's `encoding/json` rejects
  both when it decodes them into an `int` (go1.26.3), so the schema type did not decide the
  reading. For a `generatedAt` already written as `YYYY-MM-DDTHH:MM:SSZ` and an `observationDays`
  written as an integer, the projection the text describes is unchanged. No BCP 14 statement is
  added or removed, and the text this replaces is not in the v1.1.0 `core.md`. (#105)
- `scripts/check_review_marker.py` reads a run of whitespace in an item of a `[denied]` list, line
  breaks included, as one space. Its pattern matched "test suite" and "test suites" only with one
  space between the words, so a `.pre-push-review-not-required` with "There is no test" at the
  end of one line and "suite here." at the start of the next passed, as did one with two spaces
  between "test" and "suite" on one line; each now fails as `[denied]` for 'test suite'. The
  delivered file still passes. `scripts/test_review_marker.sh` adds 3 cases: a line break and two
  spaces between "test" and "suite", and a line break and an indent between "test" and "suites".
  (#102)
- The stated conformance-suite count follows the suite to **28** fixtures. atx-conformance added
  `fixtures/threshold-1of3-cosignature.json`, a MUST-REJECT v1.0 credential: the threshold
  cosignature credential cut to one of its three signatures, the primary's, under a verifier state
  that holds the issuer's three Ed25519 keys and requires two of them. The one signature verifies,
  so a verifier that checks only that every declared signature verifies, and reads no threshold,
  wrongly accepts; §1.3 step 5 rejects the credential unless signatures under at least m distinct
  member keys of the threshold key set verify. `README.md` carried the verifier's summary line for
  27; `docs/conformance.md` carried "27 fixtures" and "27 of 27 PASS"; §12 carried "27 fixtures".
  Each follows the suite, and the fixture joins both fixture enumerations beside the threshold
  cosignature case it is cut from. Against atx-conformance at 3d73f18 both reference verifiers
  report `summary: 28 pass, 0 fail (28 fixtures)` and reject the new fixture as
  `SIGNATURE_INVALID` with the reason `signature threshold not met`. No normative text changes.
- `core.md` §1.3a.2 rule 3 names the JSON numbers the TBS holds once `trustScore` is
  string-encoded: the integers `trustLevel`, `scanSummary.criticalFindings` and
  `scanSummary.highFindings` (rule 2), and `behavioralProfile.observationDays` unless
  `behavioralProfile` is `null` (rule 1). It called `trustLevel` the only JSON number in the TBS,
  while rule 2 puts two integer members in every TBS `scanSummary`, §12 says rule 2 brings
  `criticalFindings` into the TBS as an integer, and the schema types
  `behavioralProfile.observationDays` as an integer. In atx-conformance at ca1ee3e each of the
  eight `jcs-vectors` canonical TBS holds three or four JSON numbers: `trustLevel` and the two
  `scanSummary` integers in all eight, and `behavioralProfile.observationDays` in the four whose
  `behavioralProfile` is an object. The sentence speaks of the TBS of a conforming credential,
  because rule 5 includes a non-object `declaredPurpose` in the TBS verbatim and the suite's
  `v1_1-declared-purpose-number-injected` fixture carries the number 1.5 there. The rest of the
  sentence is unchanged, and no BCP 14 statement is added or removed. (#96)
- `core.md` section 12, Coverage, says that both revocation fixtures give the verifier a
  revocation list, in the suite's own fixture format, whose entries name the revoked agent by the
  credential's `agentId`, the key §1.3 step 6 looked up in the revision of `core.md` the fixtures
  cite (e89bed9), and that the format has no entry member for `agentDid`, the key step 6 now looks
  up. A verifier that looks the agent up by `agentDid` alone, as step 6 says, finds no entry for it
  there, so `revoked-crl-only` pins the verdict of a lookup by `agentId` and not that of the step 6
  lookup. In atx-conformance at af921e5, `revoked` and `revoked-crl-only` are the two fixtures
  whose verifier state carries a revocation list, the fixture schema admits `agentId`,
  `revokedAt` and `reason` in an entry and no other member, and both reference verifiers compare
  an entry's `agentId` with the credential's `agentId`. No BCP 14 statement is added or removed.
  Keying the fixtures' list by `agentDid` belongs in atx-conformance and is not part of this
  change. (#55)
- `.pre-push-review-not-required` says what runs in this repository. It opened "Spec/docs-only
  repository. No CLI, build, test suite, or runnable artifacts." while `scripts/` held 41 tracked
  files: 18 `check_*.py` checks, 19 `test_*.sh` and 2 `test_*.py` tests, `validate_examples.py`
  and `gen_errata_index.py`, of which the workflows run `validate_examples.py`,
  `check_conformance_counts.py`, `check_errata.py` and `test_errata.sh`. It now names each of them
  by a backticked path or glob, says what each kind does and which of them CI runs, and says there
  is no package, CLI tool or build output to install. It points review at pull requests and issues
  on this repository, as `CONTRIBUTING.md` does; it named PR review and issue threads on
  a2aproject/A2A. No normative text changes. (#99)
- `scripts/check_review_marker.py` reads a "no", "without" or "neither" as the opening of a list
  of its own where it stands inside the list of another. Its matches did not overlap, so such a
  negation was read only as words of an item of the outer list. In "There is no package and no
  tests.", "There is no CLI, and there are no tests." and "No build, without tests." no item of
  the outer list begins with a denied term, and, in a tree whose `scripts/` holds two files, each
  exited 0, while "There are no tests." exited 1. Each now exits 1 with `[denied]` for "tests",
  and "There are no runnable files and no executables." reports `[denied]` for "executables" as
  well as for "runnable". The delivered `.pre-push-review-not-required` passes.
  `scripts/test_review_marker.sh` adds 5 cases; run with the check at fa77e5a, 7 of its 40 cases
  fail, and all 40 pass on this tree. (#101)
- The stated conformance-suite count follows the suite to **27** fixtures. atx-conformance added
  `fixtures/v1_1-scan-summary-member-outside-type.json`, a MUST-REJECT v1.1 credential signed
  with `scanSummary.criticalFindings` 0 that carries the JSON string `"3"` in that member,
  written after signing. §1.3a.2 rule 2 brings `criticalFindings` into the TBS as an integer, so
  no signature covers a string there and the credential is rejected as a signature failure; a
  verifier that leaves a member it cannot decode at its zero value projects the signed 0 and
  accepts it. `README.md` carried the verifier's summary line for 26; `docs/conformance.md`
  carried "26 fixtures" and "26 of 26 PASS"; §12 carried "26 fixtures". Each follows the suite,
  and the fixture joins both fixture enumerations. Against atx-conformance at ca1ee3e both
  reference verifiers report `summary: 27 pass, 0 fail (27 fixtures)`. No normative text changes.
- `scripts/test_conformance_counts.sh` also runs the delivered `README.md`, `docs/conformance.md`
  and `core.md` against a real suite checkout when `ATX_CONFORMANCE_SUITE` names one, as
  `scripts/test_coverage_index.sh` and `scripts/test_schema_refusals.sh` do, and skips that case
  otherwise. Against atx-conformance at ca1ee3e the case fails on the documents that stated 26
  fixtures and passes on these.
- `core.md` §1.3a.2 rule 1: a present `behavioralProfile` that is not the canonical
  `{checksum,generatedAt,observationDays}` object is a signature failure (`SIGNATURE_INVALID`), as a
  present-but-outside-type `scanSummary` member is under rule 2. The JSON literal `null` is the
  absent form and any other value is present. A present profile is well formed only as a JSON object
  whose member names are exactly those three, compared exactly, with `checksum` a JSON string,
  `generatedAt` a JSON string in the RFC 3339 `date-time` form decided as `issuedAt` and `expiresAt`
  are, and `observationDays` a JSON number read as an integer as `trustLevel` is. A well-formed
  profile is projected as an object of exactly those three members, with `generatedAt` in UTC to
  whole seconds. A verifier rejects a present profile that is not well formed, and never projects it
  to JSON `null` or coerces an unreadable member to a zero value; the `sha256:` prefix of `checksum`
  and a non-negative `observationDays` bind the issuer (§12) and are not grounds for a verifier to
  reject. Rule 2 states the matching `scanSummary` rule: a `scanSummary` that is not an object, or
  that holds one of its six members outside its type, is a signature failure (`SIGNATURE_INVALID`),
  while an absent or `null` member stays the zero value. §13 cross-references both rules. An absent
  or `null` profile and a well-formed one project to the bytes they projected to before, so no byte
  vector changes. The conformance fixtures for the `behavioralProfile` rule belong in
  atx-conformance and are not part of this change.
- The stated conformance-suite count follows the suite to **26** fixtures. atx-conformance added
  `fixtures/v1_1-declared-purpose-number-injected.json`, a MUST-REJECT v1.1 credential signed
  with no `declaredPurpose` that carries the number 1.5, which is not an integer, as a
  `declaredPurpose` appended after signing. §1.3a.2 rule 5 includes a non-object value in the TBS
  verbatim, so the recomputed canonical bytes no longer match the Ed25519 signature and the
  credential is rejected as a signature failure. `README.md` carried the verifier's summary line
  for 25; `docs/conformance.md` carried "25 fixtures" and "25 of 25 PASS" and named array and
  string values among the injected values rejected; §12 carried "25 fixtures". Each follows the
  suite, and `docs/conformance.md` names number values as well; §12's "injected non-object
  values rejected" already covers the fixture. No normative text changes.
- `scripts/check_schema_refusals.py` reads every name in backticks in a sentence of the `core.md`
  §12 Issuer paragraph that says the schema refuses as a fixture name, apart from `atcVersion` in
  the phrase "Ed25519-only fixtures that declare `atcVersion` 1.1", and fails as `[stale]` when
  the suite ships no fixture of that name. It compared only the names that were suite fixtures, so
  a refusal sentence naming `v1_1-hybrid-pq-only` passed against a suite that does not ship it,
  and a name the suite removed or renamed went unreported. A member name such as `signatures` in
  backticks in such a sentence, outside that phrase, now fails as well.
  `scripts/test_schema_refusals.sh` adds 3 cases.
- `core.md` §12 Issuer says which conformance fixtures the credential schema refuses: the
  Ed25519-only fixtures that declare `atcVersion` 1.1, which lack the ML-DSA-65 signature §1.1
  requires, and `v1_1-hybrid-pq-only`, which lacks the Ed25519 one. It said "Those of them that
  declare `atcVersion` 1.1" after a clause about the fixtures that carry Ed25519 signatures only,
  which reads as every fixture that declares 1.1, while `v1_1-baseline-valid-hybrid` and
  `v1_1-hybrid-mldsa-tampered` declare 1.1, carry both suites and validate, and it did not name
  `v1_1-hybrid-pq-only`. Copied over the suite's vendored schema in atx-conformance at 2ac8f91,
  this schema fails 13 of the suite's 25 fixtures in `scripts/schema_validation.py`
  (`summary: 12 pass, 13 fail (25 fixtures)`): the twelve Ed25519-only fixtures that declare 1.1,
  four of them pinned ACCEPT and eight pinned REJECT, and `v1_1-hybrid-pq-only`, pinned REJECT.
  `docs/conformance.md` said the schema is CI-validated against the suite's fixture set; it now
  says the suite validates its fixtures against a copy it vendors from a pinned revision of this
  repository, and points to §12 for the fixtures the schema refuses. At 2ac8f91 that copy is the
  schema as of e89bed9, which has no two-suite rule. The schema's description of the two-suite
  rule names the ML-DSA-65-only form beside the Ed25519-only one. Moving the suite's vendored copy
  to this schema needs each of those 13 fixtures to carry both suites or the suite's schema check
  to expect its refusal, an atx-conformance change that is not part of this one. No normative
  text changes.
- `scalability.md` §9.2 places the root's cosignature at issuance, as `core.md` §7 and
  `sovereign-federation.md` §3.2 do. It said cross node cosignatures for a partitioned node
  degrade to "unverified by root" until the partition heals, which has the root take a step when
  a credential is verified; it now says the root cosigns at issuance and, while the partition
  lasts, cannot cosign what the node issues, so the node issues nothing at trust level 4 until the
  partition heals. `scripts/check_mediation.py` gains the rule `root-verifies`: a sentence in
  which the root verifies ("verified by the root", "unverified by root", "the root node
  verifies") fails unless a negation stands before it or the sentence says it is at issuance, and
  "verified by the root's key" passes. `scripts/test_mediation.sh` covers the passive, active,
  wrapped and table-row forms that fail and the negated, issuance and root-key sentences that
  pass.
- `scripts/check_pointers.py` checks that the §1.3 step 5 threshold bullet of `core.md` and the
  threshold paragraph of `sovereign-federation.md` §2.3, which say the authority's DID document
  declares the key set, cite §1.3b, where that declaration is defined, and that §1.3b names
  `thresholdKeySets`, `members` and `threshold`; a tree without a §1.3b heading fails as
  `[definition]`. `scripts/test_pointers.sh` adds 7 cases, and the paragraph of its case for a
  reference wrapped across lines now also cites §1.3b. (#74)
- `core.md` section 12, Coverage, names the treatment of `scanSummary.techniques` under the
  signature (§1.3a.2 rule 6) among the requirements no conformance fixture exercises, and its
  self-attestation requirement names §1.3a.2 rule 6, so an implementation self-attests it until a
  fixture exercises it. No BCP 14 statement is added or removed. A fixture that pins the member's
  bytes, and the reference verifiers' handling of the member, belong in atx-conformance and are
  not part of this change. (#55)
- `docs/use-cases.md` says, as `core.md` section 12 does, that a verifier that rejects on the
  `revoked` field and never reads the revocation list still rejects `fixtures/revoked.json`. It
  said a verifier that never reads the list still rejects it, leaving out the field that verifier
  rejects on. (#55)
- `sovereign-federation.md` §7.2 said a verifier reconstructs the inclusion proof of a sovereign
  issued ATX from cached data. The proof's audit path is in none of the ATX, the DID document or
  the STH, so step 3 now says the verifier fetches the proof from the sovereign's transparency log
  by the index the ATX carries and caches it, and that an ATX without `transparencyLogIndex` gives
  it no index to fetch the proof by, so the steps do not establish that ATX's inclusion, and the
  missing index is not evidence that its issuance went unlogged. The section now says the checks
  run without contacting the sovereign and fetching a proof does contact it, and that a more
  recent STH needs a proof of its own from the log. (#55)
- `sovereign-federation.md` §5.2 said a sovereign can mark a credential sovereign only and a
  revocation "details classified". The credential schema has no member for the first, and the
  ATP-SPEC v1.0.0-rc1 §8.1 entry has none for the second: its five members are `agentDid`,
  `revokedAt`, `reason`, `transparencyLogIndex` and `revokedByKeyId`, and it admits no other. The
  table now says a sovereign keeps a classified agent's credential inside its perimeter by not
  presenting it outside, and keeps the details behind a revocation inside its perimeter while it
  publishes the revocation as an §8.1 entry. (#55)
- `scripts/check_revocation_cursor.py` finds each `agentId`, each CRL or revocation list and each
  sentence end or blank line once per file and pairs them in one pass, and finds a failure's line
  by bisecting the file's newline offsets. One regex from `agentId` to the list scanned the rest of
  a sentence again for every `agentId` in it, so a sentence naming `agentId` many times with no
  list after it took time quadratic in its length, 0.37 s at 16 KB and 1.47 s at 32 KB, and
  counting newlines from the start of the file for each failure took 6.45 s for 40,000 failing
  lines. Measured in-process after the change, each doubling of such a sentence from 256 KB to
  4 MB, and of a file of failing lines from 80,000 to 640,000 lines, roughly doubled the time.
  `scripts/test_revocation_cursor.sh` checks that the one pass reports the matches the regex
  reported on 5000 generated texts, and that a 256 KB sentence and a file of 80,000 failing lines
  are each checked within 10 s. (#55)
- `README.md` is shorter. Its Use cases section, renamed What it does, keeps what ATX does in each
  use case, where it stops (one sentence for the second) and the reference verifier's commands;
  each use case in full, with its problem statement and the fixtures it names, is now in
  `docs/use-cases.md`. The Contributing and Conformance sections are rows of the Documentation
  table, formerly Documents, and `CONTRIBUTING.md` and `docs/conformance.md` hold what they said.
- `scripts/check_readme_lead.py` excludes `pre`, `script`, `style` and `textarea` from the
  HTML block kind opened by a line holding only one tag for an open tag only, as CommonMark
  does. It excluded them for a closing tag as well, so a README whose `# ` line stood directly
  under a line holding only `</pre>`, where CommonMark reads both lines as one HTML block and
  renders no heading, passed with a title on line 2; it now fails as `[missing]` at line 1. A
  line holding only `</pre>` directly under a line of text still opens no block.
  `scripts/test_readme_lead.sh` adds 5 cases: `</pre>`, `</SCRIPT>`, `</style >` and
  `</TextArea>` above the title, and `</pre>` under the navigation line. (#89)
- `scripts/check_readme_lead.py` reads HTML blocks as CommonMark does. It took any `# ` line
  outside a fenced code block as the title, so a README whose `# ` line stood directly under
  `<div align="center">`, where CommonMark reads it as part of an HTML block and renders no
  heading, passed with a title. A `# ` or `## ` line inside an HTML block of any of CommonMark's
  seven kinds is now not a heading: a block opened by a `<pre>`, `<script>`, `<style>` or
  `<textarea>` tag, a comment, a processing instruction, a declaration or a CDATA section closes
  on the line holding its end marker, and one opened by a block-level tag or by a line holding
  only one tag closes at the next blank line; a line holding only a tag opens no block directly
  under a line of text. A README with no title outside such blocks fails as `[missing]` at line
  1, and the message now names HTML blocks. `scripts/test_readme_lead.sh` adds 11 cases. (#87)
- `scripts/check_readme_lead.py` reads fenced code blocks as CommonMark does. It flipped its
  fenced state on every line starting with ```` ``` ```` or `~~~` after any indentation, so a
  block holding a `~~~` line, a shorter fence or a fence line with an info string ended there,
  its last fence line opened a new block, and the title below was reported as missing. A fence
  is now three or more backticks or tildes indented at most three spaces, a backtick fence's
  info string holds no backtick, and a block closes only on a fence of the same character, at
  least as long as the opening one, with nothing after it but white space; a line indented four
  or more spaces, or by a tab, neither opens nor closes a block. `scripts/test_readme_lead.sh`
  adds a case for each of those shapes, one for a closing fence longer than the opening one and
  one for fences indented three spaces with a tab after the closing one. (#84)
- `scripts/test_readme_lead.sh`: two cases now use a README whose verdict depends on the rule
  they are named for. In "badge lines and a comment line do not count as paragraphs" the comment
  line stood directly above the description, so read as text it would join the description's
  one-sentence paragraph; it now stands between blank lines, and the same README with a line of
  text in its place fails at line 7. In "a heading inside a fenced code block does not end the
  lead" the fence line below the description was reported as a second paragraph whether or not
  the fence was honoured; the block now stands above the description, which is reported as the
  second paragraph at line 7, and the same README with its fence markers replaced by text
  passes. The change did not alter the number of cases. (#81)
- `scalability.md` §2.1 describes the expiry check as two comparisons against the verifier's
  clock. Its notes cell said "Single comparison", while `core.md` §1.3 step 2 compares that clock
  with the earlier of `expiresAt` and `issuedAt` plus the seven-day credential TTL, and with
  `issuedAt`. The row now names both bounds and links §1.3; its cost of 0.001 ms is unchanged.
  (#76)
- `core.md` §3.2 step 2 checks the validity window of §1.3 step 2. It said "Check expiresAt is in
  the future", which passes a credential whose `issuedAt` is in the future, or whose `expiresAt`
  lies past `issuedAt` plus the seven-day credential TTL, while that `expiresAt` is still ahead.
  It now says the ATX is expired at the earlier of `expiresAt` and `issuedAt` plus that TTL and
  is not yet valid while `issuedAt` is in the future, both within the family clock-skew bound of
  ATP §10.2, as §1.3 step 2 does. (#69)
- `core.md` §3.1 step 8 and `sovereign-federation.md` §2.3 state the threshold rule as §1.3 step
  5 does: once a signature under one of the set's keys verifies, a verifier rejects the
  credential unless signatures under at least the threshold number of distinct keys of the set
  verify. They said a verifier rejects a credential that carries verifying signatures from fewer
  of those keys than the threshold, which also covers a credential that carries none of the
  set's signatures, and step 5 does not reject that one. No verification rule changes.
- `core.md` §4.2 item 4 and the HSM item of `sovereign-federation.md` §2.2 name §1.3 step 5, and
  `scripts/check_pointers.py` checks both. Its description named "every section that describes
  threshold signing" while it checked three places; it now names the five it checks, and says
  that other mentions, such as the §1.2 lifecycle table, are not checked.
- `scripts/check_pointers.py` passes a sentence naming the forge lab only when the lab is the
  subject of "signs" or "signed": "the lab", "the forge lab", a Markdown link to the lab, or "it"
  stands directly before the verb. "The forge lab checks what you signed and rejects anything
  that is not an ATX credential" and "The forge lab, a sign of progress, rejects anything that is
  not an ATX credential" fail; both passed.
- `scripts/check_mediation.py`, `scripts/check_revocation_list.py`, `scripts/check_pointers.py`
  and `scripts/check_conformance_counts.py` find each failure's line by bisecting the newline
  offsets of its file, or of its paragraph in `check_pointers.py`, found once, instead of counting
  newlines from the start for each failure. On a 1.6 MB file of repeated failing text the four
  took 8.8, 16.5, 11.2 and 29.6 seconds and now take under 0.4 seconds each; on
  scratch trees compared with the previous scripts the output is the same. Each check's test
  script adds a file of repeated failing text, expects it checked within 10 seconds, and checks
  the line reported for its last failure.
- `core.md` §12 gains an informative paragraph, "Verifier clock", after the conformance suite
  paragraph. Each fixture carries the verifier's current time in `verifierState.clockRfc3339`,
  and a verifier under test takes "now" from that member, as both reference verifiers do. Every
  current fixture pins `2026-05-24T00:00:00Z`, one day after the `issuedAt` of each fixture that
  pins ACCEPT, so §1.3 step 2, its seven-day bound included, rejects none of them, and a verifier
  that implements all of step 2 produces every pinned verdict. A verifier that substitutes its
  own wall clock finds those fixtures expired once seven days have passed since their
  `issuedAt`, which is a difference of clock, not a conflict between step 2 and the suite. No
  normative text changes. (#70)
- `sovereign-federation.md` §3.2 places cosigning at issuance, as `core.md` §7 does. It said
  "Cosignature path established" for an allowed issuer; verification now proceeds locally over
  the signatures the credential already carries, including any cosignature, which was made at
  issuance.
- `scripts/check_conformance_counts.py` reads a count with `byte-pinned`, `pinned`, `shipped` or
  `conformance` between the number and "fixtures", and it reads the pass count of a
  `N pass, 0 fail` summary line, so the pass count in the reference verifier's summary line in
  `README.md` is checked as well as its fixture count. A count with any other word there, such as
  "3 hybrid fixtures", counts a subset and is not compared with the suite.
- `scripts/check_mediation.py` no longer passes a sentence because it names issuance. A request
  is made at issuance when the sentence says so ("at issuance") or the actor named last before
  the verb is the issuing side, so "the verifier queries the issuing node for a cosignature"
  fails. A negation counts only when it stands before the verb past auxiliaries, adverbs and
  catenatives ("does not fall back to asking"), so "if X is not listed, the verifier queries the
  root node" fails. An `issuerChain` list with no closing bracket and a long run of negated verbs
  are checked in linear time; both took time quadratic in their length.
- `scripts/check_pointers.py` passes a sentence naming the forge lab only when it says the lab
  signs something before it says "not an ATX credential", so "rejects anything that is not an ATX
  credential" fails. `README.md` now says the lab signs the simplified object whose expiry it lets
  you pass.
- `scripts/check_revocation_list.py` names ATP-SPEC v1.0.0-rc1 section 8.1 in every message, since
  the example entry the 227 bytes come from is 212 bytes in the later 1.1.0 draft. A number starts
  only where a run of digits and commas starts, and each count of revocations takes the first size
  after it from one scan of its sentence, so long digit runs and many counts in one sentence are
  checked in linear time; they took time quadratic in their length.
- `scripts/test_schema.py` pins that an `atcVersion` 1.0 credential with one signature suite is
  accepted and a 1.1 one refused, and checks the JSON Patch `test` and `remove` operations that
  `scripts/validate_examples.py` applies to build the `mustReject` variants. `scripts/test_pointers.sh`
  covers the hidden-directory skip, `scripts/test_revocation_list.sh` the table-row and list-item
  paragraph split, and both they and `scripts/test_mediation.sh` cover the cases above, large
  inputs included.
- `README.md` is shorter and opens with a link to `core.md` section 1.3, the algorithm every
  verifier runs. Its reference text moved, as written, to three new pages it links:
  `docs/status.md` takes the Status section (document version, wire format, which service
  issues and which verifies ATX, the ATP and AIP specifications); `docs/conformance.md` takes
  the conformance-suite paragraph with its fixture list and verifier counts; and
  `docs/use-cases.md` takes the sentence comparing `fixtures/revoked.json` with
  `fixtures/revoked-crl-only.json`. The README keeps the fixture count only in the reference
  verifier's summary line, and `scripts/check_conformance_counts.py` now also checks the counts
  in `docs/conformance.md`.
- `README.md` holds only its description between the title and the first section. The
  paragraph that followed it (what an ATX is, the TLS certificate comparison, the local
  verification bound and the two signature suites) moved, as written, to `docs/use-cases.md`
  under "What ATX is". The first use case now states its verification bound as "under 5 ms on a
  warm cache", the condition `core.md` §1.3 gives for it, so `README.md` still states the warm
  cache total that `scripts/check_latency.py` requires of it.
- `scripts/check_conformance_counts.py` reads the fail count of the reference verifier's summary
  line in `README.md` (`summary: 25 pass, 0 fail (25 fixtures)`) as well as its pass and fixture
  counts: a fail count other than 0 exits 1 naming the file and line, since a run that passes
  every fixture reports no failures. Before, a README stating `25 pass, 1 fail (25 fixtures)`
  passed against a 25-fixture suite. `scripts/test_conformance_counts.sh` covers a summary line
  stating a failure, one moving a fixture from pass to fail, and a fail count in
  `docs/conformance.md`.
- The stated conformance-suite count follows the suite to **25** fixtures. atx-conformance added
  `fixtures/revoked-crl-only.json`, a MUST-REJECT v1.0 credential whose own `revoked` flag is
  false and whose agent is on the verifier's revocation list, so the §1.3 step 6 list check now
  has a fixture of its own and a verifier that never reads the list fails it, and
  `fixtures/v1_1-hybrid-pq-only.json`, a MUST-REJECT v1.1 credential carrying one ML-DSA-65
  signature that verifies and no Ed25519 signature, which §13 rejects. `README.md` carried
  "23 fixtures", "23 of 23 PASS", the verifier's summary line for 23 and, in its "Why you can
  check this yourself" paragraph, "ships 23 byte-pinned fixtures", and said no fixture yet
  rejects an agent on list membership alone; §12 carried "23 fixtures", said step 6 has no
  fixture of its own, and in its Issuer paragraph said all but the three hybrid fixtures carry
  Ed25519 signatures only, where four fixtures now carry an ML-DSA-65 signature, one of them
  with no Ed25519 signature. All of those follow the suite, and both fixtures join both fixture
  enumerations. No normative text changes.
- `core.md` §1.3 step 2: an ATX is expired at the earlier of `expiresAt` and `issuedAt` plus the
  seven-day credential TTL of §1.2, and is not yet valid while `issuedAt` is in the future; §12
  adds the matching issuer duty and lists both checks among the requirements no conformance
  fixture exercises yet. (#48)

- `scalability.md` §6.2 and §6.3 describe the revocation list ATP-SPEC v1.0.0-rc1 §8.1 defines.
  §6.3 said the cached CRL is signed so that a stale one cannot be tampered with, but the §8.1
  response has no member for a signature and allows no additional members, and `core.md` §2
  item 5 says it is not signed in ATP 1.0. §6.3 now says its authenticity rides on the transport
  and on each entry's `transparencyLogIndex`, that a server on the path can drop an entry without
  the list showing it, and that a signed revocation list is ATP 1.1 work. §6.2 put each entry at
  roughly 40 bytes and a million revocations at 40 MB; each entry has five required members, the
  §8.1 example entry is 227 bytes as compact JSON, and §6.2 now says roughly 227 bytes per entry
  and about 227 MB per million revocations before compression. No normative text changes.

- Section 1.3a.2 rule 6 says that an issuer MUST NOT list the same technique ID twice in
  `scanSummary.techniques`. The schema's `uniqueItems` and `scripts/test_schema.sh` already
  rejected a repeated ID, but rule 6 said only that each item is a `T-NNNN` string and that a
  verifier does not deduplicate, which read as if a repeated ID could be valid. A verifier still
  signs a present value verbatim, including one that repeats an ID. This adds one BCP 14
  statement. The schema's `transparencyLogIndex` description no longer says the field is omitted
  when the issuer recorded no inclusion, the reading section 1.1 dropped; it says, as section 1.1
  does, that omitting the field does not exempt the issuance from being logged before it takes
  effect.
- `scripts/test_schema.py` writes no `scripts/__pycache__/` when it imports
  `validate_examples`, so running it leaves the working tree clean, and `scripts/test_schema.sh`
  asserts that in a scratch copy.
- Links to the ATP and AIP specifications and to the conformance suite's `jcs-vectors/` in
  `README.md` and `core.md` sections 1.3a.3 and 10 name `opena2a-standards`, where those
  repositories now live, instead of `opena2a-org`, which answers 301. The `core.md` header link to
  ATP-SPEC v1.0.0-rc1 points at `ATP-SPEC.md` at the `v1.0.0-rc1` tag; the repository root shows
  the next draft. Section 3.2 step 2 checks `atcVersion`, the wire member, where it said
  `atxVersion`, which the schema rejects. The `README.md` scope cell for `scalability.md` says it
  covers transparency log scaling and monitor cost and names `core.md` §6.4 for the monitor
  verification cycle. No BCP 14 statement is added or removed.
- `core.md` section 8, the product integration map, no longer states HackMyAgent's check counts
  or the number of factors in AIM's trust score. It said 209 static checks and an 8 factor trust
  score; the HackMyAgent README states 317 static checks and AIP §6.1 specifies a 9-factor
  algorithm. The HackMyAgent row now links the README for the counts and the AIM row links AIP
  §6.1, so the map cannot fall behind either source again. The section is informative and no
  normative text changes.
- `scalability.md` states figures that follow from the inputs it gives. Verifications per core
  are about 277, not 1,000: the §2.1 steps sum to 3.611 ms, so a four-core verifier handles
  about 1,100 a second and a billion a second needs about 900,000 verifiers, not 250,000. The
  §2.1 warm cache total is 3.5 to 3.6 ms, the sum of its steps, where it said 1 to 4 ms, and the
  ML-DSA-65 step is required rather than optional, since every credential carries that
  signature (`core.md` §1.1). A credential is about 6 KB, not 1 to 4 KB averaging 2 KB: the
  base64 ML-DSA-65 signature alone is 4,412 characters. The active set is therefore 6 TB for a
  billion credentials and 600 MB for a 100,000 agent node, where it said 2 TB and 200 MB. A month
  of log entries at 1,650 a second and 256 bytes is about 1.1 TB, not 4 TB, and the 100,000
  agent node's yearly log mirror is about 1.3 GB, not 10 GB. The node's reissuance is about
  1 KB a second on average and about 60 KB a second at the 10 issuances a second §10 suggests
  for that population, where it said 150 KB a second with no rate to derive it from. §10 says
  its capacity table is sizing guidance and not a conformance criterion, where it called the
  figures the minimum capacities for ATP conformance: the conformance targets of `core.md` §12
  state no capacity. The §1 summary says a 10 million entry log verifies in 24 hashes, where it
  said 23: an RFC 6962 inclusion proof in a log of that size is at most 24 hashes, the base 2
  logarithm of the entry count rounded up, as the §5.1 table counts it. §1 also names the
  figures that are computed from the populations, rates, sizes and step costs the document
  states, where it called the numbers direct consequences of the architectural commitments in
  the core doc. No BCP 14 statement is added or removed.
- `core.md` no longer cites an ATP version negotiation or an ATP working group draft, neither of
  which exists. Section 10 and the signature suite row of the section 14 registry table said
  additional suites are added via ATP version negotiation; ATP-SPEC v1.0.0-rc1 defines no
  negotiation, so both now state the change policy as it is, specification revision. Section 2
  said ATP is pushed into the IETF as a Working Group draft; no ATP Internet-Draft exists, and a
  working group draft is one a working group has adopted, so section 2 now describes the IETF
  work as intended: an individual Internet-Draft, as AIP and AAP already have, and then a request
  to a working group to adopt it. ATP-SPEC.md Section 10.4, added in
  opena2a-standards/agent-trust-protocol#116, states that ATP defines no version or suite
  negotiation: versions and suites change by specification revision, never by an exchange on the
  verification path. No BCP 14 statement is added or removed. (#59)
- §12 Coverage names the k-of-n threshold issuance of §3.1 step 8 (cosignatures from 2 of 3 key
  holders) among the requirements no fixture exercises, and adds §3.1 step 8 to the requirements
  an implementation self-attests. The atx-conformance `notCovered` list cites §3.1 step 8 and the
  paragraph did not, which the family spec-drift check `notcovered-index-agrees-with-spec`
  reported. The threshold cosignature fixture pins a credential carrying all three signatures,
  and the fixture format has no field for the number the threshold requires, so a verifier that
  never counts signatures against a threshold, or checks only the first, passes it. No verdict
  on any fixture changes.

- `scalability.md` and `sovereign-federation.md` no longer have a verifier lower a signed trust
  level or describe capabilities as authorization, which contradicted `core.md` sections 1.3 and
  1.5. `scalability.md` §9.2 said trust level 4 requests fall back to trust level 3 during a
  partition; it now says the node issues nothing at trust level 4 while the root cannot cosign
  (core.md §7 rule 4), that a request requiring trust level 4 is not met by a credential issued
  in that time, and that a credential the root cosigned earlier keeps its signed level.
  `sovereign-federation.md` §3.1, §4.1 step 5 and §4.4 said the trust level of a credential from
  a Conditional authority is capped; they now say the verifier reports the sovereign's ceiling as
  its own marker beside the signed level, which stays as signed, and that policy acts on the
  lower of the two. Section 4.4 is retitled from "Trust level downgrade across borders" to "Trust
  level ceilings across borders", so its anchor changes. Section 4.4 also said the credential
  authorizes capabilities, and the §8.1 human oversight row said the ATX shows human authorized
  capabilities; both now say `capabilities` are what the build is attested to be able to do, not
  permission, and that whether an agent may act is a broker policy decision under AAP. No BCP 14
  statement is added or removed.
- `docs/conformance.md` no longer describes the conformance suite's threshold fixture as a 2-of-3
  threshold cosignature. The fixture carries three signatures from one authority's threshold key
  set and every one of them verifies, so it pins that each declared signature verifies and not
  the threshold of `core.md` §1.3 step 5. §12 Coverage names that threshold among the
  requirements no fixture exercises, beside the threshold issuance of §3.1 step 8, and corrects
  two statements about the suite. The fixtures do not all assert `trustLevel` 4: every one but
  `wrong-issuer`, which asserts 1, does. The `conformance.json` profile does name the requirement
  each fixture exercises, in each entry's `requirement` member, and its entries do not all cite
  the same specification sections: they draw their `specRefs` from a few lists that several
  entries share, so an entry's `specRefs` name an area of `core.md`, not the requirement its
  fixture pins.
- `schemas/atx-credential-v1.1.schema.json` follows `core.md` in five places where the two
  disagreed. `taskScopes` tokens and the values of `capabilityJustification` follow the §1.5.2
  grammar `^[a-z][a-z0-9]*:[a-z][a-z0-9_]*$`; the schema allowed hyphens, underscores and a
  leading digit in the namespace, and uppercase letters, dots and hyphens in the objective, and
  checked no grammar on `capabilityJustification` at all. `capabilities` tokens and the
  keys of `capabilityJustification` follow the AIP §4.1 grammar that §14 cites, which admits the
  organization-prefixed form (`acme.example/billing:refund`) and no wildcard action; the schema
  rejected the first and accepted `db:Read.*`. `declaredPurpose: null` validates, since §1.3a.2
  rule 5 treats it as absent, as it does the empty object. `publisherDid`, `buildAttestation` and
  `scanSummary.oasbLevel` accept the empty string that §1.3a.2 rules 1 and 2 name as their value
  when unknown, so a credential with an unknown value has a valid wire form. The
  `capabilityJustification` description no longer says a verifier enforces its subset rule:
  neither reference verifier reads the member, and the subset relation is a cross-field rule the
  schema cannot express. Every atx-conformance fixture validates as it did before; the suite's
  vendored schema copy moves in its own atx-conformance change, as does a fixture and a verifier
  check for the subset rule. No normative text changes.
- `scalability.md` and `sovereign-federation.md` drop the members and mechanisms below, which
  neither the schema nor `core.md` defines. `scalability.md` §9.1 said the build plugin mints ATX
  during an issuing-node outage under a 30 day delegated signing certificate; core.md defines no
  delegated signing, so builds now queue and are issued when the node recovers. §9.3 said ATX
  issued while the log is down are marked "log pending", and that a missing log index is
  detectable; the credential has no such mark and the index is optional, so issuance pauses until
  the log accepts entries (core.md §11 commitment 3) and logging is established by the log's
  inclusion proof. `sovereign-federation.md` §7.2 said the ATX includes the Signed Tree Head that
  contains its log entry; it carries no STH, only the optional index. Section 1.1 no longer says
  an issuer that recorded no inclusion omits `transparencyLogIndex`, which read as permitting
  issuance without logging: omitting the field does not exempt the issuance from being logged
  before it takes effect. No BCP 14 statement is added or removed by these corrections.
- Section 1.3 step 6 and section 3.2 step 6 check `agentDid` against the cached revocation list,
  the key each ATP-SPEC v1.0.0-rc1 §8.1 entry carries. Both said `agentId`, which no entry in
  that list has. Section 1.3 step 6 also says the issuance envelope's `revoked` field is outside
  the signed bytes and does not stand in for the list check. Section 12, Coverage, and the
  `README.md` revocation use case say that no conformance fixture yet rejects an agent on list
  membership alone: the revocation fixture also carries `revoked: true`, so a verifier that never
  reads the list still rejects it. No BCP 14 statement changes.
- A verifier that does not list a credential's issuer rejects it as an untrusted issuer, and
  asks nobody for a cosignature. `core.md` §7 step 3 and `sovereign-federation.md` §3.2 and §4.2
  had the verifier query the root node for one, which contradicted `README.md`, `core.md` §9 and
  §11 commitment 6 (verification never makes a network call to a node) and the reference
  verifiers, which reject an unlisted issuer and make no call. The mediated path in
  `sovereign-federation.md` §4.2 now runs ahead of verification: a sovereign that wants to honor
  the authorities the root recognizes imports the root's published trust list into its own, and
  an authority it lists as Denied stays denied. A root cosignature, which trust level 4 requires,
  is made at issuance over the same canonical bytes as the first signature. The old text gave
  the cosigned credential `issuerChain` = [gov.x, opena2a.org]; under `atcVersion` 1.1 the chain
  is inside the signed bytes, so extending it after the first signature invalidated that
  signature, and it put the root last where §1.3a.2 rule 4 puts it first. The chain is now
  settled, root first, before anyone signs. `scalability.md` §7 bounds the root's load by the rate
  of issuance that needs its cosignature, not by a share of verifications. No BCP 14 statement is
  added or removed.
- `schemas/atx-credential-v1.1.schema.json` refuses an `atcVersion` 1.1 credential whose
  `signatures` array lacks an Ed25519 or an ML-DSA-65 entry, as §1.1 requires. `signatures` sits
  outside the signed bytes, so anyone relaying a credential could delete the post-quantum entry,
  or the Ed25519 one, and the schema still accepted the result. `atcVersion` 1.0 is frozen legacy
  and is not constrained. `scripts/validate_examples.py` applies an entry's `mustReject` variants,
  JSON Patch (RFC 6902) `test` and `remove` edits of the mapped example, and fails unless the
  schema refuses each one; `schemas/examples-map.json` deletes each suite from the §1.1 example in
  turn. The sentences that called the post-quantum suite optional now match §1.1: the section 0
  comparison table names Ed25519 and ML-DSA-65 libraries where it said any Ed25519 library,
  section 3.2 step 5 verifies the ML-DSA-65 signature where it verified one only if present, and
  the `scalability.md` §2.1 breakdown calls that verification required where it said optional
  path. Section 12 states that the conformance fixtures declaring `atcVersion` 1.1 with Ed25519
  signatures only fail the schema. A reference-verifier rule that rejects such a credential, and
  hybrid fixtures that pin it, are atx-conformance changes and are not part of this one. No BCP 14
  statement is added or removed.
- `README.md` no longer says the forge lab at specs.opena2a.org/lab/forge runs the same checks
  as the conformance suite. The lab signs a simplified object of its own, not `JCS(TBS)` as
  `core.md` §1.3a.2 defines it: it names its version member `atxVersion` rather than
  `atcVersion`, gives it the value `1.0` while signing members a 1.0 credential does not sign,
  and does not validate against `schemas/atx-credential-v1.1.schema.json`. The third use case's
  list of ways to check the claims yourself drops the lab, and the two use cases that still link
  it say that what it signs is not an ATX credential, so its verdicts are not conformance results.

- Section 1.3 and section 3.2 step 8 state the verification totals the rest of the repository
  states: under 5 ms on a warm cache, including the ML-DSA-65 verification that the family
  signature gate requires of a hybrid credential, and under 50 ms on a cold cache, which adds one
  DID document fetch. Both said under 2 ms warm and under 10 ms cold, which contradicted the
  section 3 plane table and `README.md` (under 5 ms) and `scalability.md` §2.1, whose step by step
  breakdown puts the ML-DSA-65 verification alone at 3 ms and a cold start under 50 ms. Section
  1.3 step 5 says ML-DSA-65 adds about three milliseconds, as §2.1 does, rather than three to
  five, which a 5 ms total could not hold, and section 3.2 step 5 says about 3 ms where it said
  under 5 ms, a bound that left nothing of the total for the other steps. Section 3.2 step 8 also
  says the issuing node is not queried in either case, as the plane table does. No normative
  text changes.
- Sections 1.5 and 10 name the same authorization layer as `README.md`: whether an agent may
  touch a given resource is a broker policy decision under AAP, and the broker can take the
  credential's verified `capabilities` as one input (§1.3a.4). Section 10 previously gave that
  role to a layer named nowhere else in this repository, and section 1.5 said capability scope
  decides whether an action is permitted, while `README.md` says capabilities are not permission.
  Section 1.5 now says `capabilities` describes which operations the build is attested to be able
  to perform, and its question for an offline observer asks whether an attested operation, not a
  permitted action, serves the declared objective. No normative text changes.
- Section 3.3, the revocation flow, says where the revocation list format is specified: ATP-SPEC
  v1.0.0-rc1 §8.1, with the schema `$id`
  `https://specs.opena2a.org/schemas/atp/revocation-list-v1.schema.json`. It also states that
  the section describes propagation and does not define the format. Section 2 item 5 names
  the same `$id` for the schema it already cited. Before this change, a reader of section 3.3
  alone could conclude the format was unspecified. No format or signature change.
- Section 3.3, revocation step 2, now says the issuing node advances the `nextSince` cursor that
  the ATP-SPEC v1.0.0-rc1 §8.1 revocation response returns. It previously had the node increment
  a version number for the revocation list, which a conforming implementation cannot carry: the
  §8.1 response holds only `revocations` and `nextSince`, and both levels set
  `additionalProperties: false`. ATP §8.1 stays the normative definition of the response. No
  normative text changes.
- The name OpenA2A AIM (Agent Identity Management) is written in full where `README.md`,
  `CONTRIBUTING.md`, `core.md` and `sovereign-federation.md` first use it in running text. `core.md`
  gains an informative paragraph at the end of "Conventions and terminology" that says what AIM is
  and that the document calls it AIM. No normative text changes.
- `README.md`'s navigation bar links AIM under its full name, because that link is the first
  place the file uses AIM. `core.md` sections 3 and 8 and `scalability.md` section 11 name the
  threat intelligence component by what it does, OpenA2A threat research, rather than by an
  internal project name. No normative text changes.
- `README.md` and `CONTRIBUTING.md` say who issues ATX and who verifies it: OpenA2A's issuing node
  is the OpenA2A Registry service, and AIM verifies ATX and does not issue it. Both files previously
  named AIM as a reference implementation. `CONTRIBUTING.md` also names the TypeScript verifier
  package, `@opena2a/atx-verify`. No normative text changes.
- `README.md` no longer says second-party implementations are tracked on a2aproject/A2A#1876, which
  is closed. It asks implementers to open an issue on this repository instead.
- The stated conformance-suite count follows the suite to **23** fixtures. atx-conformance added
  `fixtures/v1_1-no-transparency-log-index.json`, a MUST-PASS credential omitting the optional
  `transparencyLogIndex`. Every other fixture carries the field, so until now nothing in the suite
  exercised its optionality and a verifier that still required it passed the suite unchanged. The
  field is assigned by the log after signing and sits outside both signing forms, so the
  credential's canonical bytes and its signature are identical to the v1.1 baseline's. Section 12's
  fixture enumeration names it; no normative text changes.
- Section 14's transparency-log entry-type row cites its home instead of restating it: the entry
  types are registered in ATP section 5.1.1 (`registries/transparency-entry-types.json`), and ATX
  logs its issuance, revocation and attestation entries under those types. The row previously
  named its own three types, which are not the names the ATP registry uses. No governed set
  changes; this corrects where the set is defined.
- Section 14's capability-token row cites its home instead of restating it: the grammar is
  `namespace:action` per AIP section 4.1, and namespaces are reserved in AIP section 4.2. The row
  previously used a different second term for the grammar and named a product repository as the
  registry's home rather than the specification that governs it. No governed set changes; this
  corrects where the set is defined and what it is called. (The superseded wording is deliberately
  not quoted here: the family drift check counts those literals across every `*.md` in this
  repository, so restating them in a changelog would keep the check red.)

- The stated conformance-suite counts and the reference-verifier capability claims follow the
  suite: it ships **22** fixtures, not 21, and both reference verifiers now verify both declared
  signature suites. atx-conformance added `fixtures/v1_1-hybrid-mldsa-tampered.json` (a hybrid
  credential with the Ed25519 entry intact and one bit of the ML-DSA-65 signature flipped, which
  the §13 family signature gate rejects) and implemented ML-DSA-65 verification in the Python
  reference verifier via `dilithium-py` (FIPS 204). README.md and §12 carried "21 fixtures",
  "21 of 21 PASS", "Python (Ed25519 only; post-quantum verification out of scope for the Python
  stdlib stack)" and "all but the two hybrid fixtures"; all four are corrected, and the new
  fixture joins both fixture enumerations. The count half is what `conformance counts` enforces;
  the verifier-capability half is not machine-checked here, which is why it drifted.
- §13 Cryptographic agility adopts the family signature gate of AAP §9.4: every declared
  signature entry MUST verify, a verifier MUST NOT accept a credential on a subset of its
  declared signatures, and a verifier that does not implement a declared suite MUST reject
  rather than accept on the suites it does implement (AAP §8.2). §1.3 step 5 applies the same
  gate to every remaining declared signature, the ML-DSA-65 entry included. The previous
  sentence permitted classical-only acceptance with a labeling rule; under it the suite's
  Python reference verifier, which records an ML-DSA-65 entry as present without verifying
  it, accepts a credential whose ML-DSA-65 signature does not verify. A MUST-REJECT hybrid
  fixture and ML-DSA-65 verification in the Python reference are a separate atx-conformance
  change and are not part of this one. §12 discloses that all but the three hybrid fixtures
  carry Ed25519 signatures only.
- §1.3 step 2 evaluates `expiresAt` within the family clock-skew bound of ATP §10.2 (cited, not
  restated), which never extends the credential TTL or the revocation cache window.
- `transparencyLogIndex` is optional: removed from `required` in
  `schemas/atx-credential-v1.1.schema.json`. It is the log-assigned index of the credential's
  issuance entry, set after signing and outside both signing forms, so no verdict changes; §1.1
  now binds issuers to emit only the log-assigned value (omitting it when no inclusion was
  recorded) and verifiers MUST NOT read it as evidence of inclusion. The schema and §1.3a.2 text
  calling it a dead field is corrected; the conformance suite's vendored schema copy moves in its
  own atx-conformance change.
- §1.5.4 example capability `secrets:*` becomes `secrets:read`: AIP §4.1 expresses
  capabilities as `namespace:action` strings and lists no wildcard action; AIP #25 adds the
  grammar that states this and adds the `secrets` namespace to the AIP §4.2 registry.
- §12 Coverage self-attestation cites §3.3 and §6.4 rather than whole sections §3 and §6,
  matching the gap list in the same paragraph.
- Three HTML-comment anchors for the OpenA2A spec-family drift checks
  (opena2a-standards/.github#5) added under §1.3, §1.3a.2 and §12 (`opena2a-definition`:
  `atx-verification-steps`, `atx-tbs-exclusions`, `atx-conformance-coverage`); they render
  nothing and change no text.
- core.md §2 item 5 previously promised signed CRL endpoints, delta CRLs and a push
  notification format; it now states what ATP-SPEC v1.0.0-rc1 §8.1 actually defines — the
  since-timestamp revocation response, its schema and the client refresh cadence — with the
  §8.1 revocation response body left unsigned in ATP 1.0 and a signed revocation list named
  as ATP 1.1 work.

### Removed

- `coordination/a2a-sibling-issue-draft.md`, a draft of the coordination issue filed on the A2A
  project as a2aproject/A2A#1885, which is closed.

## [1.1.0] - 2026-07-03

### Added

- `core.md`: qualified document version/status header (credential format v1.1
  normative and shipped; ATP wire detail normative in ATP-SPEC v1.0.0-rc1;
  explicit note that this document never upgrades the maturity of the AIP/AAP
  layers beneath it).
- `core.md`: BCP 14 (RFC 2119 / RFC 8174) conventions section anchoring the
  MUST/SHOULD/MAY language that §1.3a and §1.5 already used.
- `core.md` §12 Conformance: three conformance targets (credential, issuer,
  verifier) and the normative link to the `atx-conformance` suite (15 byte-pinned
  fixtures, `jcs-vectors` cross-language byte-agreement gate, machine-readable
  `conformance.json` profile).
- `core.md` §13 Security considerations: consolidated threat analysis with
  agent-threat-matrix technique IDs (forgeable v1.0 fields / T-4001, bearer
  replay / T-5004, build-tooling compromise / T-9006 + T-9003, DID key
  substitution / T-4007, chain abuse / T-4004, revocation staleness, purpose-as-
  alibi, version downgrade, cryptographic agility).
- `core.md` §14 Registry considerations: IANA-style governance table for ATX
  version numbers, signature suites, DID type prefixes, purpose vocabularies,
  taskScope namespaces, capability tokens, and transparency-log entry types.
- This changelog.

### Changed

- `README.md`: status now names ATX 1.1 as the normative wire format in
  production issuance; conformance section updated from the stale 8-fixture
  description to the current 15-fixture suite with the `v1_1-*` family and the
  `jcs-vectors` gate.

The `v1.1.0` tag, on commit `b2775b4` of 2026-09-08, also carries these changes, made after the 2026-07-03 text described above:

#### Changed

- §12 and README conformance-suite counts synced to the 21-fixture suite: atx-conformance
  #22 added `v1_1-untrusted-chain-authority.json`, the MUST-REJECT fixture for the §1.3 step 4
  key-eligibility sentence (#19), and both fixture descriptions here now name it.

- §12 and README conformance-suite counts corrected to the 20-fixture suite, and
  their fixture descriptions extended to name the strict-parse family that was
  never documented here: duplicate object members rejected at any depth
  (RFC 8259 §4) and case-variant members that a last-wins JSON decoder would
  collapse rejected as `PARSE_ERROR`. Those two fixtures landed in
  atx-conformance on 2026-07-05 and 2026-07-06, after the previous sync to 18,
  so both the count and the description had been understating the suite.
- `scripts/check_conformance_counts.py` + `.github/workflows/conformance-counts.yml`:
  the stated counts are now recomputed from a checkout of atx-conformance@main
  on every push and pull request instead of being maintained by hand. The suite
  is not pinned, because the drift being caught is precisely "the suite moved and
  this repository did not". The guard also fails when a document states no count
  at all, so it cannot pass vacuously.

- §12 and README conformance-suite counts synced to the 18-fixture suite
  (atx-conformance#14 added the three rule-5 degenerate declaredPurpose
  fixtures).

- §1.3a.2 rule 5 pins the degenerate `declaredPurpose` inputs the reference
  verifiers disagreed on (atx-conformance#11): emptiness is a JSON-parse-level
  property (whitespace variants of `{}` are the empty object), and any other
  present value — including non-object values — MUST enter the TBS verbatim,
  so unsigned injected purpose content breaks the signature instead of being
  silently normalized away.
- `schemas/atx-credential-v1.1.schema.json`: `declaredPurpose` now also
  accepts the empty object (wire-tolerated, treated as absent), matching
  rule 5.

#### Added

- `schemas/atx-credential-v1.1.schema.json`: machine-readable JSON Schema
  (draft 2020-12) for the ATX credential wire form, derived from §1.1/§1.3a/§1.5
  with the atx-conformance fixtures as ground truth. All 15 fixtures validate as
  intended (14 shape-valid; `malformed-schema` fails on exactly the `atcVersion`
  registry enum).
- `scripts/validate_examples.py` + `schemas/examples-map.json` + CI workflow:
  every schema is metaschema-checked and the §1.1 example is validated against
  the schema on every push and PR.

#### Changed

- `core.md` §1.1: the credential illustration is now wire-shape-accurate and
  schema-valid — field name `atcVersion` (previously shown under the `atxVersion`
  alias), bare-hex `contentHash`, provenance-URI `buildAttestation`,
  `scanSummary` with `highFindings` and the wire spellings `cryptoServe` /
  `no-weak-crypto`, `trustScore` on the wire's 0-100 scale, full-DID `keyId`
  values, and the issuance envelope fields `id` / `revoked` / `createdAt`.
- `core.md` §2 and §14: the `did:opena2a` type-prefix set now matches the
  did-method registry — `registry` added; `a2a_agent` documented as a deprecated
  legacy alias of `agent`, not a registered type.

## [1.0.2] - 2026-06-08

### Added

- `core.md` §1.5: optional `declaredPurpose` field for ATX 1.1 — publisher-signed
  declaration of agent objective (statement, category, taskScopes,
  capabilityJustification, autonomy, dataScopes, egressScopes), governed
  vocabularies, measured breadth, and verifier guidance (never an authorization
  input, never buys trust). (#5)
- OpenA2A specs family header linking sibling specs and specs.opena2a.org.

### Changed

- `coordination/a2a-sibling-issue-draft.md` refreshed for the post-AIM-PR-#215
  shipped state. (#3)

## [1.0.1] - 2026-06-01

### Added

- `core.md` §1.3a: ATX v1.1 JCS (RFC 8785) canonical signing form — explicit TBS
  projection, determinism rules, frozen v1.0 legacy form, cross-implementation
  byte-agreement mandate, authorization-requires-v1.1 rule, and the version
  transition/downgrade-resistance rule. (#4)

## [1.0.0] - 2026-05-23

### Added

- Initial import of the ATX architecture documents (`core.md`, `scalability.md`,
  `sovereign-federation.md`) from the aim-roadmap tree, superseding ATC
  architecture v2.0 (March 2026).
- DID method unified to `did:opena2a`; AIM identity cross-linked to AIP.
- README cross-link to the `atx-conformance` suite. (#2)
