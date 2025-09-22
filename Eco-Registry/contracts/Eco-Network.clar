;; Waste Reduction Incentives Smart Contract
;; A comprehensive system for tracking waste reduction activities and rewarding participants

;; ===== CONSTANTS =====

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_INVALID_CATEGORY (err u105))
(define-constant ERR_INVALID_WEIGHT (err u106))
(define-constant ERR_UNAUTHORIZED (err u107))
(define-constant ERR_PROGRAM_INACTIVE (err u108))
(define-constant ERR_INVALID_MULTIPLIER (err u109))
(define-constant ERR_REWARD_CALCULATION_FAILED (err u110))
(define-constant ERR_INVALID_REPORT_ID (err u111))
(define-constant ERR_INVALID_PRINCIPAL (err u112))

;; Waste categories with different reward multipliers
(define-constant CATEGORY_ORGANIC u1)
(define-constant CATEGORY_PLASTIC u2)
(define-constant CATEGORY_PAPER u3)
(define-constant CATEGORY_ELECTRONIC u4)
(define-constant CATEGORY_METAL u5)

;; Minimum weight in grams for waste reporting
(define-constant MIN_WASTE_WEIGHT u100)
;; Maximum weight in grams for single report
(define-constant MAX_WASTE_WEIGHT u100000)
;; Base reward per gram (in microSTX)
(define-constant BASE_REWARD_PER_GRAM u10)

;; ===== DATA VARIABLES =====

(define-data-var contract-active bool true)
(define-data-var total-rewards-distributed uint u0)
(define-data-var total-waste-processed uint u0)
(define-data-var reward-pool uint u0)

;; ===== DATA MAPS =====

;; User profiles and statistics
(define-map user-profiles
    { user: principal }
    {
        total-waste-reported: uint,
        total-rewards-earned: uint,
        registration-block: uint,
        active: bool
    }
)

;; Waste reports submitted by users
(define-map waste-reports
    { report-id: uint }
    {
        user: principal,
        category: uint,
        weight-grams: uint,
        timestamp: uint,
        verified: bool,
        reward-amount: uint,
        reward-claimed: bool
    }
)

;; Category multipliers for different waste types
(define-map category-multipliers
    { category: uint }
    { multiplier: uint }
)

;; Authorized verifiers who can validate waste reports
(define-map authorized-verifiers
    { verifier: principal }
    { active: bool }
)

;; Track report IDs
(define-data-var next-report-id uint u1)

;; ===== PRIVATE FUNCTIONS =====

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

;; Check if user is registered
(define-private (is-user-registered (user principal))
    (is-some (map-get? user-profiles { user: user }))
)

;; Check if category is valid
(define-private (is-valid-category (category uint))
    (and (>= category u1) (<= category u5))
)

;; Check if weight is within valid range
(define-private (is-valid-weight (weight uint))
    (and (>= weight MIN_WASTE_WEIGHT) (<= weight MAX_WASTE_WEIGHT))
)

;; Validate report ID
(define-private (is-valid-report-id (report-id uint))
    (and (> report-id u0) (< report-id (var-get next-report-id)))
)

