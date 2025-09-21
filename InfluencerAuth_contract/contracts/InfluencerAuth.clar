
;; title: InfluencerAuth
;; version: 1.0.0
;; summary: Address reputation system for social media influencer authenticity scoring
;; description: A smart contract that manages influencer reputation scores, verification status,
;;              and authenticity metrics for social media influencers on the Stacks blockchain.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-SCORE (err u101))
(define-constant ERR-ALREADY-VERIFIED (err u102))
(define-constant ERR-NOT-VERIFIED (err u103))
(define-constant ERR-INVALID-PLATFORM (err u104))
(define-constant ERR-PROFILE-NOT-FOUND (err u105))
(define-constant ERR-INVALID-PENALTY (err u106))

(define-constant MIN-REPUTATION-SCORE u0)
(define-constant MAX-REPUTATION-SCORE u100)
(define-constant INITIAL-REPUTATION-SCORE u50)
(define-constant VERIFICATION-BONUS u10)

;; data vars
(define-data-var contract-owner principal CONTRACT-OWNER)
(define-data-var verification-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var total-influencers uint u0)

;; data maps
;; Main influencer profile data
(define-map influencer-profiles
    { address: principal }
    {
        reputation-score: uint,
        verification-status: bool,
        verification-date: (optional uint),
        total-endorsements: uint,
        total-penalties: uint,
        platform-handles: (list 5 { platform: (string-ascii 20), handle: (string-ascii 50) }),
        created-at: uint,
        last-updated: uint
    }
)

;; Endorsement tracking
(define-map endorsements
    { endorser: principal, influencer: principal }
    {
        weight: uint,
        timestamp: uint,
        comment: (string-utf8 256)
    }
)

;; Penalty tracking
(define-map penalties
    { influencer: principal, penalty-id: uint }
    {
        reason: (string-utf8 256),
        score-deduction: uint,
        issued-by: principal,
        timestamp: uint
    }
)

;; Platform verification tracking
(define-map platform-verifications
    { influencer: principal, platform: (string-ascii 20) }
    {
        verified: bool,
        verification-data: (string-utf8 512),
        verified-at: uint,
        verified-by: principal
    }
)

;; Counter for penalty IDs
(define-map penalty-counter { influencer: principal } { count: uint })

;; public functions

;; Register a new influencer profile
(define-public (register-influencer (platform-handles (list 5 { platform: (string-ascii 20), handle: (string-ascii 50) })))
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? influencer-profiles { address: caller })) ERR-ALREADY-VERIFIED)
        (map-set influencer-profiles
            { address: caller }
            {
                reputation-score: INITIAL-REPUTATION-SCORE,
                verification-status: false,
                verification-date: none,
                total-endorsements: u0,
                total-penalties: u0,
                platform-handles: platform-handles,
                created-at: block-height,
                last-updated: block-height
            }
        )
        (var-set total-influencers (+ (var-get total-influencers) u1))
        (ok true)
    )
)

;; Update platform handles
(define-public (update-platform-handles (platform-handles (list 5 { platform: (string-ascii 20), handle: (string-ascii 50) })))
    (let ((caller tx-sender))
        (match (map-get? influencer-profiles { address: caller })
            profile (begin
                (map-set influencer-profiles
                    { address: caller }
                    (merge profile {
                        platform-handles: platform-handles,
                        last-updated: block-height
                    })
                )
                (ok true)
            )
            ERR-PROFILE-NOT-FOUND
        )
    )
)

;; Verify an influencer (only contract owner or authorized verifiers)
(define-public (verify-influencer (influencer principal))
    (let ((caller tx-sender))
        (asserts! (or (is-eq caller (var-get contract-owner)) (is-authorized-verifier caller)) ERR-NOT-AUTHORIZED)
        (match (map-get? influencer-profiles { address: influencer })
            profile (begin
                (asserts! (not (get verification-status profile)) ERR-ALREADY-VERIFIED)
                (map-set influencer-profiles
                    { address: influencer }
                    (merge profile {
                        verification-status: true,
                        verification-date: (some block-height),
                        reputation-score: (+ (get reputation-score profile) VERIFICATION-BONUS),
                        last-updated: block-height
                    })
                )
                (ok true)
            )
            ERR-PROFILE-NOT-FOUND
        )
    )
)

