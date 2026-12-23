# ATX core architecture

**Certificate authority infrastructure for AI agents**

**Document version:** 1.2.0-draft (working text; the last final version, 1.1.0-final, is tagged v1.1.0)
**Credential format status:** ATX 1.1 is the current, normative wire format (§1.3a.2); ATX 1.0 is frozen legacy (§1.3a.1), accepted per the transition rule in §1.3a.5.
**Protocol status:** the ATP wire protocol (§2) is normatively specified in [ATP-SPEC v1.0.0-rc1](https://github.com/opena2a-standards/agent-trust-protocol/blob/v1.0.0-rc1/ATP-SPEC.md); this document defines the architecture it implements. Identity (AIP) and authorization (AAP) layers beneath this document carry their own, earlier maturity levels — a claim in this document never upgrades theirs.
**Errata:** errata/README.md, incorporated through none

Defines the Agent Trust eXtension credential format, the Agent Trust Protocol that issues and verifies it, and the architectural commitments that make the system survive at planetary scale.

This document replaces the prior ATC architecture v2.0 (March 2026). The credential is now ATX. The protocol around it is ATP. Everything else continues forward.

## Conventions and terminology

The key words "MUST", "MUST NOT", "REQUIRED", "SHALL", "SHALL NOT", "SHOULD", "SHOULD NOT", "RECOMMENDED", "NOT RECOMMENDED", "MAY", and "OPTIONAL" in this document are to be interpreted as described in BCP 14 ([RFC 2119](https://www.rfc-editor.org/rfc/rfc2119), [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174)) when, and only when, they appear in all capitals, as shown here.

Normative requirements in this document are concentrated in §1 (credential format, canonical signing forms, verification algorithm) and §12–§14 (conformance, security, registries). Sections 0 and 2–11 are architectural: they explain the system the requirements produce and constrain implementations only where they use BCP 14 key words.

OpenA2A AIM (Agent Identity Management) is the OpenA2A platform that registers agents, grants them capabilities, and verifies requests signed with an agent's key (`github.com/opena2a-org/agent-identity-management`). This document calls it AIM.

---

## 0. The reframe

Every prior trust architecture for AI agents made the same mistake. It treated a central database as the trust authority. Consumers query the database, the database returns a verdict, the database is on the critical path of every interaction.

That is a database pretending to be infrastructure. It does not scale. It puts a single party in the hot path of every agent call. It creates a single point of failure that no enterprise will accept. And it cannot become a standard because no organization will make a competitor's database the gatekeeper for their own agents.

The correct model already exists. It has operated at planetary scale for thirty years. It is called public key infrastructure.

When the internet needed certificate infrastructure, nobody built a database that every HTTPS connection queried. They built a credential system. Certificate authorities issue signed credentials. The credential travels with the entity. Any verifier checks it locally in milliseconds. CA infrastructure handles revocation and audit in the background. No CA is in the hot path for any connection.

ATX is the same model for AI agents. The Agent Trust Protocol (ATP) is how nodes communicate. The Agent Trust eXtension (ATX) is the signed credential every agent carries. The protocol is the standard. The credential is the artifact. Everything in this document follows from that distinction.

| Dimension | Database model | ATX model |
|---|---|---|
| Verification | Network query per interaction | Local check, zero network calls |
| Scalability | O(n) on query volume | O(1) on verifier path |
| Single point of failure | Registry down breaks trust | Registry down does not break verification |
| Adoption barrier | Every verifier integrates Registry API | Verify locally with standard Ed25519 and ML-DSA-65 libraries |
| Posture toward Google | Compete or be ignored | Federate and cosign |
| Regulatory posture | SaaS product that regulators evaluate | Infrastructure that regulators can mandate |

---

## 1. The Agent Trust eXtension (ATX)

The ATX is the foundational artifact of the entire architecture. It is a signed, self contained credential analogous to a TLS certificate. Every AI agent carries one. Every counterparty verifies it locally before honoring a request.

The ATX travels with the agent. When agent A calls agent B, A presents its ATX in the request. B verifies it locally. No network call. No Registry lookup. No latency. This is the property that makes the architecture scale to a billion agents.

### 1.1 ATX schema

```json
{
  "id":               "b3d0a7e2-4f6c-4b9e-9a2d-8c1e5f7a9b3c",
  "atcVersion":       "1.1",
  "agentId":          "aim_7f3a9c2e",
  "agentDid":         "did:opena2a:agent:acme-corp/billing-agent",
  "publisher":        "acme-corp",
  "publisherDid":     "did:opena2a:publisher:acme-corp",
  "version":          "2.1.4",
  "contentHash":      "3f8a1c5d9e2b7f4a6c0d8e1b5a9f3c7e2d6b0a4f8c1e5d9b3a7f0c4e8d2b6a1f",
  "buildAttestation": "https://slsa.dev/provenance/v1#acme-corp/billing-agent",
  "transparencyLogIndex": 1847293,
  "capabilities":     ["db:read", "api:call"],
  "declaredPurpose": {
    "vocabVersion": "1",
    "statement":    "Processes customer billing inquiries and issues refunds up to a supervisor-set limit.",
    "category":     "financial-operations",
    "taskScopes":   ["billing:inquiry", "billing:refund"],
    "capabilityJustification": {
      "db:read":  ["billing:inquiry"],
      "api:call": ["billing:refund"]
    },
    "autonomy":     "supervised",
    "dataScopes":   ["customer.billing", "customer.contact"],
    "egressScopes": ["api.stripe.com", "hooks.internal.acme.com"]
  },
  "behavioralProfile": {
    "checksum":       "sha256:1c5d9e2b7f4a6c0d",
    "generatedAt":    "2026-05-19T00:00:00Z",
    "observationDays": 14
  },
  "scanSummary": {
    "hma":              "passed",
    "criticalFindings": 0,
    "highFindings":     0,
    "secretless":       "clean",
    "cryptoServe":      "no-weak-crypto",
    "oasbLevel":        "L2"
  },
  "trustScore":   87.5,
  "trustLevel":   3,
  "issuedAt":     "2026-05-19T00:00:00Z",
  "expiresAt":    "2026-05-26T00:00:00Z",
  "issuerDid":    "did:opena2a:authority:opena2a.org",
  "issuerChain": [
    "did:opena2a:authority:opena2a.org"
  ],
  "signatures": [
    { "keyId": "did:opena2a:authority:opena2a.org#key-v3", "algorithm": "Ed25519",   "value": "sfxSAtxm3TwrzodrXyjph5dEBGePWAot8lz96WdlCrCDYGlHvuAYhgWF/GCzwsFDxjWXUFYTUX0DN+0ofCvRAw==" },
    { "keyId": "did:opena2a:authority:opena2a.org#pqc-v1", "algorithm": "ML-DSA-65", "value": "m5oAcs2LqmMNQmvUeQdCzXh0nBhTsFhkNCJmQeXwqUvVbTgKdRz3l" }
  ],
  "revoked":   false,
  "createdAt": "2026-05-19T00:00:00Z"
}
```

The illustration is wire-shape-accurate but its hash, signature and log-index values are placeholders — it does not verify. The machine-readable definition of this shape is [`schemas/atx-credential-v1.1.schema.json`](./schemas/atx-credential-v1.1.schema.json); the atx-conformance fixtures are the byte ground truth.

Every field is mandatory unless explicitly marked optional in the ATP spec or in this document. `transparencyLogIndex` is optional: it is the index the issuer's transparency log assigned to this credential's issuance entry (§6), set after signing and outside both signing forms (§1.3a.1, §1.3a.2). An issuer MUST NOT emit it with any value other than the one the log assigned to this credential's entry. Omitting it does not exempt the issuance from being logged before it takes effect (§11 commitment 3, §12): the field is optional, the log entry is not, so a credential without the field is not evidence that its issuance went unlogged. Verifiers MUST NOT treat its value as evidence of log inclusion; inclusion is established only by the log's own proofs (§6), for which a present index is the lookup key (ATP verification step 6). The signature block carries at minimum one Ed25519 signature and one ML-DSA-65 signature. Quantum resistance is not deferred. It ships on day one.

The version field is named `atcVersion` on the wire (earlier revisions of this document illustrated it under the alias `atxVersion`). Its value selects the canonical form the signatures cover: see §1.3a. `"1.0"` is the legacy eleven-field form; `"1.1"` signs the JCS (RFC 8785) canonicalization of a projected to-be-signed object, which brings `capabilities`, `scanSummary`, `issuerChain`, and `publisher` under the signature. `trustScore` rides the wire as a 0-100 JSON number; the v1.1 to-be-signed projection string-encodes it (§1.3a.2 rule 3). The issuance envelope fields `id`, `revoked`, and `createdAt` (plus `revokedAt`/`revocationReason` once revoked) accompany every issued credential and are excluded from the signed bytes (§1.3a.2).

`declaredPurpose` is an **optional** ATX 1.1 field (additive in 1.1; a 1.0 verifier ignores it). It is the publisher's signed, structured declaration of what the agent is *for* — an identity and attestation property, never an authorization input. Its semantics, sub-fields, and vocabulary are defined in §1.5; its treatment under the signature is defined in §1.3a.2.

`scanSummary.techniques` is an **optional** ATX 1.1 member: the Threat Matrix technique IDs (`T-NNNN`) that the summarized scan results reference (§11 commitment 2). Under 1.1 it is signed when present; its treatment under the signature is defined in §1.3a.2 rule 6.

### 1.2 ATX lifecycle

| Stage | Trigger | What happens |
|---|---|---|
| Issuance | Build plugin runs on CI merge | Issuing node mints ATX bound to this content hash and build attestation. Threshold signed. Logged to transparency log. |
| Delivery | Build completes | ATX written to build artifact. Embedded in agent container or package. No separate retrieval at runtime. |
| Presentation | Agent makes any request | ATX presented in Agent-Trust-Credential HTTP header. Inline in A2A agent card. Part of MCP server manifest. |
| Verification | Counterparty receives request | Local verification only. Signature check. Expiry check. Revocation cache check. Content hash check if deep verification. |
| Renewal | 7 days or new build | Build plugin runs again. Fresh ATX issued. Old ATX expires. Short lifetime forces rescan as a hygiene primitive. |
| Revocation | Compromise detected | Issuing node publishes to CRL. Federated push to all nodes within 60 seconds. Local verifiers refresh within 5 minutes. |

### 1.3 Local verification algorithm
<!-- opena2a-definition: atx-verification-steps -->

Any party verifying an ATX runs this sequence locally. Steps 1 through 5 require zero network calls. Step 6 uses a locally cached revocation list refreshed every 5 minutes.

1. Parse ATX. Validate schema version is supported.
2. Check the lifetime bound, then the validity window against the verifier's clock. A verifier MUST reject an ATX whose `expiresAt` lies more than the seven-day credential TTL of §1.2 plus the family clock-skew bound of ATP §10.2 after its `issuedAt` (with the 60-second bound, more than 604,860 seconds), as `EXPIRED` and whatever its clock reads: both timestamps are signed (§1.3a), so this comparison reads the credential alone, and a credential issued to outlive the TTL is rejected even before seven days have passed. The skew allowance admits a lifetime up to that sum; it does not extend the validity window. The ATX is expired at the earlier of `expiresAt` and `issuedAt` plus the seven-day credential TTL of §1.2, and it is not yet valid while `issuedAt` is in the future. Both comparisons against the verifier's clock are evaluated within the family clock-skew bound of ATP §10.2, which never extends the credential TTL of §1.2 or the revocation cache window of §3.3. An expired or not-yet-valid ATX rejects immediately.
3. Resolve issuerDid to public key using locally cached DID document. TTL is one hour. Cache miss triggers a single fetch.
4. Verify the Ed25519 signature against the cached public key. Sub millisecond on any modern CPU.
   - Key eligibility. The key a signature is verified against MUST have been resolved, as in step 3, for an authority the verifier trusts for this credential: the authority named by `issuerDid`, or, under `atcVersion` 1.1 only, an authority that the signed `issuerChain` names and that is a trusted issuer under the verifier's federation trust list (§7). A chain DID that is not a trusted issuer contributes no eligible key: the chain is signed by the very key whose eligibility is in question, so it cannot vouch for that key (§13, Delegation and chain abuse). Under `atcVersion` 1.0 `issuerChain` is unsigned (§1.3a.1) and contributes no eligible key. A signature that verifies only against some other key the verifier holds is a signature failure (`SIGNATURE_INVALID`), not an issuer failure.
5. Verify every remaining declared signature, the ML-DSA-65 signature included, under the family signature gate (§13, Cryptographic agility; AAP §9.4): a declared signature that does not verify, or whose suite this verifier does not implement, is a signature failure. The cost model of [scalability.md §2.1](scalability.md#21-what-verification-actually-costs) budgets about three milliseconds for ML-DSA-65 in a native implementation.
   - Required suites under `atcVersion` 1.1. A `1.1` credential that declares no ML-DSA-65 entry is a signature failure (`SIGNATURE_INVALID`), whether or not the entries it declares verify: the check is on the declared set, not the verified set, and a `PARSE_ERROR` (step 1) or `EXPIRED` (step 2) precedes it. The rule comes from §1.1, which requires an ML-DSA-65 signature, and from the sentence of §13 (Cryptographic agility) that rejects a `1.1` credential declaring none. It is not a requirement of the family signature gate (AAP §9.4), so a verifier checks it in addition to the gate.
   - Threshold key sets. An authority MAY hold a threshold key set: n keys, each producing its own signature, of which at least m sign every credential. The member keys and the threshold m are the ones the authority's DID document, as resolved in step 3, declares in its `thresholdKeySets` member (§1.3b). Neither a threshold stated in the credential nor the number of signatures it carries is the threshold, because the credential is signed by the keys whose sufficiency is in question. When a signature has verified under a key that this DID document declares a member of a threshold key set, the verifier MUST reject the credential unless signatures under at least m distinct member keys of that set have verified over the canonical signed bytes. Fewer is a signature failure: a credential that carries one of the three signatures of a two-of-three set is rejected although the one it carries verifies. Two signatures that verify under the same member key count once. A threshold scheme whose shares combine into one signature under one public key presents a single key here and is not a threshold key set in this sense; its threshold is enforced where it signs.
6. Check `agentDid` against locally cached CRL, the ATP-SPEC v1.0.0-rc1 §8.1 revocation response, whose entries name the revoked agent by `agentDid`. If listed, reject. If cache is stale beyond 5 minutes, refresh asynchronously but allow this request using the cached version. The issuance envelope's `revoked` field is outside the signed bytes (§1.3a.2), so it does not stand in for this check.
7. Count distinct signer authorities. If trust level 3 or higher is required, the verifier MUST reject the credential unless at least two distinct authorities have each produced a signature that this verifier has itself verified over the credential's canonical signed bytes (the form selected in step 1).
   - The authority behind a signature is the DID its `keyId` names: the `keyId` up to the first `#`, or the whole value if it contains none. A signature counts only after the verifier has resolved that DID as in step 3, confirmed the verifying key is published in the resulting DID document, and confirmed the authority is one it accepts under its federation trust list (§7).
   - Distinctness is over keys as well as names. Each authority counts once however many of its keys signed, so an Ed25519 and an ML-DSA-65 signature from one authority are one authority, and a threshold key set held by one authority is one authority, whatever its threshold (step 5 checks that threshold; it adds no authority here). Two signatures that verify under the same public key count once, whatever `keyId` values they carry.
   - Only verified signatures count. The length of `issuerChain` MUST NOT be counted, and presence in `issuerChain` MUST NOT substitute for a verified signature. The chain is a signed declaration of intended delegation order (§1.3a.2 rule 4), not evidence that the authorities it names signed anything.
8. Accept. Attach the ATX to the request context for downstream use, together with the number of distinct signer authorities this verifier itself verified in step 7 and whether it performed that count at all. Downstream use takes each value it acts on from the members this verifier read by their exact names in steps 1 to 7. A relying party MUST NOT act on a value it obtains by decoding the credential's JSON again, because a decoder that matches names, resolves escapes or keeps a repeated member differently from this verifier can return a value this verifier did not check.

A verifier that did not perform the step 7 count MUST NOT present `trustLevel` to downstream consumers as a value it has verified: it has verified the signature over the level, not the multi-authority property the level asserts at 3 and above. Before presenting a `trustLevel` of 3 or higher it MUST either perform the count of step 7, or present the level together with an explicit marker that the multi-authority property was not checked. It MUST NOT lower the level and MUST NOT omit the field: lowering asserts a level no issuer signed, and omitting removes a signed field the consumer may need. A verifier that did not perform the count reports it as not performed and MUST NOT report a count of zero or one in its place; an absent measurement is not a measured result. A consumer that receives a `trustLevel` of 3 or higher with no such marker MAY assume the verifier performed the count.

Total verification time on a warm cache is within 5 milliseconds for a native implementation, the ML-DSA-65 verification of step 5 included: the Go reference verifier measures about 0.2 milliseconds. The bound is stated per implementation class; the pure-Python reference verifier measures about 6 milliseconds, above it. A cold cache adds the one DID document fetch of step 3, for a total under 50 milliseconds ([scalability.md §2.1](scalability.md#21-what-verification-actually-costs)). The Registry is never on this path.

In step 1 the verifier dispatches on the credential's version field (`atcVersion`
on the wire): `"1.0"` selects the legacy canonical form of §1.3a.1; `"1.1"`
selects the JCS canonical form of §1.3a.2. Steps 4 and 5 verify the signature
over the bytes that form produces.

### 1.3a Canonical signing form

The signature in `signatures[]` does not cover the raw JSON body. It covers a
deterministic byte string derived from the credential. Two forms exist. A
verifier selects the form by the credential's version field; the two are never
mixed.

#### 1.3a.1 Legacy form (`atcVersion` = "1.0")

ATX v1.0 signs a pipe-delimited string of exactly eleven fields, in this order:

```
agentId | agentDid | version | contentHash | buildAttestation | issuerDid |
trustLevel | trustScore (formatted %.6f) | issuedAt (RFC 3339, UTC) |
expiresAt (RFC 3339, UTC) | "1.0"
```

The eleventh field is the literal string `1.0`, independent of any other field.
This form is **frozen**: existing v1.0 signatures depend on its exact bytes, so
it MUST NOT change. It signs neither `capabilities`, nor `scanSummary`, nor
`behavioralProfile`, nor `publisher`, nor `publisherDid`, nor `issuerChain`, nor
`transparencyLogIndex`. A holder of a valid v1.0 credential can therefore alter
any of those fields and the signature still verifies. Consumers MUST treat those
fields as unauthenticated when `atcVersion` is `1.0` (see §1.3a.4).

#### 1.3a.2 JCS form (`atcVersion` = "1.1")
<!-- opena2a-definition: atx-tbs-exclusions -->

ATX v1.1 signs `JCS(TBS)`: the [RFC 8785](https://www.rfc-editor.org/rfc/rfc8785)
JSON Canonicalization of a to-be-signed (TBS) object projected from the
credential. This brings `capabilities`, `scanSummary`, `issuerChain`,
`publisher`, and every field added in future versions under the signature
automatically.

The TBS is an **explicit projection**. An implementation MUST construct it by
setting every key below to a fully determined value; it MUST NOT rely on a
serializer's omit-empty behavior, because an omitted key and a present empty key
canonicalize to different bytes. The included keys are exactly:

```
atcVersion, agentId, agentDid, publisher, publisherDid, version, contentHash,
buildAttestation, capabilities, declaredPurpose (optional, see rule 5),
behavioralProfile, scanSummary, trustScore, trustLevel, issuedAt, expiresAt,
issuerDid, issuerChain
```

Excluded, and MUST NOT appear in the TBS: `id`; `transparencyLogIndex` (unsigned inclusion metadata, assigned by the log and set after signing; §1.1); `signatures` (the envelope being produced); `revoked`,
`revokedAt`, `revocationReason` (mutated after issuance via the CRL and the
database, so they cannot be signed at issuance); and `createdAt`.

Member names. The members of a v1.1 credential are exactly the included keys
above and the excluded members just named, and the members of each
`signatures` entry are exactly `algorithm`, `keyId` and `value`. Names are
compared code point for code point after JSON escape sequences are resolved,
so a name that differs from one of these in letter case, in a character
outside ASCII, or in any other way is another name: `ID` and `İd` (U+0130
LATIN CAPITAL LETTER I WITH DOT ABOVE) are not `id`, and `ıssuedAt` (U+0131
LATIN SMALL LETTER DOTLESS I) and `issued_at` are not `issuedAt`. A verifier
MUST reject, at §1.3 step 1, a credential that has a member with any other
name at its top level or in a `signatures` entry, whatever the member's value:
the credential does not parse (`PARSE_ERROR`). An issuer MUST NOT emit such a
member. Rules 1 and 2 below do the same for the members of `behavioralProfile`
and `scanSummary`, with a signature failure as the outcome, and rule 5
includes `declaredPurpose` as the credential writes it, so the signature
covers every name it holds. Inside `declaredPurpose` the strict parse of §1.3
step 1 also treats as a duplicate member two members of one object, at any
depth, whose names are equal once each ASCII letter `A` to `Z` in them is
replaced by its lower-case letter, each U+212A KELVIN SIGN by `k` and each
U+017F LATIN SMALL LETTER LONG S by `s`, such as `category` and `Category`,
`taskScopes` and the same name with its `k` written as U+212A, or `statement`
and `ſtatement` (whose first character is U+017F): a verifier MUST reject
such a credential as `PARSE_ERROR` even when the signature covers both
names, and an issuer MUST NOT emit one. These
three replacements are the whole fold: no other character is replaced, and
the fold reads no Unicode case table, so its result does not depend on the
Unicode version a verifier is built with. U+212A and U+017F are the two
characters outside ASCII whose Unicode case folding (Unicode 16.0) is a single
ASCII letter. A decoder that ignores letter case reads the two as one member
and keeps one of their values, so two verifiers could act on different
purposes from one credential. JSON decoders differ in which names they treat as
one: some ignore letter case, some fold Unicode case, and some map one naming
convention onto another. Without this rule, a decoder could read a member that
the signature does not cover as one it covers, and two decoders could read
different values from one credential.

Determinism rules. These are normative; they are the difference between a
credential that verifies across implementations and one that does not:

1. **Canonical empties are always present.** An absent optional string
   (`publisherDid`, `buildAttestation`) MUST be the empty string `""`. An absent
   `behavioralProfile` MUST be JSON `null`. A `behavioralProfile` whose value is
   the JSON literal `null` is absent. Any other value is present, and a present
   `behavioralProfile` is well formed only when it is a JSON object whose member
   names are exactly `checksum`, `generatedAt` and `observationDays`, compared
   exactly (a name that differs in case is a different member), in which
   `checksum` is a JSON string, `generatedAt` is a JSON string in the date-time
   form and `observationDays` is a JSON number in the integer form, both stated
   in the bullets below. A well-formed profile is projected as an object of
   exactly those three members, with `generatedAt` written in UTC to whole
   seconds (`YYYY-MM-DDTHH:MM:SSZ`) as the third bullet states. A verifier MUST
   reject a credential whose `behavioralProfile` is present and not well formed:
   the projection cannot represent it, so no signature covers it, and the
   verifier reports a signature failure (`SIGNATURE_INVALID`), exactly as it
   does for a `scanSummary` member outside its type (rule 2). A verifier MUST
   NOT project a present `behavioralProfile` to the absent form (JSON `null`)
   and MUST NOT coerce an unreadable member to a zero value, because either
   projection signs a value other than the one the credential carries and lets
   unsigned profile content ride a valid signature. This rule tests form, and
   the magnitude of `observationDays` (rule 3), not the schema's other value
   constraints, which bind the issuer as the unique technique IDs of rule 6 do:
   the `sha256:` prefix of `checksum` and a non-negative `observationDays` bind
   the issuer (§12), and a verifier MUST NOT reject a credential on them. An
   absent `capabilities` or `issuerChain` MUST be the empty array `[]`, never
   `null`.
   - The date-time form. `generatedAt` matches the `date-time` production of
     RFC 3339 §5.6 written with an upper-case `T` and `Z` and a second from
     `00` to `59` (RFC 3339 also admits a lower-case `t` and `z`, and a leap
     second `60`): a date `YYYY-MM-DD` that is a day of the Gregorian calendar
     (RFC 3339 §5.7), `T`, a time `HH:MM:SS` whose hour is from `00` to `23`
     and whose minute is from `00` to `59`, optionally a full stop and one or
     more digits of fractional seconds, and then `Z` or a numeric offset
     `+HH:MM` or `-HH:MM` whose hour is from `00` to `23` and whose minute is
     from `00` to `59`. `2026-05-19T02:00:00.9+02:00` is in this form, and
     `2026-05-19t00:00:00z`, `2026-05-19T00:00:60Z` and `2026-05-19 00:00:00Z`
     are not.
   - The integer form. `observationDays` is a JSON number written with neither
     a fraction part nor an exponent part (RFC 8259 §6), so an optional minus
     sign followed by digits: `14` is in this form, and `14.0`, `1.4e1` and
     `14E0` are not, although each has the value 14. The verifier decides the
     form from the number as the credential's JSON text writes it, not from the
     value a JSON parser returns for it. The credential schema's `integer` type
     tests the value, so it accepts `14.0`. An `observationDays` in this form
     whose absolute value is greater than 9007199254740991 is not well formed
     (rule 3).
   - The projection of `generatedAt`. The TBS holds the instant `generatedAt`
     names, in UTC and to whole seconds, as `YYYY-MM-DDTHH:MM:SSZ`: a numeric
     offset is subtracted from the local time it follows (RFC 3339 §4.2), and
     fractional seconds are dropped, not rounded, so
     `2026-05-19T02:00:00.9+02:00` is projected as `2026-05-19T00:00:00Z`. The
     signature therefore covers that second and not how the credential writes
     it: a holder can rewrite `generatedAt` as another string in the date-time
     form that names an instant in the same second, with another offset or
     other fractional digits, and the signature still verifies. A
     `generatedAt` whose instant falls outside the years `0000` to `9999` in
     UTC is not well formed, because `YYYY-MM-DDTHH:MM:SSZ` cannot write it.
2. **`scanSummary` is always a full object.** All six members
   (`hma`, `criticalFindings`, `highFindings`, `secretless`, `cryptoServe`,
   `oasbLevel`) MUST be present, zero-valued where unknown (`""` for the string
   members, `0` for the integer members). `scanSummary` MUST NOT be `null`.
   A verifier MUST reject a credential whose `scanSummary` is not an object, or
   holds any of the six members outside its type, as a signature failure
   (`SIGNATURE_INVALID`): such a member has no value in the projection, so no
   signature covers the credential. An integer member written with a fraction
   part or an exponent part, or whose absolute value is greater than
   9007199254740991, is outside its type (rule 3). An absent or
   `null` member is the zero value (above); the type test bites only a member
   that is present and outside its type.
   Its optional `techniques` member is not one of the six; rule 6 governs it.
   The member names a `scanSummary` may hold are exactly `hma`,
   `criticalFindings`, `highFindings`, `secretless`, `cryptoServe`, `oasbLevel`
   and `techniques`, compared exactly (a name that differs in case is a
   different member), and an issuer MUST NOT emit a `scanSummary` member with
   any other name. A verifier MUST reject a credential whose `scanSummary`
   holds a member with any other name as a signature failure
   (`SIGNATURE_INVALID`), as it does for a `behavioralProfile` whose member
   names are not exactly its three (rule 1): the TBS `scanSummary` carries only
   the six members and, when present, `techniques`, so no signature covers any
   other member. A verifier MUST NOT drop such a member when it rebuilds the
   signed bytes, because a member it dropped would ride a valid signature
   unsigned.
3. **`trustScore` is string-encoded.** In the TBS, `trustScore` MUST be the
   string produced by formatting the numeric score with six fractional digits
   (printf `%.6f`), e.g. `"87.500000"`. The wire credential keeps `trustScore`
   as a JSON number; the projection performs the conversion. This makes the
   integers `trustLevel`, `scanSummary.criticalFindings` and
   `scanSummary.highFindings` (rule 2), and `behavioralProfile.observationDays`
   unless `behavioralProfile` is `null` (rule 1), the only JSON numbers in the
   TBS of a conforming credential. An issuer MUST NOT emit any of them with an
   absolute value greater than 9007199254740991 (2^53 - 1), and the credential
   schema bounds each of them to at most that value. Within that range,
   implementations agree exactly on the value of an integer (RFC 8259 §6),
   whether they read it as an IEEE 754 double or keep it exact, and RFC 8785
   writes it as an integer in decimal, with neither a fraction nor an exponent
   part, which removes the RFC 8785 ECMAScript number-formatting path from
   cross-language scope entirely. Outside it they can disagree: no IEEE 754
   double has the value `9007199254740993`, so an implementation that reads it
   as one projects `9007199254740992`, and RFC 8785 writes the double
   `1000000000000000000000` as `1e+21`, while an implementation that keeps the
   integer writes its 22 digits. Each of these members is in the integer form
   that rule 1 states for `observationDays` only when the credential's JSON
   text writes it with neither a fraction part nor an exponent part (RFC 8259
   §6): `3` is in this form, and `3.0`, `3e0` and `0.3E1` are not, although
   each has the value 3. The verifier decides the form from the number as the
   credential's JSON text writes it, not from the value a JSON parser returns
   for it. The credential schema's `integer` type tests the value, so it
   accepts `1.0` and `1e0` at `trustLevel`, `scanSummary.criticalFindings` and
   `scanSummary.highFindings`. Implementations write different bytes for a
   number outside the form: Node.js `JSON.stringify` writes the parsed `1.0`
   and `3e0` as `1` and `3`, and Python `json.dumps` writes them as `1.0` and
   `3.0`. A verifier MUST reject a credential that carries `trustLevel`,
   `scanSummary.criticalFindings`, `scanSummary.highFindings` or
   `behavioralProfile.observationDays` as a JSON number written with a
   fraction part or an exponent part, or with an absolute value greater than
   9007199254740991, as a signature failure (`SIGNATURE_INVALID`), as it does
   for a `behavioralProfile` that is not well formed (rule 1) and a
   `scanSummary` member outside its type (rule 2): the projection cannot
   represent such a value in bytes that every implementation reproduces, so no
   signature covers it. An issuer MUST NOT emit any of them outside the
   integer form. A credential that is not conforming can carry other
   JSON numbers into the TBS: rules 5 and 6 carry a present `declaredPurpose`
   and a present `scanSummary.techniques` into it verbatim, whatever they
   hold, so a number at any depth of either member, or one that is the
   member's whole value, reaches the TBS. A verifier MUST reject a credential
   whose projection would carry a JSON number into the TBS at a member other
   than the four integers above, in `declaredPurpose`, in
   `scanSummary.techniques` or elsewhere, when that number is written with a
   fraction part or an exponent part or its absolute value is greater than
   9007199254740991, as a signature failure (`SIGNATURE_INVALID`): with the
   ECMAScript number-formatting path out of cross-language scope, the
   projection cannot represent such a number in bytes that every
   implementation reproduces, so no signature covers it. The verifier decides
   the form from the number as the credential's JSON text writes it, as rule 1
   decides the integer form of `observationDays`, not from the value a JSON
   parser returns for it, so `1.0`, `1e2` and `1E0` are outside the form. A
   number in `declaredPurpose` or `scanSummary.techniques` that is in the
   integer form and whose absolute value is at most 9007199254740991 is
   carried into the TBS verbatim, as rules 5 and 6 carry the member that
   holds it, and RFC 8785 writes it in decimal, as it writes the four
   integers above.
4. **`issuerChain` is root-first and order-significant.** Element 0 is the root
   authority. JCS preserves array order and never sorts arrays, so reordering the
   chain changes the signed bytes.
5. **`declaredPurpose` is presence-based (the one optional top-level member).** Unlike
   every other top-level member, an absent `declaredPurpose` is **omitted from the TBS entirely**,
   not emitted as a canonical empty. A credential MUST emit the key only when the
   publisher declared a purpose, and then as a fully-populated object (§1.5); a
   credential with no declared purpose produces the exact bytes it would have
   produced before this field existed, so every previously pinned v1.1 vector and
   signature stays valid. The JSON literal `null` and an empty object `{}` are
   both treated as "absent" and MUST also be omitted, so there is no
   present-but-empty form to disagree on. Emptiness is decided at the JSON
   parse level: any serialization that parses to the empty object (including
   whitespace variants such as `{ }`) is the empty object. A present value
   that is **anything else — including a non-object value (array, string,
   number, boolean) — MUST be included in the TBS verbatim**; a verifier MUST
   NOT normalize an unexpected value away, because silently omitting it would
   let unsigned purpose content ride a valid signature (the injection the
   conformance suite pins with its `v1_1-declared-purpose-*-injected`
   fixtures). A JSON number in such a value, or a number that is the value, is
   carried only in the integer form and range that rule 3 states, and rule 3
   gives the outcome for one outside them. This is a deliberate, documented
   exception to the "canonical empties are always present" rule above; it is the
   pattern every future *optional* additive field follows. When the key is
   present, JCS sorts its member names like any other nested object and it sits
   between `contentHash` and `expiresAt` in the canonical output.
6. **`scanSummary.techniques` is presence-based, as rule 5.** The optional
   `techniques` member of `scanSummary` is an array of Threat Matrix technique
   IDs, each a `T-NNNN` string (§11 commitment 2). Its entries are unique, as
   the schema's `uniqueItems` requires: a `techniques` that lists the same ID
   twice is invalid, the credential that carries it is not conforming (§12),
   and an issuer MUST NOT emit one. An absent `techniques` is
   **omitted from the TBS `scanSummary`**, not emitted as a canonical empty, so a
   credential that carries none produces the exact bytes it produced before
   this member existed. The JSON literal `null` and the empty array `[]` (any
   serialization that parses to it) are both treated as absent and MUST also be
   omitted. A present value that is anything else, including a non-array value
   or an array that repeats an ID, MUST be included in the TBS `scanSummary` verbatim and in wire order: JCS
   preserves array order, and a verifier MUST NOT sort, deduplicate or drop it,
   because a value it dropped would ride a valid signature unsigned. Removing
   a repeated ID does not make the list valid; it signs a list other than the
   one the credential carries. Uniqueness, like the value constraints rule 1
   names, binds the issuer (§12), and a verifier MUST NOT reject a credential
   because its `techniques` repeats an ID. As in
   `declaredPurpose` (rule 5), a JSON number in such a value, or a number that
   is the value, is carried only in the integer form and range that rule 3
   states. When present it is the last member of the canonical `scanSummary`,
   after `secretless`.
7. **`issuedAt` and `expiresAt` are written in UTC to whole seconds.** In the
   TBS, `issuedAt` and `expiresAt` MUST each be the instant its value in the
   credential denotes, written in UTC to whole seconds (`YYYY-MM-DDTHH:MM:SSZ`),
   as rule 1 writes `behavioralProfile.generatedAt`. For all three members the
   projection applies a time-zone offset instead of keeping it and drops a
   fractional second instead of rounding it: `2026-05-19T02:00:00.900+02:00`
   and `2026-05-18T23:30:00-00:30` are each projected as
   `2026-05-19T00:00:00Z`. A wire value written with a numeric offset (`+00:00`
   included) or with a fractional second is therefore not carried into the TBS
   verbatim, and two wire values that fall in the same UTC second have the same
   projection, so the signature covers these members to the second and not the
   text of the wire value. A wire value whose instant falls in UTC outside the
   years 0000 to 9999 has no `YYYY-MM-DDTHH:MM:SSZ` form, and a verifier MUST
   reject a credential that carries one in any of these members rather than
   write a year of more than four digits, or a negative year, into the TBS. A
   numeric offset can carry a valid RFC 3339 value there:
   `9999-12-31T23:59:59-01:00` is the instant 10000-01-01T00:59:59 in UTC, and
   `0000-01-01T00:00:00+01:00` is an instant in the year before 0000. An
   `issuedAt` or `expiresAt` that is such a value does not parse, and the
   verifier rejects the credential at §1.3 step 1, before the validity window
   of step 2 is read. A `behavioralProfile` whose `generatedAt` is such a value
   is not well formed (rule 1), and the verifier reports a signature failure
   (`SIGNATURE_INVALID`). An issuer MUST NOT emit such a value.

The Ed25519 threshold signatures and the ML-DSA-65 hybrid signature are all
computed over the **same** `JCS(TBS)` bytes. JCS itself sorts object member names
by UTF-16 code unit, preserves array order, applies minimal JSON string escaping
(only `"`, `\`, and the control range below U+0020 are escaped; every other code
point, including all non-ASCII, is emitted as raw UTF-8), and emits no
insignificant whitespace.

#### 1.3a.3 Cross-implementation byte agreement is mandatory

Because issuance (Go), the offline verifier (Go), the conformance verifiers
(Go and Python), and the Secretless broker (TypeScript) each canonicalize
independently, a v1.1 credential is only interoperable if all of them produce
identical `JCS(TBS)` bytes. The normative byte vectors and the cross-language
agreement gate live in
[`atx-conformance/jcs-vectors`](https://github.com/opena2a-standards/atx-conformance/tree/main/jcs-vectors).
A conformant implementation MUST reproduce, byte-for-byte, the
`expected.canonicalHex` of every vector there.

#### 1.3a.4 Authorization on signed fields requires v1.1

A consumer that makes an authorization or trust decision on `capabilities`,
`scanSummary`, `issuerChain`, or `publisher` MUST require `atcVersion` to be
`1.1` or later. Under `1.0` those fields are not covered by the signature
(§1.3a.1) and a credential holder can forge them. This binds the Secretless AAP
grant path, which gates on the verified `capabilities`: once issuance is v1.1, a
forged `capabilities` value changes `JCS(TBS)` and fails signature verification,
so the grant policy never sees it.

#### 1.3a.5 Version transition

When issuance moves from `1.0` to `1.1`, verifiers MUST accept both forms for one
credential TTL (seven days), after which all live credentials are v1.1 and
verifiers MAY reject `1.0` for capability-gated decisions per §1.3a.4. The
`atcVersion` value is itself inside the v1.1 TBS, so an attacker cannot strip a
`1.1` credential down to the `1.0` form: the legacy verifier would recompute a
pipe string the v1.1 signature never covered, and verification fails closed.

### 1.3b Threshold key set declaration

An authority declares the threshold key sets that §1.3 step 5 checks in a
`thresholdKeySets` member of its DID document, which this section defines. A DID
document whose `thresholdKeySets` member is absent or an empty array declares
none. §1.3 step 5 reads the member from the DID document resolved for the
authority as in §1.3 step 3, and a credential cannot supply it. A verifier reads
the member from that document's JSON, and no processing step it runs first may
remove it.

```json
{
  "id": "did:opena2a:authority:opena2a.org",
  "thresholdKeySets": [
    {
      "members": [
        "did:opena2a:authority:opena2a.org#key-1",
        "did:opena2a:authority:opena2a.org#key-2",
        "did:opena2a:authority:opena2a.org#key-3"
      ],
      "threshold": 2
    }
  ]
}
```

The illustration leaves out the document's `verificationMethod` entries, which
publish the three keys, and its other members. It declares `#key-1` to `#key-3`
a two-of-three set: a credential whose only signature under the set verifies
under `#key-2` is rejected, and one with verifying signatures under `#key-1` and
`#key-3` meets the threshold.

1. `thresholdKeySets` is an array of set objects, one per threshold key set. A
   set object has exactly two members, `members` and `threshold`.
2. `members` lists the set's n member keys: a non-empty array of strings, each
   the `id` of a verification method that the DID document publishes. A string
   or an `id` that begins with `#` is read with the document's `id` in front of
   it, so `#key-1` and `did:opena2a:authority:opena2a.org#key-1` name the same
   verification method.
3. `threshold` is the threshold m, an integer from 1 to n.
4. No two strings in the document's sets, whether in one set or in two, name
   verification methods that carry the same public key. A member key is the
   public key that a member's verification method carries, not the method's
   `id`: a signature that verifies under that public key is a signature under the
   member key whichever verification method its `keyId` names, as §1.3 step 7
   counts keys, not `keyId` values. Each member key therefore belongs to one
   set, and the n member keys of a set are distinct.

A verifier MUST check a `thresholdKeySets` member, wherever a DID document it
resolves as in §1.3 step 3 carries one, against rules 1 to 4. If the member
breaks any of them, a signature under any key that document publishes is a
signature failure (`SIGNATURE_INVALID`), whether or not it verifies. A verifier
MUST NOT treat a member that breaks a rule as absent, and MUST NOT set aside only
the set that breaks it: either would let a key the authority meant to be a
member verify a credential alone.

### 1.4 ATX versus TLS certificate

| Property | TLS certificate | ATX |
|---|---|---|
| What it identifies | A domain or server | An AI agent, its build, its behavior |
| Who issues | Certificate authority (DigiCert, Let's Encrypt) | ATP authority (OpenA2A root, enterprise nodes, sovereign nodes) |
| How it verifies | Local chain validation, OCSP | Local signature check, cached CRL |
| Revocation | CRL or OCSP stapling | Federated CRL with push propagation under 60 seconds |
| Transparency | Certificate Transparency log | ATP transparency log (RFC 6962 compatible) |
| Expiry | 90 days to 1 year | 7 days (forces rescan as hygiene) |
| Contains behavior | No, identity only | Yes. Scan results, capabilities, behavioral profile |

### 1.5 Declared purpose (optional)

`declaredPurpose` is the publisher's structured, signed declaration of what an
agent is *for*. `capabilities` describes an agent's *reach* — which operations its
build is attested to be able to perform. `declaredPurpose` declares its
*objective* — what those operations are meant to accomplish. The two are
independent axes: capability scope answers "what was this build attested to be
able to do?"; declared purpose lets an offline observer ask the separate question
"does this attested operation serve the declared objective?". Neither is
permission: whether an agent may touch a given resource is a broker policy
decision under AAP (§10).

The field is **optional and additive** in ATX 1.1. It is signed as part of the
v1.1 TBS when present (§1.3a.2, rule 5), which makes a declaration **binding,
attributable, and non-repudiable**: a publisher cannot later deny what its agent
claimed to be for. The issuing authority attests *that this is what was declared*,
not that it is true — the same trust split as a TLS certificate's Subject fields.

#### 1.5.1 What it is not

- **Never an authorization input.** The local verification algorithm (§1.3)
  gains no purpose gate. Acceptance stays signature + expiry + revocation + chain.
  A verifier MAY attach `declaredPurpose` to the request context (step 8) for its
  own out-of-band policy, but OpenA2A's accept/reject path is purpose-blind.
- **Never inferred.** `declaredPurpose` is publisher-declared and stable. It is
  not a model's judgment of what an agent is doing; that is detection output and
  lives in a separate plane (§3, Intelligence). Declared purpose is identity;
  inferred intent is detection. The two are never conflated, and inferred intent
  is never written into a credential or a DID document.

#### 1.5.2 Sub-fields

| Sub-field | Req? | Type / rule |
|---|---|---|
| `vocabVersion` | core | the purpose-vocabulary version this declaration was issued against (currently `"1"`), so a later vocabulary revision never silently re-interprets an old credential. |
| `statement` | core | string, ≤ 280 chars. Human- and audit-readable intent. Secondary: it is attacker-controllable content, so it is judged only by a non-generative classifier and is never the sole basis for a machine judgment. |
| `category` | core | one value from the closed core vocabulary (§1.5.3) or an org-namespaced custom value (`<org>.<name>`). |
| `taskScopes` | core | array of `namespace:objective` tokens, grammar `^[a-z][a-z0-9]*:[a-z][a-z0-9_]*$`, at the *objective* level. The primary machine-comparable anchor. |
| `capabilityJustification` | core | map of each granted `capability` → the `taskScope(s)` it serves. Keys MUST be a subset of `capabilities`. Ties reach to objective and drives the breadth measure (§1.5.4). |
| `autonomy` | optional | enum `supervised` \| `human_in_loop` \| `autonomous`. |
| `dataScopes` | optional | array of declared data domains the agent operates over. An in-scope action touching an undeclared data domain is a detectable tell. |
| `egressScopes` | optional | array of declared external destinations (hostnames/domains; no paths, no secrets). An in-scope action egressing to an undeclared destination is the covert-exfiltration tell — the degree of freedom a faithfully-declared action type can still be abused in. |

No sub-field carries PII or secrets: the object is signed, travels with every
request, and may be written to the transparency log.

#### 1.5.3 Vocabulary

`category` and the `taskScope` namespaces are **governed, versioned vocabularies**
— closed core plus org-namespaced custom — managed like the capability registry.
The core `category` values (vocab v1) and the breadth class and sensitivity
class of each are below. The same table is published as the registry file
[`schemas/purpose-category-classes-v1.json`](./schemas/purpose-category-classes-v1.json).

| Category | Breadth class | Sensitivity class |
|---|---|---|
| `customer-support` | `moderate` | `elevated` |
| `financial-operations` | `moderate` | `critical` |
| `data-analysis` | `moderate` | `standard` |
| `data-engineering` | `broad` | `elevated` |
| `software-development` | `broad` | `elevated` |
| `devops-automation` | `broad` | `critical` |
| `security-operations` | `broad` | `critical` |
| `content-generation` | `narrow` | `standard` |
| `research-assistant` | `narrow` | `standard` |
| `sales-marketing` | `moderate` | `elevated` |
| `hr-people-ops` | `moderate` | `critical` |
| `legal-compliance` | `moderate` | `elevated` |
| `healthcare-clinical` | `moderate` | `critical` |
| `device-control` | `broad` | `critical` |
| `agent-orchestration` | `broad` | `elevated` |

Breadth classes, narrowest first, are `narrow`, `moderate` and `broad`; §1.5.4
gives the number of capability namespaces each admits. Sensitivity classes,
least sensitive first, are `standard`, `elevated` and `critical`; the
sensitivity class does not enter the breadth measure. There is deliberately no
catch-all category. Custom categories (`<org>.<name>`) default to the broadest,
most sensitive class (`broad`, `critical`) until reviewed, so custom is never a
cheap way to claim a narrow profile. The reserved core `taskScope` namespaces
(vocab v1) are: `support`, `billing`, `accounting`, `analytics`, `dataops`,
`dev`, `ci`, `infra`, `secops`, `content`, `research`, `crm`, `people`, `legal`,
`clinical`, `device`, `orchestrate`. A non-reserved namespace is a custom org
taskScope.

`security-operations` and `device-control` are legitimately dual-use (a security
agent's behavior resembles an attacker's; device control has physical-world
impact). They may not be declared with a narrow breadth, and their
`capabilityJustification` must enumerate each sensitive capability explicitly —
no wildcard.

#### 1.5.4 Breadth is measured, not claimed

Purpose breadth is computed from `capabilityJustification`, not from how
taskScope tokens are named (which an adversary could craft to sound narrow). The
measure is the count of distinct capability *namespaces* across all
justification entries; a "narrow" declaration that justifies `secrets:read`,
`network:connect`, and `system:exec` scores broad regardless of its token names.
A capability's namespace is everything before its colon, an organization's
domain prefix included (`acme.example/billing:refund` is in namespace
`acme.example/billing`), and two capabilities in one namespace count once. A
count of 0 or 1 is `narrow`, 2 is `moderate`, and 3 or more is `broad`. The
effective breadth class is the broader of that computed class and the
category's class (§1.5.3): a computed breadth above the category's class raises
the floor; it never lowers it. The vectors in
[`schemas/purpose-breadth-vectors-v1.json`](./schemas/purpose-breadth-vectors-v1.json)
pin the measure for the §1.1 example (kept at `moderate`), for the declaration
above filed under `customer-support` (raised to `broad`), and for a
one-namespace `software-development` declaration (not lowered from `broad`).
An over-broad declaration is therefore a visible, scoreable downgrade rather
than a free pass — the property that makes a vague "cover everything" purpose
useless as cover.

#### 1.5.5 Verifier and trust guidance

- **Absence MUST NOT cause rejection.** During the optional phase a verifier that
  refuses credentials lacking `declaredPurpose` fragments the network. Absence is
  at most a weak telemetry signal ("an agent executing a sensitive sequence
  without a declared purpose"), never a hard gate.
- **A declared purpose does not buy trust.** Purpose specificity sets *detection
  sensitivity* — a narrow declaration is held to a tighter consistency test — but
  it MUST NOT raise an agent's trust prior. Otherwise a signed, coherent-looking
  purpose becomes an alibi that suppresses scrutiny while the agent covertly does
  something else. The declaration tightens the test; it does not vouch for intent.
- **The declaration never rejects.** A verifier MUST NOT reject a credential
  for what a present `declaredPurpose` declares: a sub-field that is missing
  or outside the rules of §1.5.2 or the vocabulary of §1.5.3, the subset rule
  of §1.5.2 included, is not a rejection ground. The strict parse of §1.3
  step 1 and the signing-form rules of §1.3a.2 still apply to the object as
  to every other signed member: a duplicate object member at any depth,
  inside `declaredPurpose` included, is a `PARSE_ERROR` (the rejection the
  conformance suite pins with `v1_1-duplicate-purpose-member`), as is a pair
  of members of one object inside `declaredPurpose` whose names are equal
  under the fold of §1.3a.2, Member names (ASCII letter case, U+212A KELVIN
  SIGN to `k` and U+017F LATIN SMALL LETTER LONG S to `s`), and a JSON
  number in it written with a fraction part or an exponent part, or whose
  absolute value is greater than 9007199254740991, is a signature failure
  (`SIGNATURE_INVALID`) under §1.3a.2 rule 3, because no signature covers it.
  The object is signed (§1.3a.2 rule 5), so a `capabilityJustification` key
  outside `capabilities` is the issuer's non-conformance, not the holder's; a
  consumer that computes breadth (§1.5.4) counts that key's namespace like any
  other, so such a key can only raise the breadth class, never lower it, and a
  consumer MAY record it as an issuer defect. The subset rule binds the issuer
  (§12).

---

## 2. The Agent Trust Protocol (ATP)

ATX is the artifact. ATP is the protocol that issues, verifies, revokes, and federates ATX credentials.

ATP defines five things:

1. **The ATX format itself.** Schema, signature suite, encoding rules. Published as an open standard.
2. **The DID method `did:opena2a`.** How publishers, agents, and authorities are named. How keys are bound to identities. How key rotation works without breaking existing credentials. The `did:opena2a` string form, its ABNF and the unescaped form that signed ATX artifacts carry, is defined in [`did-method-opena2a`](https://github.com/opena2a-standards/did-method-opena2a) Sections 3.1 and 3.1.1 and is cited here rather than restated. Type prefixes registered: `registry`, `authority`, `publisher`, `agent`, `mcp_server`, `ai_tool`, `llm`, `skill` (`a2a_agent` is a deprecated legacy alias of `agent`, not a registered type). Shared with AIP (Agent Identity Protocol) and ATP-SPEC v1.0.0-rc1.
3. **The transparency log format.** RFC 6962 binary Merkle tree. Signed Tree Head schema. Inclusion and consistency proof formats.
4. **The federation protocol.** How nodes register with each other, exchange public keys, cosign credentials, propagate revocations, and maintain trust lists.
5. **The revocation list format.** ATP-SPEC v1.0.0-rc1 §8.1 defines the since-timestamp revocation response, its schema (`$id` `https://specs.opena2a.org/schemas/atp/revocation-list-v1.schema.json`), and the client refresh cadence. That response body is **not signed** in ATP 1.0 — authenticity rides on the transport and on each entry's transparency-log index — and §8.1 records signing it as an open question for a future revision; a signed revocation list, delta CRLs and a push-notification format are ATP 1.1 work, not ATP 1.0 guarantees.

ATP is the standards play. ATX is the wedge. We intend to propose ATP to A2A as the trust binding A2A is missing today; no A2A pull request proposes it yet. Our open A2A pull request #1496 is a separate identity and trust framework proposal that names neither ATP nor ATX. Our open A2A pull request #1850, a roadmap document, links ATP and ATX only as a spec set tracked separately. We opened two coordination issues for that set. We closed #1876 on 2026-06-15 as a duplicate of #1885, and #1885 was converted to a discussion on 2026-06-23 after a comment called it open-ended exploration rather than an actionable change to the A2A specification or SDKs. We intend to take ATP to the IETF. No ATP Internet-Draft exists yet: the plan is to submit ATP as an individual Internet-Draft, as AIP (`draft-fane-opena2a-aip`) and AAP (`draft-fane-opena2a-aap`) already are, and then to ask an IETF working group to adopt it. We push the transparency log conformance criteria into the same model the WebPKI uses for CA acceptance.

The credential is the wedge because every agent carries one. The protocol is the moat because once it is in the spec, every implementer is using ours.

---

## 3. The five planes

The architecture operates across five planes. Each has a clear owner. Each can be understood independently.

| Plane | Owner | What it does |
|---|---|---|
| Issuance | Issuing node CA service | Receives build attestations from CI. Mints ATX. Threshold signs. Logs to transparency log. This is the only plane where a node sits in the request path. |
| Verification | Any verifier, locally | Signature check, expiry check, CRL check. All local. Issuing node never queried during verification. Within 5 ms on a warm cache in a native implementation; the pure-Python reference verifier measures about 6 ms. |
| Revocation | Issuing node plus federation | Federated CRL published and pushed to all nodes within 60 seconds. Verifiers cache locally, refresh every 5 minutes. |
| Transparency | Issuing node plus monitors | Append only RFC 6962 Merkle tree. STH published every 5 minutes. Independent monitors verify consistency. Anyone can run a monitor. |
| Intelligence | OpenA2A threat research plus NanoMind | Semantic anomaly detection, behavioral twin aggregation, NanoMind routing for natural language queries, UNAUTHORIZED_CHANGE detection. Async. Never on any critical path. |

### 3.1 Issuance flow

This is the only flow where the issuing node is synchronously required. It happens once per build, not per agent interaction.

1. Developer merges PR. CI triggers build.
2. Build plugin exchanges GitHub OIDC token for short lived ATP build token. 15 minute TTL, scoped to this repo and run ID, replay protected via jti table.
3. Build plugin verifies HMA and Secretless tool binaries against their own ATX credentials. If either fails, the build aborts. Compromised security tools never execute.
4. Build plugin runs HMA, Secretless, CryptoServe scans. Collects JSON results.
5. Build plugin computes content hash of the build artifact.
6. Build plugin constructs build attestation JSON. Signs with ephemeral OIDC derived key. Posts to issuing node.
7. Issuing node verifies attestation signature. Writes attestation to transparency log. Receives log index.
8. Issuing node constructs ATX. The issuing node requests threshold cosignatures from 2 of 3 key holders. Once a signature under one of the three keys verifies, a verifier rejects the credential unless signatures under at least 2 distinct keys of the three verify (§1.3 step 5). Adds transparency log index.
9. If an enterprise or sovereign node is in the issuerChain, the issuing node requests cosignature from that node's API.
10. Issuing node returns signed ATX to build plugin.
11. Build plugin embeds ATX in the deployment artifact. Writes to build outputs.

Total time under 90 seconds. The developer merges a PR and the agent has a fresh, signed, transparency log backed credential before the deployment pipeline finishes.

### 3.2 Verification flow

This flow has zero issuing node involvement. It runs thousands of times per second across the ecosystem.

1. Verifier receives request. Extracts Agent-Trust-Credential header or the atx field from an A2A agent card or MCP manifest.
2. Parse ATX. Check atcVersion is supported. Check the lifetime bound of §1.3 step 2: reject an ATX whose `expiresAt` lies more than the seven-day credential TTL of §1.2 plus the family clock-skew bound of ATP §10.2 after its `issuedAt`, whatever the verifier's clock reads. Check the validity window of §1.3 step 2 against the verifier's clock: the ATX is expired at the earlier of `expiresAt` and `issuedAt` plus the seven-day credential TTL of §1.2, and it is not yet valid while `issuedAt` is in the future, both within the family clock-skew bound of ATP §10.2. Reject an expired or not-yet-valid ATX. Under 0.1ms.
3. Look up issuerDid in local DID document cache. TTL one hour. Cache hit proceeds. Cache miss does a single fetch and caches the result. Under 1ms on hit.
4. Verify Ed25519 signature against cached issuer public key. Under 1ms.
5. Verify the ML-DSA-65 signature, which every credential carries beside the Ed25519 one (§1.1). About 3ms in the native cost model of [scalability.md §2.1](scalability.md#21-what-verification-actually-costs).
6. Check agentDid against locally cached CRL. TTL 5 minutes. If listed, reject. If cache miss, queue async refresh and allow this request on the cached version. Under 0.1ms.
7. Optionally verify contentHash against the known artifact for deep verification.
8. Accept. Warm cache total in a native implementation: within 5 ms, the ML-DSA-65 verification of step 5 included. The pure-Python reference verifier measures about 6 ms. A cold cache adds the one DID document fetch of step 3, for a total under 50ms ([scalability.md §2.1](scalability.md#21-what-verification-actually-costs)). The issuing node is not queried in either case.

### 3.3 Revocation flow

Revocation speed is the measure of how quickly a compromised agent stops being trusted. Target: under 60 seconds from revocation event to rejection at all subscribed verifiers. Hard upper bound: 5 minutes for any verifier still on its cached CRL.

**Wire format.** The revocation list that verifiers fetch and cache (§3.2 step 6) is specified in ATP-SPEC v1.0.0-rc1 §8.1, and its machine-readable shape is the schema with `$id` `https://specs.opena2a.org/schemas/atp/revocation-list-v1.schema.json`. This section describes how a revocation propagates; it does not define that format. A signed revocation list, delta CRLs and a push-notification format are ATP 1.1 work (§2 item 5). The revocation notice that step 3 pushes between federation nodes is a message of the federation protocol (§2 item 4), not a delta CRL served to verifiers, and this section does not define its format either.

1. Revocation trigger fires. Examples: CONTENT_HASH_VIOLATION, manual revocation, security incident, ATX expiry with failed reissuance.
2. Issuing node marks ATX as revoked. Adds REVOCATION entry to transparency log. Advances the `nextSince` cursor that the ATP-SPEC v1.0.0-rc1 §8.1 revocation response returns.
3. Issuing node pushes a revocation notice, the federation protocol message (§2 item 4) that names the revoked ATX, to all active federation nodes via HTTP POST with HMAC signature. Under 5 seconds. The notice is node-to-node only: it is not a CRL delta, a format that is ATP 1.1 work (§2 item 5).
4. Federation nodes receive the notice, add the revoked ATX to their local CRL, acknowledge. Nodes failing to acknowledge within 30 seconds are flagged offline.
5. CDN cached CRL endpoint invalidated. Fresh CRL available immediately.
6. SSE event published to all subscribers as a trust_changed event for this agentId.
7. Verifiers detect the revocation on next request from this agent. Reject.

---

## 4. Developer reported trust

The old architecture had OpenA2A monitoring packages for changes. Wrong frame. It made OpenA2A reactive, polling the ecosystem to discover changes the developer already caused.

The right model: developers report changes through the build plugin. The system monitors for changes that bypassed developer reporting. Those bypasses are the attacks.

| Scenario | Architecture response |
|---|---|
| Developer pushes code and builds | Build plugin reports the change. ATX issued immediately. Registry updated. No polling. Developer is the reporter. |
| Attacker force pushes a tag, no build | New content hash exists in npm or GitHub with no corresponding ATX. Global webhook feed catches the version event. Issuing node asks: does a valid ATX exist for this content hash? No equals UNAUTHORIZED_CHANGE. Trust drops immediately. |
| Incomplete credential rotation | AIM revocation is cryptographic. All federation nodes notified via push within 60 seconds. No manual rotation process to miss vectors. |
| Legitimate version with no build plugin yet | Treated as trust level 2 (Listed). No ATX, no higher trust. Developer is incentivized to adopt the build plugin to lift their agents to level 3 or higher. |

### 4.1 Why this scales O(1) not O(n)

The old webhook model required one subscription per package. 1.1 million packages equals 1.1 million subscriptions to manage. That does not scale and it is operationally fragile.

The new model uses exactly two global subscriptions regardless of package count:

* One npm registry level webhook feed. Receives all npm publish and unpublish events globally.
* One GitHub org level webhook. Receives all push and tag events for linked repositories.

For each event received, the issuing node asks one question. Does a valid ATX exist for this content hash? Single indexed lookup. Under 1 millisecond regardless of whether the system contains 1 million or 1 billion packages.

### 4.2 The build plugin as trust anchor

The build plugin is not a convenience feature. It is the cryptographic anchor that makes the entire trust model work. Without it, the issuing node is guessing about package integrity from the outside. With it, the developer is making a verifiable attestation from the inside.

The build plugin produces four things in sequence:

1. **Tool integrity verification.** Before running HMA or Secretless, verify their content hashes against their own ATX credentials. The security tools verify themselves before they run. This is the exact defense against the Trivy attack. If HMA were compromised and its binary changed, its ATX would not verify and the build would fail before the compromised tool ran.
2. **Security scans.** HMA, Secretless, CryptoServe. Results embedded in the ATX.
3. **Build attestation.** Signed record of this build. Commit hash, content hash, tool versions, scan results, builder identity, OIDC derived ephemeral key. Written to transparency log before the ATX is issued.
4. **ATX issuance request.** Issuing node receives the build attestation, issues the ATX, signs with threshold keys (§1.3 step 5 says when a verifier checks their threshold), logs issuance, returns ATX to the build environment.

---

## 5. Runtime self attestation

This closes the gap prior architectures missed entirely. Build time attestation proves what was built. Runtime self attestation proves what is actually running.

When an agent process starts, ARP executes the following before the agent handles any request:

1. Compute SHA-256 of the running binary.
2. Extract embedded ATX from the binary, written there by the build plugin.
3. Verify ATX signature. Verify not expired. Verify not revoked via CRL check.
4. Verify that the running binary's content hash matches the ATX contentHash field. If mismatch, the binary has been modified after attestation. ARP kills the process and logs a RUNTIME_INTEGRITY_VIOLATION event.
5. Begin behavioral twin observation. L0 rules active immediately. L1 model loads from fleet baseline.

This prevents the Trivy scenario at the runtime level. Even if an attacker substitutes a modified binary, the content hash mismatch is caught at process start before the agent handles a single request.

Runtime self attestation also enables the agent to prove what it is. When a counterparty asks for proof, the agent presents its ATX. The ATX binds the running binary to the build attestation to the transparency log. The chain is complete.

---

## 6. Transparency log

The transparency log is the mechanism that makes the trust infrastructure itself uncompromisable. Any modification to trust data produces immediately detectable evidence.

### 6.1 Binary Merkle tree, not sequential chain

Sequential hash chaining requires checking the entire chain from genesis to detect tampering. At 10 million entries, that becomes operationally impractical for external monitors.

RFC 6962 binary Merkle tree gives O(log n) inclusion proofs. A monitor can verify any entry in a log of 10 million entries by checking approximately 23 hashes. An auditor can verify any single ATX issuance without downloading the full log.

### 6.2 Hash construction

```
leaf_hash(entry) = SHA256(0x00 || timestamp_bytes || entry_type_byte || entry_data_bytes)
node_hash(left, right) = SHA256(0x01 || left_hash || right_hash)
MTH({d0}) = SHA256(0x00 || d0)
MTH(D[n]) = SHA256(0x01 || MTH(D[0:k]) || MTH(D[k:n]))   where k is the largest power of two less than n
```

### 6.3 Signed Tree Head

Published every 5 minutes maximum. Any gap greater than 10 minutes is a monitor alert. The STH is the anchor that external parties verify against.

The transparency log is ATP's domain, and the STH wire shape is normatively
pinned there: ATP-SPEC §5.6 with
[`signed-tree-head-v1.schema.json`](https://github.com/opena2a-standards/agent-trust-protocol/blob/main/schemas/signed-tree-head-v1.schema.json),
byte-pinned by the atp-conformance `transparency-log-sth` fixture. The
Ed25519 signature is computed over the 32 raw bytes decoded from `rootHash`:

```json
{
  "treeSize": 1847294,
  "timestamp": "2026-05-23T00:00:00Z",
  "rootHash": "SHA256:111cc6504a7f35183bef35aa9d647cc3c799278325354d4446bb0157079b1602",
  "signedBy": "did:opena2a:authority:opena2a.org#key-1",
  "signature": "egu1YqeoHIW9w7e7fmaFUECdMv6HbOABUDwi6BHQMZn7vkPveBg34g3e3Jptlkw5GqipnytIKmLUs7W4xoCjCQ=="
}
```

An earlier revision of this section illustrated a hybrid variant
(`logId` + a `signatures[]` array carrying Ed25519 and ML-DSA-65 entries).
That shape is NOT the pinned wire format; a multi-signature STH — the
natural carrier for a post-quantum leg and for §7 cross-org cosigning —
is a possible future ATP extension, not something a verifier should accept
today.

### 6.4 Monitors

OpenA2A operates minimum 3 monitors in geographically separate regions. But the architecture requires external monitors to be credible. The monitor binary is open source, documented, and designed to be run by anyone with 5 minutes of setup.

Monitor verification cycle (every 5 minutes):

1. Fetch current STH.
2. Verify STH signature against the published public key.
3. Fetch consistency proof between last verified size and current size.
4. Verify the log has only grown. No entries modified or deleted.
5. Spot check 5 random recent entries. Fetch inclusion proofs. Verify each against the current STH root.
6. Verify no trust level 3 or higher entry exists without a corresponding federation cosign entry.
7. If any check fails, publish MONITOR_ALERT to the public endpoint and send to configured webhooks.

The monitor alert endpoint is public. Any party can subscribe and receive alerts. This is the mechanism that makes OpenA2A itself accountable.

---

## 7. Cross org cosigning

When agent A (issued by enterprise node X) calls agent B (issued by enterprise node Y), the trust decision requires cross node verification. B makes that decision locally, from its own federation trust list and the signatures the credential already carries.

The protocol:

1. Agent A presents ATX issued by node X. ATX includes issuerChain field.
2. Agent B's verifier checks: is node X in B's trusted federation list? If yes, verify signature against X's public key (cached from X's DID document). Accept if valid.
3. If node X is not in B's trusted list, B rejects the credential as coming from an untrusted issuer (`UNTRUSTED_ISSUER` in the reference verifiers). B does not query the root node (OpenA2A), node X or any other authority for a cosignature: that would put a node on the verification path (§9). B can honor the authorities the root recognizes by importing the root's published trust list into its own ahead of time. That is a trust list decision made out of band, not a call made while verifying ([sovereign-federation.md §4.2](sovereign-federation.md#42-the-mediated-path)).
4. For trust level 4 (Verified), both issuing nodes AND the root node must have cosigned. No single organization can unilaterally grant the highest trust level. Every cosignature is made at issuance (§3.1 step 9), over the same canonical signed bytes as the first signature. Under `atcVersion` 1.1 `issuerChain` is inside those bytes (§1.3a.2), so the issuing node settles the chain, root first (§1.3a.2 rule 4), before the first authority signs. An authority appended to the chain afterwards invalidates every signature already made.

This is the cryptographic mechanism that lets independent organizations interoperate without either having to be the gatekeeper. The trust list is local. The cosignature, made at issuance, is the bridge. The transparency log makes the whole thing auditable.

The deeper architectural treatment of multi org and sovereign deployments lives in the ATX sovereign federation architecture doc.

---

## 8. Product integration map

Every OpenA2A product gains a specific role in the ATX architecture. Nothing is standalone.

| Product | Role | What it contributes |
|---|---|---|
| OpenA2A Registry | The root CA node | Issues ATX for community packages. Runs transparency log. Maintains CRL. Operates root federation node. Runs global webhook feeds. |
| HackMyAgent | The scanner at issuance | Scan results embedded in ATX at build time. HMA's own binary carries an ATX and verifies itself before running. Its static, NanoMind semantic and adversarial checks gate trust level; the [HackMyAgent README](https://github.com/opena2a-org/hackmyagent/blob/main/README.md) states how many of each it ships. |
| Build plugin | The CA interface | Translates every CI build into a build attestation and ATX request. The developer's voice in the trust system. |
| AIM | Identity issuance and runtime enforcement | Issues agent keypairs bound to ATX. Enforces capabilities at runtime. Its trust score, the multi-factor algorithm specified in [AIP §6.1](https://github.com/opena2a-standards/agent-identity-protocol/blob/main/AIP-SPEC.md), feeds into ATX trust score. Fleet dashboard shows ATX status across all agents. |
| ARP (part of HMA) | Runtime self attestation and L1 behavioral twin | At agent startup verifies own binary hash matches ATX contentHash. L1 behavioral model learns normal behavior. Anomaly events push to the behavioral gradient endpoint. |
| Secretless AI | Credential surface elimination | Removes all persistent credentials from CI and runtime. Nothing to steal equals no cascade after an ATX compromise attempt. |
| NanoMind | ATX intelligence layer | Routes natural language queries to ATX verification, scan results, revocation status. Answers "why is my agent trust level 2" conversationally from ATX data. |
| AI Browser Guard | User facing ATX verification | Extracts ATX from the Agent-Trust-Credential header. Displays trust level and scan summary to the user. Red warning on revoked or no ATX agents. |
| CryptoServe | PQC hygiene at issuance | Scan results embedded in ATX. ML-DSA-65 signature on every ATX makes them quantum resistant from day one. CryptoServe census feeds ecosystem level PQC adoption signal. |
| OASB | Compliance evidence from ATX | OASB compliance level (L1, L2, L3) embedded in ATX. The ATX is the compliance artifact for SOC 2, NIST AI RMF, EU AI Act. Every auditor gets the ATX plus the transparency log inclusion proof. |
| OpenA2A threat research | Threat intelligence feeder | New attack patterns discovered by OpenA2A threat research trigger HMA check additions. New checks gate ATX issuance. Zero day to HMA check to ATX requirement within hours. |
| TrapMyAgent and AgentPwn | Behavioral telemetry source | Real attack signatures feed the L0 rules and L1 baselines that ARP enforces at runtime. The honeypot fleet is the ground truth for what attacks actually look like. |

---

## 9. The one rule

**The issuing node must never be on the hot path of ATX verification.**

This rule supersedes everything else. If any code path causes an ATX verification to require a network call to the issuing node, that code must be reverted. Verification is local. Always. The issuing node handles issuance, revocation publication, and transparency logging. It does not handle verification.

This is the architectural property that makes ATX scale to a billion agents. It is also the property that makes Zero Failures real. The issuing node can be down for an hour and verification continues uninterrupted across the entire ecosystem. Do not compromise it.

---

## 10. What ATX is not

These boundaries are as important as the capabilities.

* **ATX is not an identity system.** AIM is, and AIM implements AIP §3 Agent Identity (see [`opena2a-standards/agent-identity-protocol`](https://github.com/opena2a-standards/agent-identity-protocol)). ATX binds an AIM-issued, AIP-conformant identity to a build and a behavioral profile. The identity itself comes from AIM.
* **ATX is not a runtime authorization system.** AAP is the authorization layer: whether an agent may touch a given resource is a broker policy decision under AAP. ATX presents the credential. The broker enforces the policy, and can take the credential's verified `capabilities` as one input to it (§1.3a.4).
* **ATX is not a centralized database.** It is a credential format. The issuing nodes are infrastructure. The credential travels with the agent.
* **ATX is not proprietary.** ATP is published as an open standard. Any organization can issue ATX credentials using the same format. Compatibility is the goal.
* **ATX does not bind to a single cryptographic suite.** Ed25519 and ML-DSA-65 are mandatory today. Additional suites are added by specification revision (§14).
* **ATX is not a substitute for code review.** Scans embedded in the ATX are signals, not absolution. A trust level 4 ATX on a malicious agent is a bug in the scanners, not a property of the credential.

---

## 11. Architectural commitments

The non negotiable properties that must hold across every implementation:

1. **Zero Failures.** No issuing node is ever a runtime dependency for customers. Local enforcement continues during any outage. Cloud is coordination, never critical path.
2. **One taxonomy, one ID.** All attack classifications resolve to Threat Matrix technique IDs (T-NNNN) at threats.opena2a.org. Scan results embedded in ATX reference those IDs in `scanSummary.techniques` (§1.3a.2 rule 6). No parallel classifiers.
3. **Append only transparency.** Every ATX issuance and revocation is logged to the RFC 6962 Merkle tree before it takes effect. No retroactive modification is possible.
4. **Federation by default.** A single ATP node is a demonstration environment, not the architecture. Production deployments assume multiple cosigning nodes.
5. **Open standard.** ATP and ATX are published openly. Reference implementations are Apache 2.0. The protocol does not depend on OpenA2A as a vendor.
6. **Local verification, always.** The verifier never queries an issuing node during the verification path. Caching, CRL refresh, and DID document lookup happen out of band.

These six commitments are how the system survives at scale, how governments are willing to deploy it, and how Google and other enterprises can federate without conceding control. The rest of the architecture is engineering. The commitments are not.

---

## 12. Conformance
<!-- opena2a-definition: atx-conformance-coverage -->

Three conformance targets exist. An implementation claims conformance for one or more of them; the claims are independent.

**Credential (an ATX instance).** A conforming ATX carries every mandatory field of §1.1, selects exactly one canonical signing form by its version field (§1.3a), and its signatures verify over the bytes that form produces. A v1.1 credential MUST satisfy the determinism rules of §1.3a.2.

**Issuer.** A conforming issuer emits only conforming credentials, signs `JCS(TBS)` bytes that are byte-identical to what the conformance vectors pin (§1.3a.3), logs every issuance and revocation to the transparency log before it takes effect (§11 commitment 3), and never requires a verifier to contact it on the verification path (§9). A conforming issuer MUST NOT assert `trustLevel` 3 or higher on a credential that does not carry signatures from at least two distinct authorities as §1.3 step 7 counts them, and MUST NOT assert `trustLevel` 4 without the root cosignature §7 rule 4 requires. A conforming issuer MUST NOT set `expiresAt` later than `issuedAt` plus the credential TTL of §1.2, and MUST NOT set `issuedAt` later than the time it signs the credential. A conforming issuer MUST NOT emit a `declaredPurpose` whose `capabilityJustification` has a key outside the credential's `capabilities` (§1.5.2); the credential schema cannot express that cross-field relation, so the issuer checks it before signing. This binds issuance from the point an issuer claims conformance to it; it is not retroactive and it does not reclassify credentials already issued. The conformance suite's fixtures are not conforming issuer output under this rule and are not a model of issuance: each but `v1_1-two-authority-cosignature` carries signatures made by the keys of a single authority, all but `wrong-issuer` (which asserts `trustLevel` 1) and the five fixtures that carry the credential of `v1_1-two-authority-cosignature` (which assert `trustLevel` 3) assert `trustLevel` 4, and all but the twelve fixtures that carry an ML-DSA-65 signature carry Ed25519 signatures only (see Coverage below), because they exist to pin signing bytes and verdicts rather than issuance policy. The Ed25519-only fixtures that declare `atcVersion` 1.1 lack the ML-DSA-65 signature §1.1 requires and `v1_1-hybrid-pq-only` lacks the Ed25519 one, so the credential schema refuses each of them.

**Verifier.** A conforming verifier implements the local verification algorithm of §1.3, dispatching on the credential's version field, and rejects on the failure of any step. It MUST treat the §1.3a.1 unsigned fields as unauthenticated under `atcVersion` `1.0` (§1.3a.4), and it MUST NOT add a network dependency on the issuing node to the acceptance path.

**Conformance suite.** The executable definition of these claims is the byte-pinned fixture set and SDK-independent reference verifiers at [`opena2a-standards/atx-conformance`](https://github.com/opena2a-standards/atx-conformance): 58 fixtures (baseline, hybrid, the hybrid credential with its Ed25519 signature removed, leaving one ML-DSA-65 signature that verifies, rejected because §13 requires a verifying Ed25519 entry beside an ML-DSA-65 entry, threshold cosignature, the threshold-cosignature credential cut to one of its three signatures under a verifier state that holds the authority's three Ed25519 keys and requires two of them, rejected because §1.3 step 5 requires signatures under at least the threshold of distinct member keys to verify, which pins the threshold against a verifier that checks only that every declared signature verifies, the same credential cut to two of its three signatures under that verifier state, accepted because two distinct member keys meet the threshold, which pins it against a verifier that rejects every credential under a threshold, revocation by the credential's own flag and by revocation-list membership alone, expiry, at 508 days and at 61 seconds past `expiresAt` by the verifier's clock, the latter rejected because 61 seconds is one second past the 60-second family clock-skew bound of ATP §10.2 within which §1.3 step 2 evaluates expiry, which pins that bound against a verifier that tolerates more than 61 seconds of skew and accepts, issuer binding, tamper rejection, malformed schema, the hybrid credential re-signed with its `agentDid` and `publisherDid` named under `did:web` while its `issuerDid` stays `did:opena2a:authority:opena2a.org`, accepted because §1.3 step 3 resolves the key from `issuerDid` and no step reads the DID method of `agentDid` or `publisherDid`, and that credential with its `agentDid` changed after signing, rejected as a signature failure by §1.3 step 4 because the legacy form of §1.3a.1 signs `agentDid`, and the `v1_1-*` family covering JCS signing, signed-field integrity, the untrusted chain authority of §1.3 step 4 that contributes no eligible key even when named in the signed `issuerChain`, `declaredPurpose`, the rule-5 degenerate inputs — whitespace-empty object accepted as absent, injected non-object values rejected — and strict credential parse: duplicate object members rejected at any depth per RFC 8259 §4, case-variant members that a last-wins JSON decoder would collapse rejected as `PARSE_ERROR`, and a member added after signing whose name is that of a member the credential carries with its `i` replaced by a letter outside ASCII, `ıssuedAt` (U+0131 LATIN SMALL LETTER DOTLESS I) beside `issuedAt` in one credential and `İd` (U+0130 LATIN CAPITAL LETTER I WITH DOT ABOVE) beside `id` in another, rejected as `PARSE_ERROR` because §1.3a.2 names every member a v1.1 credential may hold, which pins the member-name rule against a verifier that ignores a member it does not know, verifies the signature and accepts, and a hybrid credential carrying a forged ML-DSA-65 signature beside an intact Ed25519 one, rejected because every declared signature must verify, a hybrid credential carrying one ML-DSA-65 signature that verifies and no Ed25519 signature, rejected because §13 requires a verifying Ed25519 entry beside an ML-DSA-65 entry, a credential that omits the optional `transparencyLogIndex`, which pins the field's optionality against a verifier that still requires it, a credential signed with `scanSummary.criticalFindings` 0 that carries the JSON string `"3"` in that member, written after signing, rejected as a signature failure because §1.3a.2 rule 2 brings `criticalFindings` into the TBS as an integer, which pins the member's type against a verifier that leaves a member it cannot decode at its zero value, projects the signed 0 and accepts, a credential carrying `scanSummary.criticalFindings` 9007199254740993 under a signature over the bytes an RFC 8785 serializer that reads each number as an IEEE 754 double writes for it, with 9007199254740992 in that member, rejected as a signature failure because §1.3a.2 rule 3 rejects that member above 9007199254740991 (2^53 - 1), which pins the bound against a verifier that canonicalizes the count as that serializer does, verifies the signature and accepts, and four credentials whose `behavioralProfile` was changed after signing, rejected as a signature failure because §1.3a.2 rule 1 makes a present profile well formed only as an object of exactly `checksum`, `generatedAt` and `observationDays`, each of the type the rule gives it: two signed with the baseline credential's profile, one carrying `observationDays` under the name `OBSERVATIONDAYS`, which pins the exact comparison of the profile's member names against a verifier that matches them without regard to case, projects the signed profile and accepts, and one carrying a fourth member, `riskLevel`, which pins the profile's three members against a verifier that decodes only those three, projects the signed profile and accepts, and two signed with no profile, one carrying a profile whose `observationDays` is the JSON string `"14"` and one carrying the JSON string `"sha256:ghi789"` as its profile, which pin the rule against a verifier that projects a profile it cannot decode to the absent form (JSON `null`), the form that was signed, and accepts, and three credentials whose `scanSummary` is not the six members §1.3a.2 rule 2 brings into the TBS, rejected as a signature failure: one signed with the baseline `scanSummary` and carrying its `criticalFindings` under the name `CriticalFindings`, renamed after signing, which pins the exact comparison of member names against a verifier that matches them without regard to case, one carrying a seventh member, `extra`, written after signing, which pins the six members against a verifier that decodes only those six, and one carrying that seventh member under a signature over the TBS with the member as written, which pins them against a verifier that writes every member it reads into the TBS, and five credentials that share one `trustLevel` 3 credential, whose signed `issuerChain` names a partner authority and the primary authority, under a verifier state that requires trust level 3 in its `requiredTrustLevel` member, which pin the distinct-signer-authority count of §1.3 step 7: `v1_1-two-authority-cosignature`, signed by both authorities and accepted, and four rejected because one authority is counted, one carrying the primary authority's signature alone, one signed by the three keys of the primary authority's threshold key set, one carrying the primary authority's signature twice under a `keyId` of each authority, and one carrying a second signature made by a key of the primary authority under the partner authority's `keyId`, and five `v1_1-crl-*` fixtures, each the `v1_1-baseline-valid-hybrid` credential under a verifier state that holds a revocation list or requires one: accepted under a list current at the verifier's clock that names another agent, rejected as revoked under a list past its `nextUpdate` that names the agent, and rejected as `REVOCATION_UNKNOWN` under a list issued 61 seconds after the verifier's clock, under a list whose `nextUpdate` is 61 seconds before it, and under a verifier state that requires a list and holds none), each pinned by SHA-256 in its `MANIFEST.sha256`, plus the `jcs-vectors` cross-language byte-agreement gate. The count is of atx-conformance at `96552f8` (2026-12-08). An implementation claiming issuer or verifier conformance MUST produce the pinned verdict on every fixture other than the six that the Coverage paragraph below excepts and any it names whose pinned verdict the lifetime bound of §1.3 step 2 overrides and, for v1.1 issuance, MUST reproduce every `jcs-vectors` `expected.canonicalHex` byte-for-byte.

**Verifier clock (informative).** This paragraph adds no requirement. Each fixture carries the verifier's current time in `verifierState.clockRfc3339`, a member the suite's fixture schema requires, and a verifier under test takes "now" from that member, as both reference verifiers do, rather than from the clock of the host it runs on. Every shipped fixture pins `2026-05-24T00:00:00Z`, one day after the `issuedAt` of each fixture that pins ACCEPT, so at that clock the validity window of §1.3 step 2, its seven-day bound included, rejects no fixture that pins ACCEPT. The lifetime bound of that step does not read the clock, and the Coverage paragraph below names the fixtures it rejects whatever the clock. A verifier that substitutes its own wall clock finds those fixtures expired once seven days have passed since their `issuedAt`; that difference comes from the substituted clock, not from a conflict between step 2 and the suite.

**Coverage.** The suite is the executable definition of the requirements it has fixtures for, and no more. It is not a complete test of this specification, and a requirement's absence from the suite is not evidence that an implementation satisfies it. Requirements stated normatively in this document that no fixture exercises include the not-yet-valid check, the seven-day bound and the lifetime bound of §1.3 step 2, two parts of the threshold rule of §1.3 step 5 for a key set held by one authority (the member keys and the threshold as the authority's DID document declares them in `thresholdKeySets` per §1.3b, where `threshold-1of3-cosignature` and `threshold-2of3-required-met` supply them in their verifier state instead; and two signatures that verify under one member key counting once), the distinct-signer-authority count of §1.3 step 7, the treatment of `scanSummary.techniques` under the signature (§1.3a.2 rule 6), the k-of-n threshold issuance of §3.1 step 8 (cosignatures from 2 of 3 key holders), the cosignature requirements of §7 (federation cosigning, and the root cosignature at trust level 4), revocation propagation timing (§3.3), and transparency-log monitor behavior (§6.4). Five fixtures exercise the count of step 7 at a required trust level of 3, which their verifier state sets in its `requiredTrustLevel` member: `v1_1-two-authority-cosignature`, whose two signatures come from two distinct authorities and which pins ACCEPT, and four that carry its credential with signatures made by the keys of one authority and pin REJECT. Each of them declares `atcVersion` 1.1 and carries Ed25519 signatures only, so §1.3 step 5 rejects it for declaring no ML-DSA-65 entry before step 7 runs, and a verifier that omits step 7 entirely still rejects each of the four; step 7 therefore stays among the requirements no fixture exercises. The `threshold-2of3-cosignature` fixture pins the acceptance of a credential carrying three signatures from one authority, each of which must verify, under a verifier state that sets no threshold. The `threshold-1of3-cosignature` fixture pins the rejection of that credential cut to one of its three signatures under a verifier state that holds the authority's three Ed25519 keys and requires two of them, so a verifier that never counts signatures against the threshold of §1.3 step 5, whether it checks every signature or only the first, does not produce the pinned verdict. The `threshold-2of3-required-met` fixture pins the acceptance of that credential cut to two of its three signatures, made by two distinct keys, under the same verifier state, so a verifier that rejects every credential under a threshold does not produce the pinned verdict. An implementation MUST self-attest these requirements against §1.3 step 2, the threshold rule of §1.3 step 5, §1.3 step 7, §1.3a.2 rule 6, §3.1 step 8, §3.3, §6.4, and §7 until fixtures exist for them. The revocation-list check of §1.3 step 6 has a fixture of its own, `revoked-crl-only`: its credential carries `revoked: false` in its issuance envelope, outside the signed bytes, while its agent is on the verifier's revocation list, so a verifier that rejects on that field and never reads a revocation list does not produce the pinned verdict. The `revoked` fixture carries `revoked: true`, and no fixture exercises the cache bound of §3.3. Every fixture that gives the verifier a revocation list gives it one in the suite's own fixture format, whose entries name an agent by its `agentId`, the key §1.3 step 6 looked up in the revision of this document the fixtures cite; that format has no entry member for `agentDid`, the key step 6 now looks up. A verifier that looks the agent up by `agentDid` alone, as step 6 says, therefore finds no entry for it there, so `revoked-crl-only` and `v1_1-crl-past-nextupdate-lists-agent-hybrid` pin the verdict of a lookup by `agentId` and not that of the step 6 lookup. Three other `v1_1-crl-*` fixtures pin `REVOCATION_UNKNOWN` for a list issued 61 seconds after the verifier's clock, for a list whose `nextUpdate` is 61 seconds before that clock, and for a verifier state that requires a list and holds none; step 6 as written reads neither the `issuedAt` nor the `nextUpdate` of a list, allows the request on a stale list, does not require a verifier to hold one, and names no such outcome. Six fixtures, `v1_1-baseline-valid`, `v1_1-declared-purpose-empty-whitespace`, `v1_1-declared-purpose-integer-signed`, `v1_1-declared-purpose-valid`, `v1_1-no-transparency-log-index` and `v1_1-two-authority-cosignature`, declare `atcVersion` 1.1, carry Ed25519 signatures only and pin ACCEPT, while the required-suites rule of §1.3 step 5, applying the Cryptographic agility paragraph of the security considerations, now rejects each of them as a signature failure (`SIGNATURE_INVALID`) for declaring no ML-DSA-65 entry. Until the suite regenerates them with an ML-DSA-65 entry, the requirement text governs for them: a conforming verifier rejects each of the six, and the pinned-verdict requirement of the Conformance suite paragraph above excepts them. Every fixture the suite ships other than `expired` and `expired-beyond-skew` carries an `expiresAt` of `2099-12-31T23:59:59Z` beside an `issuedAt` in 2026, a lifetime far past the seven-day credential TTL plus the clock-skew bound, so the lifetime bound of §1.3 step 2 rejects it as `EXPIRED` whatever the verifier's clock, the six above included, before step 5 reads their signatures; no fixture pins that rejection for a credential otherwise valid. Until the suite regenerates those fixtures with an `expiresAt` within seven days of their `issuedAt` and adds a fixture that pins the rejection of a credential outliving the bound, the requirement text governs for them: a conforming verifier rejects each of them as `EXPIRED` unless step 1 rejects it first, and the pinned-verdict requirement does not hold for one whose pinned verdict differs. The suite's `notCovered` list also names resource attestation statements, citing them as §1.6 of this document; this revision of it has no §1.6 and states no requirement on resource attestation statements, so that item names no requirement of this document that the suite leaves unexercised. Each entry of the profile in `conformance.json` names the requirement its fixture exercises in its `requirement` member; its `specRefs` cite sections from a few lists that several entries share, so an entry's `specRefs` name an area of this document, not the requirement its fixture pins. Where this section and the suite's `notCovered` list disagree, both are incomplete; the requirement text in this document governs.

**Profiles.** An answer key for the local verification algorithm of §1.3 is a profile, and [`schemas/conformance-profiles-v1.json`](schemas/conformance-profiles-v1.json) publishes two. Each of their cases names what the verifier is given, as the credential's `atcVersion`, the algorithm of each signature it declares, its `issuedAt` and `expiresAt` and the verifier's clock, and the verdict and rejection category the case pins; the file holds no credential and no key. The historical profile, `atx-2026-05`, named for the month of the verifier clock its cases carry, records the verdicts the suite's fixtures pin as shipped: it holds 58 cases, one for each fixture of the suite at its commit 96552f8, which are those the Conformance suite paragraph above describes and `threshold-2of3-required-met`. It is not the answer key of this revision. All 13 of its cases that pin ACCEPT carry the `expiresAt` of `2099-12-31T23:59:59Z` that the Coverage paragraph above describes, so 45 of its 58 cases keep their pinned verdict under the lifetime bound of §1.3 step 2 taken alone, and six of the 13 are the fixtures that paragraph excepts, so 52 of the 58 keep it under the required-suites rule of §1.3 step 5 taken alone. The historical profile is retained unchanged, under its name, for a verifier of the revision the fixtures cite, which can still be run against the fixtures it was written for. The current profile, `atx-2026-12`, is the answer key of §1.3 as this revision states it: a verifier that applies steps 1 to 8 as written produces the verdict and the rejection category of every one of its cases. Each case carries an `issuedAt` of `2026-12-21T00:00:00Z`, an `expiresAt` no more than 604,860 seconds later and a verifier clock of `2026-12-22T00:00:00Z`, except `expired`, issued at `2025-07-25T00:00:00Z` to expire seven days later, 508 days before that clock, and `lifetime-beyond-bound`, whose `expiresAt` is 604,861 seconds after its `issuedAt`. Each case that declares `atcVersion` 1.1 declares an ML-DSA-65 entry, except `v1_1-ed25519-only`, and a revocation list names the revoked agent by `agentDid`, the key §1.3 step 6 looks up. A rejection carries the category of the first step that rejects the case, in the suite's names: `PARSE_ERROR` or `UNSUPPORTED_VERSION` at step 1, `EXPIRED` at step 2, `UNTRUSTED_ISSUER` at step 3, `SIGNATURE_INVALID` at steps 4 and 5, `REVOKED` at step 6 and `INSUFFICIENT_SIGNER_AUTHORITIES` at step 7. The four cases that carry the credential of `v1_1-two-authority-cosignature` with the signatures of one authority declare an ML-DSA-65 entry in this profile, so step 5 passes them and they pin the rejection of step 7. The current profile carries 55 cases of the historical one under their names and adds three: `lifetime-at-bound`, a lifetime of 604,860 seconds, accepted; `lifetime-beyond-bound`, a lifetime of 604,861 seconds, rejected as `EXPIRED` one day after its `issuedAt`; and `v1_1-ed25519-only`, an `atcVersion` 1.1 credential that declares no ML-DSA-65 entry, rejected as `SIGNATURE_INVALID`. It does not carry the three `v1_1-crl-*` cases that pin `REVOCATION_UNKNOWN`: step 6 as written names no such outcome, as the Coverage paragraph above says, so the profile names them in its `notCarried` list, pins no verdict for them, and they remain cases of the historical profile only. The signed fixtures for the cases of the current profile are work for the suite; until it ships them, a verifier is run against the shipped fixtures, the requirement text governs where the Coverage paragraph above says it does, and the current profile states the verdict that text gives for each of its cases.

---

## 13. Security considerations

Attack techniques are cited by agent-threat-matrix ID ([threats.opena2a.org](https://threats.opena2a.org)) per architectural commitment 2.

**Unsigned v1.0 fields are forgeable (T-4001 Capability Override).** The legacy form signs eleven fields (§1.3a.1); `capabilities`, `scanSummary`, `issuerChain`, and `publisher` are not among them. A holder can rewrite any of these in a v1.0 credential without breaking its signature. Every consumer making decisions on those fields MUST enforce §1.3a.4 (require v1.1). This is the single most important verifier-side rule in this document. Under v1.1, a present `behavioralProfile` that is not well formed, and a `scanSummary` that is not an object, holds one of its six members outside its type or holds a member named other than those six and `techniques`, are signature failures (`SIGNATURE_INVALID`), never silently dropped or zeroed when the verifier rebuilds the signed bytes: the projection cannot represent them, so no signature covers them (§1.3a.2 rules 1 and 2).

**Stolen credentials replay (T-5004 Credential Reuse).** An ATX is a bearer artifact: presenting it proves what was attested about an agent build, not that the presenter is that agent. Exfiltrated credentials replay until expiry — the 7-day TTL (§1.2) and the CRL (§3.3) bound the window, and deep verification (`contentHash` check, §3.2 step 7; runtime self-attestation, §5), where performed, binds the credential to the running artifact. Deployments where impersonation matters MUST pair ATX presentation with proof of the presenter's identity, in the form [AAP broker profile §6.8](https://github.com/opena2a-standards/agent-authorization-protocol/blob/main/AAP-BROKER-PROFILE.md#68-presentation-binding) defines for the binding the presentation arrives on: on a network binding, a signature under the agent's AIP identity key, the key registered for the agent DID under AIP, since an ATX 1.1 credential carries no public key of the agent; on a local socket, the OS peer credentials of the presenting process, checked against the process identity the operator registered for that agent DID, with no key involved. ATX alone provides neither.

**Compromised build tooling (T-9006 Supply Chain Compromise, T-9003 Malicious Code Deployment).** The build plugin verifies scanner binaries against their own ATX credentials before executing them (§4.2) precisely because the scanners are the trust bootstrap: a compromised scanner otherwise attests a clean build of malicious code. The residual risk is a compromise of the build environment itself (OIDC token theft within the 15-minute TTL, §3.1); transparency-log monitoring (§6.4) is the detection layer for issuances that should not exist.

**Key substitution at resolution (T-4007 Tool Impersonation and Squatting).** Verification resolves `issuerDid` to a key through a cached DID document (§1.3 step 3). An attacker who can serve a substituted DID document controls which key verifies. Resolvers MUST fetch DID documents over authenticated channels, and the federation trust list (§7) bounds which issuers are accepted at all — an unknown issuer with a valid self-signature is still rejected.

**Delegation and chain abuse (T-4004 Delegation Abuse).** `issuerChain` is order-significant and signed under v1.1 (§1.3a.2 rule 4), but the signer writes it: it records which authorities were meant to endorse a credential, not which ones did. The evidence that two authorities endorsed one is two signatures the verifier itself verified under keys published by two distinct authorities, which is what §1.3 step 7 requires at trust level 3 and above; §7 requires a root cosignature in addition at trust level 4. A verifier that instead tests the length of `issuerChain`, or the presence of a name in it, enforces nothing, because one authority can write any chain it likes and sign alone. This is a gap between what the trust levels are specified to mean and what a verifier delivers until it implements step 7 as a count of distinct verified signer authorities: on a verifier that does not, trust levels 3 and 4 carry no multi-authority property, and relying parties MUST NOT read them as evidence that more than one authority signed.

**Revocation staleness.** A verifier on a stale CRL accepts a revoked agent for up to the cache TTL (5 minutes, §3.3). This is a deliberate availability trade (fail-open on cache, never on signature): the bound MUST be documented to relying parties, and verifiers MUST NOT extend the CRL TTL beyond 5 minutes for trust-level-3+ decisions.

**Purpose as alibi.** `declaredPurpose` is attacker-authored content under a valid signature. It MUST NOT raise a trust prior (§1.5.5) — a coherent declared purpose is a tightened detection baseline, never evidence of benign intent. The `statement` free-text sub-field is judged only by non-generative classifiers (§1.5.2) to keep prompt-injection payloads inside it from reaching a generative evaluator.

**Downgrade resistance.** `atcVersion` sits inside the v1.1 TBS, so stripping a v1.1 credential to the legacy form fails closed (§1.3a.5). Verifiers MUST NOT accept a credential whose version field selects a form its signatures do not verify under.

**Cryptographic agility.** Every credential carries Ed25519 and ML-DSA-65 signatures (§1.1); signature acceptance follows the family signature gate of AAP §9.4: every signature entry the credential declares MUST verify, a verifier MUST NOT accept a credential on a subset of its declared signatures, and a credential that declares an ML-DSA-65 entry MUST also carry a verifying Ed25519 entry. A credential whose `atcVersion` is `1.1` and whose `signatures` array declares no ML-DSA-65 entry lacks a signature §1.1 requires and MUST be rejected as a signature failure (`SIGNATURE_INVALID`), whether or not every entry it does declare verifies: `signatures` is outside the signed bytes (§1.3a.2), so a relay that deletes the ML-DSA-65 entry would otherwise leave an accepted credential. `atcVersion` `1.0` is frozen legacy (§14) and is not constrained by this sentence. A verifier that does not implement a declared suite MUST reject the credential rather than accept it on the suites it does implement (AAP §8.2); the rejection is a signature failure (`SIGNATURE_INVALID`). A verifier that verifies only the Ed25519 entry has not performed post-quantum verification and MUST NOT claim it.

---

## 14. Registry considerations

This specification is not (yet) under IANA administration; the registries below are governed by the OpenA2A standards organization ([`opena2a-standards`](https://github.com/opena2a-standards)) with the same discipline an IANA section would impose: closed sets change only by specification revision, namespaced sets accept registrations by pull request against the governing repository.

| Registry | Governed set | Change policy |
|---|---|---|
| ATX version numbers | `1.0` (frozen legacy), `1.1` (current) | Specification revision only. A new version number is REQUIRED whenever the canonical signing form changes (§1.3a); reusing a version for different bytes is forbidden. |
| Signature algorithm suites | `Ed25519`, `ML-DSA-65` | Specification revision only (§10). |
| DID type prefixes (`did:opena2a`) | `registry`, `authority`, `publisher`, `agent`, `mcp_server`, `ai_tool`, `llm`, `skill` (`a2a_agent`: deprecated legacy alias of `agent`) | Registered in the [did:opena2a method specification](https://github.com/opena2a-standards/did-method-opena2a); additions by PR there, mirrored into §2 here. |
| DID document members defined by ATX | `thresholdKeySets` (§1.3b), whose set objects hold exactly `members` and `threshold` | Specification revision only. |
| `declaredPurpose` category vocabulary | 15 core values (§1.5.3), versioned via `vocabVersion`, each with the breadth class and sensitivity class published in [`schemas/purpose-category-classes-v1.json`](./schemas/purpose-category-classes-v1.json) | Core set and core classes change by specification revision with a `vocabVersion` bump; `<org>.<name>` custom values need no registration but default to the broadest, most sensitive class until reviewed (§1.5.3). |
| `taskScope` namespaces | 17 reserved core namespaces (§1.5.3) | Same policy as categories; non-reserved namespaces are org-custom. |
| Capability tokens | `namespace:action` grammar (AIP §4.1) | Namespaces are reserved in AIP §4.2; `capabilityJustification` keys MUST be a subset of the granted set (§1.5.2). |
| Transparency-log entry types | Registered in ATP Section 5.1.1 ([`registries/transparency-entry-types.json`](https://github.com/opena2a-standards/agent-trust-protocol/blob/main/registries/transparency-entry-types.json)); ATX logs its entries (§6) under those types and defines none of its own | ATP-SPEC revision. |

If ATP enters IETF process (§2), these registries are the candidates for genuine IANA sections; their change policies are written so that transition is a renaming, not a redesign.

---

*ATX core architecture v1.1.0. July 2026 (first published May 2026). OpenA2A. Apache 2.0. Successor to ATC v2.0.*
