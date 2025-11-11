# SecureEscrow

**Enterprise-Grade Multi-Signature Escrow System**

SecureEscrow is a **Clarity smart contract** designed for secure, time-locked, and multi-signature escrow transactions on the Stacks blockchain. It enables multiple authorized signers to approve a fund release, provides built-in time locks, and includes a dispute resolution mechanism to protect both parties.

---

## Overview

Traditional escrow systems rely on a single party to hold and release funds, which introduces trust and security risks. SecureEscrow eliminates these risks by distributing control among multiple signers and enforcing transparent, on-chain authorization.

Each escrow contract in SecureEscrow is:

* **Multi-signature protected** — Requires a minimum number of signers to approve release.
* **Time-locked** — Funds cannot be released before a specific block height.
* **Dispute-resilient** — Either party can raise a dispute within a fixed period after the release time.

---

## Core Features

### 1. Multi-Signature Authorization

* Escrow creation includes a list of authorized signers (between 2 and 10).
* Each signer must approve the release before funds can be unlocked.
* Escrow status transitions automatically as approvals accumulate:

  * `pending` → no approvals yet
  * `signed` → some approvals collected
  * `locked` → enough approvals gathered to release

### 2. Time-Locked Release

* The creator defines how many blocks the escrow must remain locked.
* Funds cannot be released before the specified block height (`release-block`).
* Prevents premature fund transfers, adding an additional security layer.

### 3. Dispute Resolution

* Either the **initiator** or **recipient** can raise a dispute.
* Disputes can only be raised during a **48-hour (288-block)** window after the release time.
* Escrow status changes to `disputed`, halting further actions until manually resolved.

### 4. Transparency and Tracking

* Every escrow and signature is recorded on-chain.
* Read-only functions allow anyone to query escrow details, signers, and approvals.

---

## Data Structures

### Escrow Record

| Field              | Type              | Description                                        |
| ------------------ | ----------------- | -------------------------------------------------- |
| `initiator`        | `principal`       | Address that created the escrow                    |
| `recipient`        | `principal`       | Address designated to receive funds                |
| `amount`           | `uint`            | Amount locked in escrow                            |
| `required-signers` | `uint`            | Number of approvals required                       |
| `created-at`       | `uint`            | Block height when created                          |
| `release-block`    | `uint`            | Block height after which release is allowed        |
| `status`           | `string-ascii 20` | Escrow state (`pending`, `signed`, `locked`, etc.) |
| `signatures-count` | `uint`            | Number of approvals collected                      |

---

## Contract Constants

| Constant                  | Description                                          |
| ------------------------- | ---------------------------------------------------- |
| `MIN_REQUIRED_SIGNERS`    | Minimum of 2 signers per escrow                      |
| `MAX_SIGNERS`             | Maximum of 10 signers per escrow                     |
| `DISPUTE_PERIOD`          | 288 blocks (~48 hours) window for disputes           |
| `ERR_INVALID_AMOUNT`      | Returned when escrow creation parameters are invalid |
| `ERR_UNAUTHORIZED_SIGNER` | Returned if a signer isn’t authorized                |
| `ERR_TIMELOCK_ACTIVE`     | Returned if release attempted before lock expires    |

---

## Functions

### Public Functions

#### `create-escrow(recipient, amount, signers, lock-blocks)`

Creates a new escrow with defined parameters.

* Validates signer list and amount.
* Initializes escrow with “pending” status.
* Returns the new `escrow-id`.

#### `approve-release(escrow-id)`

Used by an authorized signer to approve the release.

* Increments signature count.
* Updates escrow status (`pending` → `signed` → `locked`).

#### `release-funds(escrow-id)`

Releases funds after required approvals and time lock expiration.

* Requires status to be `locked`.
* Sets status to `released`.

#### `raise-dispute(escrow-id)`

Allows initiator or recipient to raise a dispute within the allowed period.

* Can only be done if escrow is `locked`.
* Sets status to `disputed`.

---

### Read-Only Functions

| Function                                 | Description                             |
| ---------------------------------------- | --------------------------------------- |
| `get-escrow(escrow-id)`                  | Returns full escrow details             |
| `get-escrow-signers(escrow-id)`          | Lists authorized signers                |
| `get-signer-approval(escrow-id, signer)` | Checks if a signer approved             |
| `get-total-escrows()`                    | Returns total number of escrows created |

---

## Escrow Lifecycle

1. **Create Escrow** → Status: `pending`
2. **Signers Approve** → Status: `signed`
3. **All Required Approvals Collected** → Status: `locked`
4. **Time Lock Expires** → Eligible for release
5. **Funds Released** → Status: `released`
6. *(Optional)* **Dispute Raised** → Status: `disputed`

---

## Error Handling

All major failure states are managed through clearly defined error codes:

* Invalid amounts or inputs
* Unauthorized access
* Premature fund release attempts
* Duplicate approvals
* Dispute raised outside the valid time window

---

## Security and Design Notes

* Escrow creation and approval actions are atomic, preventing inconsistent states.
* Signature tracking prevents double approval from the same signer.
* Dispute mechanism ensures fairness even after multi-signature approvals.
* Time-lock enforcement protects against premature or malicious releases.

---

## Future Extensions

* Integration with SIP-010 token standards for tokenized escrows.
* On-chain dispute arbitration mechanisms.
* Optional off-chain dispute mediation interface.

---

### License

This smart contract is released under the **MIT License**.
Use and modify freely with attribution.

---

Would you like me to make this README formatted for GitHub (with code blocks, headings, and proper markdown spacing for readability)?
