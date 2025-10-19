# Smart Contract Testing Framework

A comprehensive Clarity smart contract that provides a robust testing infrastructure for blockchain applications. This framework enables developers to create, organize, execute, and track test suites with detailed assertion capabilities.

## Overview

This testing framework allows developers to:
- Organize tests into logical suites
- Execute multiple assertion types
- Track test results with detailed metrics
- Manage authorization for multiple testers
- Generate comprehensive testing reports

## Features

### 🎯 Core Capabilities

1. **Test Suite Management**
   - Create hierarchical test organizations
   - Toggle suite activation status
   - Track suite-level pass/fail statistics

2. **Test Case Creation**
   - Associate tests with specific suites
   - Track individual test execution status
   - Monitor assertion counts per test

3. **Assertion Types**
   - `assert-equal-uint`: Compare unsigned integer values
   - `assert-true`: Verify boolean conditions
   - `assert-principal-equal`: Compare principal addresses

4. **Authorization System**
   - Owner-controlled access management
   - Multi-tester support
   - Granular permission controls

5. **Results Tracking**
   - Detailed assertion-level results
   - Expected vs actual value recording
   - Custom messages for debugging

## Contract Functions

### Authorization Functions

#### `add-tester`
```clarity
(add-tester (tester principal))
```
Grants testing permissions to a principal. Only callable by contract owner.

**Parameters:**
- `tester`: Principal address to authorize

**Returns:** `(ok true)` on success

#### `remove-tester`
```clarity
(remove-tester (tester principal))
```
Revokes testing permissions from a principal. Only callable by contract owner.

**Parameters:**
- `tester`: Principal address to revoke

**Returns:** `(ok true)` on success

#### `is-authorized` (Read-Only)
```clarity
(is-authorized (tester principal))
```
Checks if a principal has testing permissions.

**Returns:** `bool` - true if authorized

---

### Test Suite Functions

#### `create-test-suite`
```clarity
(create-test-suite (name (string-ascii 64)) (description (string-ascii 256)))
```
Creates a new test suite for organizing related tests.

**Parameters:**
- `name`: Suite name (max 64 characters)
- `description`: Suite description (max 256 characters)

**Returns:** `(ok suite-id)` - ID of created suite

**Example:**
```clarity
(create-test-suite "Token Tests" "Tests for token transfer functionality")
```

#### `toggle-suite-status`
```clarity
(toggle-suite-status (suite-id uint))
```
Activates or deactivates a test suite.

**Parameters:**
- `suite-id`: ID of the suite to toggle

**Returns:** `(ok true)` on success

---

### Test Case Functions

#### `create-test-case`
```clarity
(create-test-case (name (string-ascii 64)) (suite-id uint))
```
Creates a new test case within a suite.

**Parameters:**
- `name`: Test case name (max 64 characters)
- `suite-id`: Parent suite ID

**Returns:** `(ok test-id)` - ID of created test

**Example:**
```clarity
(create-test-case "Transfer 100 tokens" u1)
```

---

### Assertion Functions

#### `assert-equal-uint`
```clarity
(assert-equal-uint (test-id uint) (expected uint) (actual uint) (message (string-ascii 256)))
```
Asserts that two unsigned integers are equal.

**Parameters:**
- `test-id`: ID of the test case
- `expected`: Expected value
- `actual`: Actual value
- `message`: Description of the assertion

**Returns:** `(ok bool)` - true if assertion passed

**Example:**
```clarity
(assert-equal-uint u1 u100 (get-balance user) "Balance should be 100")
```

#### `assert-true`
```clarity
(assert-true (test-id uint) (condition bool) (message (string-ascii 256)))
```
Asserts that a condition is true.

**Parameters:**
- `test-id`: ID of the test case
- `condition`: Boolean condition to verify
- `message`: Description of the assertion

**Returns:** `(ok bool)` - true if assertion passed

**Example:**
```clarity
(assert-true u1 (is-owner tx-sender) "Caller should be owner")
```

#### `assert-principal-equal`
```clarity
(assert-principal-equal (test-id uint) (expected principal) (actual principal) (message (string-ascii 256)))
```
Asserts that two principals are equal.

**Parameters:**
- `test-id`: ID of the test case
- `expected`: Expected principal
- `actual`: Actual principal
- `message`: Description of the assertion

**Returns:** `(ok bool)` - true if assertion passed

---

### Test Execution Functions