;; Endorse an influencer
(define-public (endorse-influencer (influencer principal) (weight uint) (comment (string-utf8 256)))
    (let ((caller tx-sender))
        (asserts! (and (>= weight u1) (<= weight u5)) ERR-INVALID-SCORE)
        (asserts! (is-some (map-get? influencer-profiles { address: influencer })) ERR-PROFILE-NOT-FOUND)
        (asserts! (not (is-eq caller influencer)) ERR-NOT-AUTHORIZED)

        (map-set endorsements
            { endorser: caller, influencer: influencer }
            {
                weight: weight,
                timestamp: block-height,
                comment: comment
            }
        )

        (match (map-get? influencer-profiles { address: influencer })
            profile (begin
                (map-set influencer-profiles
                    { address: influencer }
                    (merge profile {
                        total-endorsements: (+ (get total-endorsements profile) u1),
                        reputation-score: (calculate-new-reputation-score
                                          (get reputation-score profile)
                                          weight
                                          true),
                        last-updated: block-height
                    })
                )
                (ok true)
            )
            ERR-PROFILE-NOT-FOUND
        )
    )
)

;; Issue a penalty to an influencer (only authorized)
(define-public (issue-penalty (influencer principal) (reason (string-utf8 256)) (score-deduction uint))
    (let (
        (caller tx-sender)
        (penalty-id (get-next-penalty-id influencer))
    )
        (asserts! (or (is-eq caller (var-get contract-owner)) (is-authorized-verifier caller)) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= score-deduction u1) (<= score-deduction u20)) ERR-INVALID-PENALTY)
        (asserts! (is-some (map-get? influencer-profiles { address: influencer })) ERR-PROFILE-NOT-FOUND)

        (map-set penalties
            { influencer: influencer, penalty-id: penalty-id }
            {
                reason: reason,
                score-deduction: score-deduction,
                issued-by: caller,
                timestamp: block-height
            }
        )

        (match (map-get? influencer-profiles { address: influencer })
            profile (begin
                (map-set influencer-profiles
                    { address: influencer }
                    (merge profile {
                        total-penalties: (+ (get total-penalties profile) u1),
                        reputation-score: (if (>= (get reputation-score profile) score-deduction)
                                            (- (get reputation-score profile) score-deduction)
                                            MIN-REPUTATION-SCORE),
                        last-updated: block-height
                    })
                )
                (ok penalty-id)
            )
            ERR-PROFILE-NOT-FOUND
        )
    )
)

;; Verify platform presence
(define-public (verify-platform-presence (influencer principal) (platform (string-ascii 20)) (verification-data (string-utf8 512)))
    (let ((caller tx-sender))
        (asserts! (or (is-eq caller (var-get contract-owner)) (is-authorized-verifier caller)) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? influencer-profiles { address: influencer })) ERR-PROFILE-NOT-FOUND)

        (map-set platform-verifications
            { influencer: influencer, platform: platform }
            {
                verified: true,
                verification-data: verification-data,
                verified-at: block-height,
                verified-by: caller
            }
        )
        (ok true)
    )
)

;; Update contract owner (only current owner)
(define-public (update-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; read only functions

;; Get influencer profile
(define-read-only (get-influencer-profile (address principal))
    (map-get? influencer-profiles { address: address })
)

;; Get reputation score
(define-read-only (get-reputation-score (address principal))
    (match (map-get? influencer-profiles { address: address })
        profile (some (get reputation-score profile))
        none
    )
)

;; Check verification status
(define-read-only (is-verified (address principal))
    (match (map-get? influencer-profiles { address: address })
        profile (get verification-status profile)
        false
    )
)

;; Get endorsement details
(define-read-only (get-endorsement (endorser principal) (influencer principal))
    (map-get? endorsements { endorser: endorser, influencer: influencer })
)

;; Get penalty details
(define-read-only (get-penalty (influencer principal) (penalty-id uint))
    (map-get? penalties { influencer: influencer, penalty-id: penalty-id })
)

;; Get platform verification status
(define-read-only (get-platform-verification (influencer principal) (platform (string-ascii 20)))
    (map-get? platform-verifications { influencer: influencer, platform: platform })
)

;; Get total number of influencers
(define-read-only (get-total-influencers)
    (var-get total-influencers)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if address is authorized verifier
(define-read-only (is-authorized-verifier (address principal))
    ;; For now, only contract owner is authorized
    ;; This can be extended to support multiple verifiers
    (is-eq address (var-get contract-owner))
)

;; private functions

;; Calculate new reputation score based on endorsement
(define-private (calculate-new-reputation-score (current-score uint) (endorsement-weight uint) (is-positive bool))
    (let ((score-change (* endorsement-weight u2))) ;; Each weight point = 2 reputation points
        (if is-positive
            (if (<= (+ current-score score-change) MAX-REPUTATION-SCORE)
                (+ current-score score-change)
                MAX-REPUTATION-SCORE)
            (if (>= current-score score-change)
                (- current-score score-change)
                MIN-REPUTATION-SCORE)
        )
    )
)

;; Get next penalty ID for an influencer
(define-private (get-next-penalty-id (influencer principal))
    (let ((current-count (default-to u0 (get count (map-get? penalty-counter { influencer: influencer })))))
        (map-set penalty-counter { influencer: influencer } { count: (+ current-count u1) })
        current-count
    )
)
