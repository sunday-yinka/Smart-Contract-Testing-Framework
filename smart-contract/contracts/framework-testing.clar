;; Smart Contract Testing Framework
;; A comprehensive framework for testing smart contracts with assertions, test suites, and reporting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-test-not-found (err u101))
(define-constant err-suite-not-found (err u102))
(define-constant err-invalid-assertion (err u103))
(define-constant err-test-already-exists (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-input (err u106))

;; Data Variables
(define-data-var test-counter uint u0)
(define-data-var suite-counter uint u0)
(define-data-var total-tests-run uint u0)
(define-data-var total-tests-passed uint u0)
(define-data-var total-tests-failed uint u0)

;; Data Maps
(define-map test-cases
    uint
    {
        name: (string-ascii 64),
        suite-id: uint,
        status: (string-ascii 10),
        assertion-count: uint,
        passed-assertions: uint,
        failed-assertions: uint,
        creator: principal,
        executed: bool
    }
)

(define-map test-suites
    uint
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        test-count: uint,
        passed-count: uint,
        failed-count: uint,
        creator: principal,
        active: bool
    }
)

(define-map test-results
    {test-id: uint, assertion-id: uint}
    {
        assertion-type: (string-ascii 20),
        expected: (string-ascii 128),
        actual: (string-ascii 128),
        passed: bool,
        message: (string-ascii 256)
    }
)

(define-map authorized-testers principal bool)

;; Private validation functions
(define-private (is-valid-principal (p principal))
    (not (is-eq p 'ST000000000000000000002AMW42H))
)

(define-private (is-valid-string (s (string-ascii 64)))
    (> (len s) u0)
)

(define-private (is-valid-description (s (string-ascii 256)))
    (> (len s) u0)
)

(define-private (is-valid-message (s (string-ascii 256)))
    (> (len s) u0)
)

;; Authorization Functions
(define-public (add-tester (tester principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-principal tester) err-invalid-input)
        (ok (map-set authorized-testers tester true))
    )
)

(define-public (remove-tester (tester principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-principal tester) err-invalid-input)
        (ok (map-delete authorized-testers tester))
    )
)

(define-read-only (is-authorized (tester principal))
    (or 
        (is-eq tester contract-owner)
        (default-to false (map-get? authorized-testers tester))
    )
)

;; Test Suite Management
(define-public (create-test-suite (name (string-ascii 64)) (description (string-ascii 256)))
    (let
        (
            (suite-id (+ (var-get suite-counter) u1))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (is-valid-string name) err-invalid-input)
        (asserts! (is-valid-description description) err-invalid-input)
        (map-set test-suites suite-id
            {
                name: name,
                description: description,
                test-count: u0,
                passed-count: u0,
                failed-count: u0,
                creator: tx-sender,
                active: true
            }
        )
        (var-set suite-counter suite-id)
        (ok suite-id)
    )
)

(define-public (toggle-suite-status (suite-id uint))
    (let
        (
            (suite (unwrap! (map-get? test-suites suite-id) err-suite-not-found))
        )
        (asserts! (is-eq tx-sender (get creator suite)) err-unauthorized)
        (ok (map-set test-suites suite-id
            (merge suite {active: (not (get active suite))})
        ))
    )
)

;; Test Case Management
(define-public (create-test-case (name (string-ascii 64)) (suite-id uint))
    (let
        (
            (test-id (+ (var-get test-counter) u1))
            (suite (unwrap! (map-get? test-suites suite-id) err-suite-not-found))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (get active suite) err-suite-not-found)
        (asserts! (is-valid-string name) err-invalid-input)
        (asserts! (> suite-id u0) err-invalid-input)
        
        (map-set test-cases test-id
            {
                name: name,
                suite-id: suite-id,
                status: "pending",
                assertion-count: u0,
                passed-assertions: u0,
                failed-assertions: u0,
                creator: tx-sender,
                executed: false
            }
        )
        (map-set test-suites suite-id
            (merge suite {test-count: (+ (get test-count suite) u1)})
        )
        (var-set test-counter test-id)
        (ok test-id)
    )
)

;; Assertion Functions
(define-public (assert-equal-uint (test-id uint) (expected uint) (actual uint) (message (string-ascii 256)))
    (let
        (
            (test (unwrap! (map-get? test-cases test-id) err-test-not-found))
            (assertion-id (+ (get assertion-count test) u1))
            (passed (is-eq expected actual))
            (validated-test-id (if (> test-id u0) test-id u0))
            (validated-assertion-id (if (> assertion-id u0) assertion-id u0))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (> validated-test-id u0) err-invalid-input)
        (asserts! (is-valid-message message) err-invalid-input)
        
        (map-set test-results {test-id: validated-test-id, assertion-id: validated-assertion-id}
            {
                assertion-type: "equal-uint",
                expected: (int-to-ascii (to-int expected)),
                actual: (int-to-ascii (to-int actual)),
                passed: passed,
                message: message
            }
        )
        (map-set test-cases validated-test-id
            (merge test {
                assertion-count: validated-assertion-id,
                passed-assertions: (if passed (+ (get passed-assertions test) u1) (get passed-assertions test)),
                failed-assertions: (if passed (get failed-assertions test) (+ (get failed-assertions test) u1))
            })
        )
        (ok passed)
    )
)