#### `finalize-test`
```clarity
(finalize-test (test-id uint))
```
Completes a test case and records final results.

**Parameters:**
- `test-id`: ID of the test to finalize

**Returns:** `(ok bool)` - true if all assertions passed

---

### Query Functions (Read-Only)

#### `get-test-case`
```clarity
(get-test-case (test-id uint))
```
Retrieves complete test case information.

**Returns:** Optional tuple with test details

#### `get-test-suite`
```clarity
(get-test-suite (suite-id uint))
```
Retrieves complete test suite information.

**Returns:** Optional tuple with suite details

#### `get-test-result`
```clarity
(get-test-result (test-id uint) (assertion-id uint))
```
Retrieves specific assertion result.

**Returns:** Optional tuple with assertion details

#### `get-global-stats`
```clarity
(get-global-stats)
```
Retrieves overall testing statistics.

**Returns:** Tuple containing:
- `total-tests`: Total number of tests created
- `total-suites`: Total number of suites created
- `tests-run`: Number of completed tests
- `tests-passed`: Number of passed tests
- `tests-failed`: Number of failed tests

---

## Usage Workflow

### 1. Setup Authorization
```clarity
;; Contract owner authorizes testers
(contract-call? .testing-framework add-tester 'ST1TESTER...)
```

### 2. Create Test Suite
```clarity
;; Create a suite for related tests
(contract-call? .testing-framework create-test-suite 
    "NFT Contract Tests" 
    "Comprehensive tests for NFT minting and transfers")
;; Returns: (ok u1)
```

### 3. Create Test Cases
```clarity
;; Create individual tests within the suite
(contract-call? .testing-framework create-test-case 
    "Mint NFT Test" 
    u1)
;; Returns: (ok u1)
```

### 4. Execute Assertions
```clarity
;; Run assertions within the test
(contract-call? .testing-framework assert-equal-uint 
    u1 
    u5 
    (var-get nft-counter) 
    "NFT counter should be 5")

(contract-call? .testing-framework assert-true 
    u1 
    (is-some (nft-get-owner? my-nft u1)) 
    "NFT should have an owner")
```

### 5. Finalize Test
```clarity
;; Complete the test and record results
(contract-call? .testing-framework finalize-test u1)
;; Returns: (ok true) if all assertions passed
```

### 6. Check Results
```clarity
;; View test case details
(contract-call? .testing-framework get-test-case u1)

;; View global statistics
(contract-call? .testing-framework get-global-stats)
```

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner |
| u101 | `err-test-not-found` | Test case doesn't exist |
| u102 | `err-suite-not-found` | Test suite doesn't exist |
| u103 | `err-invalid-assertion` | Invalid assertion parameters |
| u104 | `err-test-already-exists` | Test case ID conflict |
| u105 | `err-unauthorized` | Caller lacks permissions |
| u106 | `err-invalid-input` | Invalid input parameters |

---

## Data Structures

### Test Case
```clarity
{
    name: (string-ascii 64),
    suite-id: uint,
    status: (string-ascii 10),      ;; "pending", "passed", "failed"
    assertion-count: uint,
    passed-assertions: uint,
    failed-assertions: uint,
    creator: principal,
    executed: bool
}
```

### Test Suite
```clarity
{
    name: (string-ascii 64),
    description: (string-ascii 256),
    test-count: uint,
    passed-count: uint,
    failed-count: uint,
    creator: principal,
    active: bool
}
```

### Test Result
```clarity
{
    assertion-type: (string-ascii 20),
    expected: (string-ascii 128),
    actual: (string-ascii 128),
    passed: bool,
    message: (string-ascii 256)
}
```

---

## Best Practices

1. **Organize Tests Logically**: Group related tests into suites (e.g., "Token Transfer Tests", "Access Control Tests")

2. **Use Descriptive Names**: Clear test and assertion names improve maintainability

3. **Meaningful Messages**: Include context in assertion messages for easier debugging

4. **Finalize Tests**: Always call `finalize-test` to properly record results

5. **Check Authorization**: Ensure testers are authorized before running tests

6. **Review Statistics**: Regularly check `get-global-stats` to monitor test coverage

---

## Security Features

- ✅ Input validation on all public functions
- ✅ Principal address verification
- ✅ String length validation
- ✅ Authorization checks on write operations
- ✅ Owner-only administrative functions
- ✅ Zero warnings from Clarity static analyzer