;; Validate principal (not zero principal)
(define-private (is-valid-principal (principal-to-check principal))
    (not (is-eq principal-to-check 'SP000000000000000000002Q6VF78))
)

;; Calculate reward based on category and weight
(define-private (calculate-reward (category uint) (weight uint))
    (let
        (
            (multiplier (default-to u100 (get multiplier (map-get? category-multipliers { category: category }))))
            (base-reward (* weight BASE_REWARD_PER_GRAM))
        )
        (/ (* base-reward multiplier) u100)
    )
)

;; Get current block height
(define-private (get-current-block)
    stacks-block-height
)

;; ===== PUBLIC FUNCTIONS =====

;; Initialize the contract with default category multipliers
(define-public (initialize-contract)
    (begin
        (asserts! (is-owner) ERR_OWNER_ONLY)
        (try! (set-category-multiplier CATEGORY_ORGANIC u150))  ;; 1.5x multiplier for organic waste
        (try! (set-category-multiplier CATEGORY_PLASTIC u200)) ;; 2.0x multiplier for plastic
        (try! (set-category-multiplier CATEGORY_PAPER u120))   ;; 1.2x multiplier for paper
        (try! (set-category-multiplier CATEGORY_ELECTRONIC u300)) ;; 3.0x multiplier for e-waste
        (try! (set-category-multiplier CATEGORY_METAL u180))   ;; 1.8x multiplier for metal
        (ok true)
    )
)

;; Register a new user
(define-public (register-user)
    (let
        (
            (user tx-sender)
            (current-block (get-current-block))
        )
        (asserts! (var-get contract-active) ERR_PROGRAM_INACTIVE)
        (asserts! (not (is-user-registered user)) ERR_ALREADY_EXISTS)
        (map-set user-profiles
            { user: user }
            {
                total-waste-reported: u0,
                total-rewards-earned: u0,
                registration-block: current-block,
                active: true
            }
        )
        (ok true)
    )
)

;; Submit a waste report
(define-public (submit-waste-report (category uint) (weight-grams uint))
    (let
        (
            (user tx-sender)
            (report-id (var-get next-report-id))
            (current-block (get-current-block))
            (reward-amount (calculate-reward category weight-grams))
        )
        (asserts! (var-get contract-active) ERR_PROGRAM_INACTIVE)
        (asserts! (is-user-registered user) ERR_NOT_FOUND)
        (asserts! (is-valid-category category) ERR_INVALID_CATEGORY)
        (asserts! (is-valid-weight weight-grams) ERR_INVALID_WEIGHT)
        
        ;; Create waste report
        (map-set waste-reports
            { report-id: report-id }
            {
                user: user,
                category: category,
                weight-grams: weight-grams,
                timestamp: current-block,
                verified: false,
                reward-amount: reward-amount,
                reward-claimed: false
            }
        )
        
        ;; Update user profile
        (match (map-get? user-profiles { user: user })
            user-data (begin
                (map-set user-profiles
                    { user: user }
                    (merge user-data { total-waste-reported: (+ (get total-waste-reported user-data) weight-grams) })
                )
                true
            )
            false
        )
        
        ;; Update global statistics
        (var-set total-waste-processed (+ (var-get total-waste-processed) weight-grams))
        (var-set next-report-id (+ report-id u1))
        
        (ok report-id)
    )
)

;; Verify a waste report (only authorized verifiers)
(define-public (verify-waste-report (report-id uint))
    (let
        (
            (verifier tx-sender)
        )
        (asserts! (var-get contract-active) ERR_PROGRAM_INACTIVE)
        (asserts! (is-valid-report-id report-id) ERR_INVALID_REPORT_ID)
        (asserts! (default-to false (get active (map-get? authorized-verifiers { verifier: verifier }))) ERR_UNAUTHORIZED)
        
        (let
            (
                (report (unwrap! (map-get? waste-reports { report-id: report-id }) ERR_NOT_FOUND))
            )
            (asserts! (not (get verified report)) ERR_ALREADY_EXISTS)
            
            ;; Update report as verified
            (map-set waste-reports
                { report-id: report-id }
                (merge report { verified: true })
            )
            
            (ok true)
        )
    )
)

;; Claim reward for verified waste report
(define-public (claim-reward (report-id uint))
    (let
        (
            (user tx-sender)
        )
        (asserts! (var-get contract-active) ERR_PROGRAM_INACTIVE)
        (asserts! (is-valid-report-id report-id) ERR_INVALID_REPORT_ID)
        
        (let
            (
                (report (unwrap! (map-get? waste-reports { report-id: report-id }) ERR_NOT_FOUND))
                (reward-amount (get reward-amount report))
            )
            (asserts! (is-eq (get user report) user) ERR_UNAUTHORIZED)
            (asserts! (get verified report) ERR_UNAUTHORIZED)
            (asserts! (not (get reward-claimed report)) ERR_ALREADY_EXISTS)
            (asserts! (>= (var-get reward-pool) reward-amount) ERR_INSUFFICIENT_BALANCE)
            
            ;; Transfer reward to user
            (try! (stx-transfer? reward-amount (as-contract tx-sender) user))
            
            ;; Update report as claimed
            (map-set waste-reports
                { report-id: report-id }
                (merge report { reward-claimed: true })
            )
            
            ;; Update user profile
            (match (map-get? user-profiles { user: user })
                user-data (begin
                    (map-set user-profiles
                        { user: user }
                        (merge user-data { total-rewards-earned: (+ (get total-rewards-earned user-data) reward-amount) })
                    )
                    true
                )
                false
            )
            
            ;; Update global statistics
            (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
            (var-set reward-pool (- (var-get reward-pool) reward-amount))
            
            (ok reward-amount)
        )
    )
)

;; Add funds to reward pool (contract owner or donations)
(define-public (add-to-reward-pool (amount uint))
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set reward-pool (+ (var-get reward-pool) amount))
        (ok true)
    )
)

;; Set category multiplier (owner only)
(define-public (set-category-multiplier (category uint) (multiplier uint))
    (begin
        (asserts! (is-owner) ERR_OWNER_ONLY)
        (asserts! (is-valid-category category) ERR_INVALID_CATEGORY)
        (asserts! (> multiplier u0) ERR_INVALID_MULTIPLIER)
        (map-set category-multipliers
            { category: category }
            { multiplier: multiplier }
        )
        (ok true)
    )
)

;; Add authorized verifier (owner only)
(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-owner) ERR_OWNER_ONLY)
        (asserts! (is-valid-principal verifier) ERR_INVALID_PRINCIPAL)
        (asserts! (not (is-eq verifier CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
        (map-set authorized-verifiers
            { verifier: verifier }
            { active: true }
        )
        (ok true)
    )
)

;; Remove authorized verifier (owner only)
(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-owner) ERR_OWNER_ONLY)
        (asserts! (is-valid-principal verifier) ERR_INVALID_PRINCIPAL)
        (map-set authorized-verifiers
            { verifier: verifier }
            { active: false }
        )
        (ok true)
    )
)