(define-public (assert-true (test-id uint) (condition bool) (message (string-ascii 256)))
    (let
        (
            (test (unwrap! (map-get? test-cases test-id) err-test-not-found))
            (assertion-id (+ (get assertion-count test) u1))
            (validated-test-id (if (> test-id u0) test-id u0))
            (validated-assertion-id (if (> assertion-id u0) assertion-id u0))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (> validated-test-id u0) err-invalid-input)
        (asserts! (is-valid-message message) err-invalid-input)
        
        (map-set test-results {test-id: validated-test-id, assertion-id: validated-assertion-id}
            {
                assertion-type: "assert-true",
                expected: "true",
                actual: (if condition "true" "false"),
                passed: condition,
                message: message
            }
        )
        (map-set test-cases validated-test-id
            (merge test {
                assertion-count: validated-assertion-id,
                passed-assertions: (if condition (+ (get passed-assertions test) u1) (get passed-assertions test)),
                failed-assertions: (if condition (get failed-assertions test) (+ (get failed-assertions test) u1))
            })
        )
        (ok condition)
    )
)

(define-public (assert-principal-equal (test-id uint) (expected principal) (actual principal) (message (string-ascii 256)))
    (let
        (
            (test (unwrap! (map-get? test-cases test-id) err-test-not-found))
            (assertion-id (+ (get assertion-count test) u1))
            (passed (is-eq expected actual))
            (validated-test-id (if (> test-id u0) test-id u0))
            (validated-assertion-id (if (> assertion-id u0) assertion-id u0))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (> validated-test-id u0) err-invalid-input)
        (asserts! (is-valid-principal expected) err-invalid-input)
        (asserts! (is-valid-principal actual) err-invalid-input)
        (asserts! (is-valid-message message) err-invalid-input)
        
        (map-set test-results {test-id: validated-test-id, assertion-id: validated-assertion-id}
            {
                assertion-type: "principal-equal",
                expected: "principal-check",
                actual: "principal-check",
                passed: passed,
                message: message
            }
        )
        (map-set test-cases validated-test-id
            (merge test {
                assertion-count: validated-assertion-id,
                passed-assertions: (if passed (+ (get passed-assertions test) u1) (get passed-assertions test)),
                failed-assertions: (if passed (get failed-assertions test) (+ (get failed-assertions test) u1))
            })
        )
        (ok passed)
    )
)

;; Test Execution and Reporting
(define-public (finalize-test (test-id uint))
    (let
        (
            (test (unwrap! (map-get? test-cases test-id) err-test-not-found))
            (suite (unwrap! (map-get? test-suites (get suite-id test)) err-suite-not-found))
            (all-passed (is-eq (get failed-assertions test) u0))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (> test-id u0) err-invalid-input)
        
        (map-set test-cases test-id
            (merge test {
                status: (if all-passed "passed" "failed"),
                executed: true
            })
        )
        (map-set test-suites (get suite-id test)
            (merge suite {
                passed-count: (if all-passed (+ (get passed-count suite) u1) (get passed-count suite)),
                failed-count: (if all-passed (get failed-count suite) (+ (get failed-count suite) u1))
            })
        )
        (var-set total-tests-run (+ (var-get total-tests-run) u1))
        (if all-passed
            (var-set total-tests-passed (+ (var-get total-tests-passed) u1))
            (var-set total-tests-failed (+ (var-get total-tests-failed) u1))
        )
        (ok all-passed)
    )
)

;; Read-Only Functions
(define-read-only (get-test-case (test-id uint))
    (map-get? test-cases test-id)
)

(define-read-only (get-test-suite (suite-id uint))
    (map-get? test-suites suite-id)
)

(define-read-only (get-test-result (test-id uint) (assertion-id uint))
    (map-get? test-results {test-id: test-id, assertion-id: assertion-id})
)

(define-read-only (get-global-stats)
    (ok {
        total-tests: (var-get test-counter),
        total-suites: (var-get suite-counter),
        tests-run: (var-get total-tests-run),
        tests-passed: (var-get total-tests-passed),
        tests-failed: (var-get total-tests-failed)
    })
)

;; Helper Function
(define-private (int-to-ascii (value int))
    (if (< value 0)
        "-"
        (if (is-eq value 0)
            "0"
            "positive"
        )
    )
)