;; Toggle contract active status (owner only)
(define-public (set-contract-status (active bool))
    (begin
        (asserts! (is-owner) ERR_OWNER_ONLY)
        (var-set contract-active active)
        (ok true)
    )
)

;; Emergency withdraw (owner only)
(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-owner) ERR_OWNER_ONLY)
        (asserts! (<= amount (var-get reward-pool)) ERR_INSUFFICIENT_BALANCE)
        (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
        (var-set reward-pool (- (var-get reward-pool) amount))
        (ok true)
    )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles { user: user })
)

;; Get waste report details
(define-read-only (get-waste-report (report-id uint))
    (map-get? waste-reports { report-id: report-id })
)

;; Get category multiplier
(define-read-only (get-category-multiplier (category uint))
    (map-get? category-multipliers { category: category })
)

;; Check if verifier is authorized
(define-read-only (is-authorized-verifier (verifier principal))
    (default-to false (get active (map-get? authorized-verifiers { verifier: verifier })))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-rewards-distributed: (var-get total-rewards-distributed),
        total-waste-processed: (var-get total-waste-processed),
        reward-pool: (var-get reward-pool),
        contract-active: (var-get contract-active),
        next-report-id: (var-get next-report-id)
    }
)

;; Calculate potential reward for given category and weight
(define-read-only (calculate-potential-reward (category uint) (weight-grams uint))
    (if (and (is-valid-category category) (is-valid-weight weight-grams))
        (ok (calculate-reward category weight-grams))
        (err ERR_INVALID_AMOUNT)
    )
)

;; Check if user can claim reward for specific report
(define-read-only (can-claim-reward (user principal) (report-id uint))
    (match (map-get? waste-reports { report-id: report-id })
        report (and
            (is-eq (get user report) user)
            (get verified report)
            (not (get reward-claimed report))
        )
        false
    )
)

;; Get user's unclaimed rewards
(define-read-only (get-user-unclaimed-rewards (user principal))
    ;; Note: This is a simplified version. In a real implementation,
    ;; you might want to iterate through reports to calculate total unclaimed rewards
    (let
        (
            (user-data (map-get? user-profiles { user: user }))
        )
        (match user-data
            profile (get total-rewards-earned profile)
            u0
        )
    )
)