;; Maritime Insurance & Compliance Smart Contract
;; Decentralized system for vessel registration, dynamic risk assessment, automated insurance,
;; regulatory compliance monitoring, and claims management in the shipping industry

;; Role-based access control identifiers
(define-constant contract-owner tx-sender)
(define-constant role-admin u1)
(define-constant role-inspector u2)
(define-constant role-operator u3)

;; Error codes for exceptional conditions
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-VESSEL-NOT-FOUND (err u101))
(define-constant ERR-VESSEL-EXISTS (err u102))
(define-constant ERR-INVALID-RISK-SCORE (err u103))
(define-constant ERR-CLAIM-NOT-FOUND (err u104))
(define-constant ERR-CLAIM-PROCESSED (err u105))
(define-constant ERR-INSUFFICIENT-PREMIUM (err u106))
(define-constant ERR-INSURANCE-EXPIRED (err u107))
(define-constant ERR-INVALID-INSPECTION-DATE (err u108))
(define-constant ERR-CERTIFICATE-EXPIRED (err u109))
(define-constant ERR-INVALID-CLASSIFICATION (err u110))
(define-constant ERR-INVALID-ROLE (err u111))
(define-constant ERR-CONTRACT-DISABLED (err u112))
(define-constant ERR-SYSTEM-PAUSED (err u113))
(define-constant ERR-INVALID-YEAR (err u114))
(define-constant ERR-INVALID-TONNAGE (err u115))
(define-constant ERR-INVALID-VALUE (err u116))
(define-constant ERR-INVALID-COVERAGE-PERIOD (err u117))
(define-constant ERR-CLAIM-AMOUNT-EXCESSIVE (err u118))
(define-constant ERR-INVALID-INCIDENT-DATE (err u119))
(define-constant ERR-INVALID-COMPLIANCE-SCORE (err u120))
(define-constant ERR-INVALID-PARAMETER (err u121))
(define-constant ERR-EMPTY-STRING (err u122))
(define-constant ERR-INVALID-LIST-ITEM (err u123))

;; Risk assessment boundaries
(define-constant max-risk-score u100)
(define-constant min-risk-score u1)
(define-constant high-risk-threshold u70)
(define-constant medium-risk-threshold u40)

;; Insurance calculation parameters
(define-constant base-premium-rate u1000)
(define-constant risk-multiplier u10)
(define-constant max-claim-amount u10000000000)

;; Vessel registry with comprehensive tracking data
(define-map vessels
  { vessel-id: (string-ascii 20) }
  {
    owner: principal,
    name: (string-ascii 50),
    vessel-type: (string-ascii 20),
    imo-number: (string-ascii 15),
    flag-state: (string-ascii 3),
    gross-tonnage: uint,
    build-year: uint,
    risk-score: uint,
    premium-amount: uint,
    policy-expires-at: uint,
    last-inspection: uint,
    is-compliant: bool,
    is-active: bool,
    registered-at: uint
  }
)

;; Risk assessments with weighted component analysis
(define-map risk-assessments
  { vessel-id: (string-ascii 20), assessment-id: uint }
  {
    assessor: principal,
    factors: {
      age-factor: uint,
      maintenance-factor: uint,
      route-factor: uint,
      crew-factor: uint,
      weather-factor: uint,
      cargo-factor: uint
    },
    total-score: uint,
    assessed-at: uint,
    expires-at: uint,
    notes: (string-ascii 200)
  }
)

;; Insurance claims tracking and processing
(define-map claims
  { claim-id: uint }
  {
    vessel-id: (string-ascii 20),
    claimant: principal,
    amount-requested: uint,
    incident-type: (string-ascii 30),
    incident-date: uint,
    filed-at: uint,
    description: (string-ascii 300),
    status: (string-ascii 20),
    amount-approved: uint,
    processor: (optional principal),
    processed-at: (optional uint)
  }
)

;; Compliance inspections and certifications
(define-map compliance-records
  { vessel-id: (string-ascii 20), record-id: uint }
  {
    inspector: principal,
    inspection-type: (string-ascii 30),
    inspected-at: uint,
    score: uint,
    deficiencies: (list 10 (string-ascii 100)),
    corrective-actions: (list 10 (string-ascii 100)),
    next-inspection-due: uint,
    certificate-issued: bool
  }
)

;; User permissions and access control
(define-map user-roles
  { user: principal }
  { 
    role: uint, 
    active: bool, 
    granted-by: principal, 
    granted-at: uint 
  }
)

;; State counters for unique identifiers
(define-data-var next-assessment-id uint u1)
(define-data-var next-claim-id uint u1)
(define-data-var next-record-id uint u1)
(define-data-var contract-active bool true)
(define-data-var system-paused bool false)

;; Validates non-empty string content
(define-private (is-valid-string (str (string-ascii 200)))
  (> (len str) u0)
)

;; Ensures vessel identifier format meets requirements
(define-private (is-valid-vessel-id (id (string-ascii 20)))
  (and 
    (> (len id) u0)
    (<= (len id) u20)
  )
)

;; Validates string length against maximum
(define-private (is-valid-length (str (string-ascii 300)) (max-len uint))
  (and 
    (> (len str) u0)
    (<= (len str) max-len)
  )
)

;; Confirms role is within valid range
(define-private (is-valid-role (role uint))
  (and (>= role u1) (<= role u3))
)

;; Validates risk factor within acceptable range
(define-private (is-valid-risk-factor (factor uint))
  (and (>= factor u0) (<= factor u100))
)

;; Checks compliance score validity
(define-private (is-valid-compliance-score (score uint))
  (and (>= score u0) (<= score u100))
)

;; Prevents use of zero address
(define-private (is-valid-principal (user principal))
  (not (is-eq user 'SP000000000000000000002Q6VF78))
)

;; Validates claim identifier range
(define-private (is-valid-claim-id (id uint))
  (and (> id u0) (< id u4294967295))
)

;; Checks individual list item validity
(define-private (is-valid-list-item (item (string-ascii 100)))
  (and (>= (len item) u0) (<= (len item) u100))
)

;; Validates entire string list
(define-private (is-valid-string-list (items (list 10 (string-ascii 100))))
  (fold check-list-item items true)
)

;; Helper for list validation
(define-private (check-list-item (item (string-ascii 100)) (valid bool))
  (and valid (is-valid-list-item item))
)

;; Checks if caller is contract owner
(define-read-only (is-owner (user principal))
  (is-eq user contract-owner)
)

;; Verifies user has required role and is active
(define-read-only (has-role (user principal) (required-role uint))
  (match (map-get? user-roles { user: user })
    role-data (and (>= (get role role-data) required-role) (get active role-data))
    false
  )
)

;; Checks if user is authorized for operation
(define-read-only (is-authorized (user principal) (required-role uint))
  (or (is-owner user) (has-role user required-role))
)

;; Toggles system emergency pause
(define-public (set-system-pause (paused bool))
  (begin
    (asserts! (is-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set system-paused paused)
    (ok paused)
  )
)

;; Permanently disables contract
(define-public (disable-contract)
  (begin
    (asserts! (is-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set contract-active false)
    (ok true)
  )
)

;; Grants role to user
(define-public (grant-role (user principal) (role uint))
  (begin
    (asserts! (is-owner tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-valid-principal user) ERR-INVALID-PARAMETER)
    (asserts! (is-valid-role role) ERR-INVALID-ROLE)
    (ok (map-set user-roles
      { user: user }
      {
        role: role,
        active: true,
        granted-by: tx-sender,
        granted-at: block-height
      }
    ))
  )
)

;; Revokes user role
(define-public (revoke-role (user principal))
  (begin
    (asserts! (is-owner tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-valid-principal user) ERR-INVALID-PARAMETER)
    (ok (map-set user-roles
      { user: user }
      {
        role: u0,
        active: false,
        granted-by: tx-sender,
        granted-at: block-height
      }
    ))
  )
)

;; Registers new vessel in platform
(define-public (register-vessel 
  (id (string-ascii 20))
  (vessel-name (string-ascii 50))
  (vtype (string-ascii 20))
  (imo (string-ascii 15))
  (flag (string-ascii 3))
  (tonnage uint)
  (year uint))
  
  (let ((current-block block-height))
    (begin
      (asserts! (var-get contract-active) ERR-CONTRACT-DISABLED)
      (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
      (asserts! (is-valid-length vessel-name u50) ERR-EMPTY-STRING)
      (asserts! (is-valid-length vtype u20) ERR-EMPTY-STRING)
      (asserts! (is-valid-length imo u15) ERR-EMPTY-STRING)
      (asserts! (is-valid-length flag u3) ERR-EMPTY-STRING)
      (asserts! (is-none (map-get? vessels { vessel-id: id })) ERR-VESSEL-EXISTS)
      (asserts! (> year u1900) ERR-INVALID-YEAR)
      (asserts! (> tonnage u0) ERR-INVALID-TONNAGE)
      
      (ok (map-set vessels
        { vessel-id: id }
        {
          owner: tx-sender,
          name: vessel-name,
          vessel-type: vtype,
          imo-number: imo,
          flag-state: flag,
          gross-tonnage: tonnage,
          build-year: year,
          risk-score: u50,
          premium-amount: u0,
          policy-expires-at: u0,
          last-inspection: u0,
          is-compliant: false,
          is-active: true,
          registered-at: current-block
        }
      ))
    )
  )
)

;; Updates vessel operational status
(define-public (set-vessel-status (id (string-ascii 20)) (active bool))
  (let ((vessel (unwrap! (map-get? vessels { vessel-id: id }) ERR-VESSEL-NOT-FOUND)))
    (begin
      (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
      (asserts! (or (is-eq tx-sender (get owner vessel)) 
                   (is-authorized tx-sender role-admin)) ERR-UNAUTHORIZED)
      
      (ok (map-set vessels
        { vessel-id: id }
        (merge vessel { is-active: active })
      ))
    )
  )
)

;; Calculates weighted risk score from components
(define-private (calculate-risk-score 
  (age uint)
  (maintenance uint)
  (route uint)
  (crew uint)
  (weather uint)
  (cargo uint))
  
  (let ((weighted-sum (+ 
    (* age u15)
    (* maintenance u25)
    (* route u20)
    (* crew u15)
    (* weather u15)
    (* cargo u10)
  )))
    (/ weighted-sum u100)
  )
)

;; Conducts comprehensive vessel risk assessment
(define-public (assess-risk
  (id (string-ascii 20))
  (age uint)
  (maintenance uint)
  (route uint)
  (crew uint)
  (weather uint)
  (cargo uint)
  (assessment-notes (string-ascii 200)))
  
  (let (
    (vessel (unwrap! (map-get? vessels { vessel-id: id }) ERR-VESSEL-NOT-FOUND))
    (assessment-id (var-get next-assessment-id))
    (total-score (calculate-risk-score age maintenance route crew weather cargo))
  )
    (begin
      (asserts! (is-authorized tx-sender role-inspector) ERR-UNAUTHORIZED)
      (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
      (asserts! (is-valid-risk-factor age) ERR-INVALID-RISK-SCORE)
      (asserts! (is-valid-risk-factor maintenance) ERR-INVALID-RISK-SCORE)
      (asserts! (is-valid-risk-factor route) ERR-INVALID-RISK-SCORE)
      (asserts! (is-valid-risk-factor crew) ERR-INVALID-RISK-SCORE)
      (asserts! (is-valid-risk-factor weather) ERR-INVALID-RISK-SCORE)
      (asserts! (is-valid-risk-factor cargo) ERR-INVALID-RISK-SCORE)
      (asserts! (is-valid-length assessment-notes u200) ERR-EMPTY-STRING)
      
      (map-set risk-assessments
        { vessel-id: id, assessment-id: assessment-id }
        {
          assessor: tx-sender,
          factors: {
            age-factor: age,
            maintenance-factor: maintenance,
            route-factor: route,
            crew-factor: crew,
            weather-factor: weather,
            cargo-factor: cargo
          },
          total-score: total-score,
          assessed-at: block-height,
          expires-at: (+ block-height u8640),
          notes: assessment-notes
        }
      )
      
      (map-set vessels
        { vessel-id: id }
        (merge vessel { risk-score: total-score })
      )
      
      (var-set next-assessment-id (+ assessment-id u1))
      (ok total-score)
    )
  )
)

;; Calculates insurance premium based on risk and value
(define-private (calculate-premium (risk uint) (value uint))
  (let ((multiplier (+ u100 (* risk risk-multiplier))))
    (/ (* value multiplier) u10000)
  )
)

;; Purchases insurance coverage for vessel
(define-public (purchase-insurance 
  (id (string-ascii 20))
  (value uint)
  (duration uint))
  
  (let (
    (vessel (unwrap! (map-get? vessels { vessel-id: id }) ERR-VESSEL-NOT-FOUND))
    (premium (calculate-premium (get risk-score vessel) value))
  )
    (begin
      (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
      (asserts! (is-eq tx-sender (get owner vessel)) ERR-UNAUTHORIZED)
      (asserts! (> value u0) ERR-INVALID-VALUE)
      (asserts! (and (>= duration u30) (<= duration u365)) ERR-INVALID-COVERAGE-PERIOD)
      (ok (map-set vessels
        { vessel-id: id }
        (merge vessel {
          premium-amount: premium,
          policy-expires-at: (+ block-height (* duration u144))
        })
      ))
    )
  )
)

;; Submits insurance claim for incident
(define-public (file-claim
  (id (string-ascii 20))
  (amount uint)
  (incident-type (string-ascii 30))
  (incident-date uint)
  (description (string-ascii 300)))
  
  (let (
    (vessel (unwrap! (map-get? vessels { vessel-id: id }) ERR-VESSEL-NOT-FOUND))
    (claim-id (var-get next-claim-id))
  )
    (begin
      (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
      (asserts! (is-valid-length incident-type u30) ERR-EMPTY-STRING)
      (asserts! (is-valid-length description u300) ERR-EMPTY-STRING)
      (asserts! (is-eq tx-sender (get owner vessel)) ERR-UNAUTHORIZED)
      (asserts! (> (get policy-expires-at vessel) block-height) ERR-INSURANCE-EXPIRED)
      (asserts! (<= amount max-claim-amount) ERR-CLAIM-AMOUNT-EXCESSIVE)
      (asserts! (<= incident-date block-height) ERR-INVALID-INCIDENT-DATE)
      
      (map-set claims
        { claim-id: claim-id }
        {
          vessel-id: id,
          claimant: tx-sender,
          amount-requested: amount,
          incident-type: incident-type,
          incident-date: incident-date,
          filed-at: block-height,
          description: description,
          status: "pending",
          amount-approved: u0,
          processor: none,
          processed-at: none
        }
      )
      
      (var-set next-claim-id (+ claim-id u1))
      (ok claim-id)
    )
  )
)

;; Processes submitted insurance claim
(define-public (process-claim 
  (claim-id uint)
  (approve bool)
  (approved-amount uint))
  
  (let ((claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND)))
    (begin
      (asserts! (is-authorized tx-sender role-admin) ERR-UNAUTHORIZED)
      (asserts! (is-valid-claim-id claim-id) ERR-INVALID-PARAMETER)
      (asserts! (is-eq (get status claim) "pending") ERR-CLAIM-PROCESSED)
      
      (ok (map-set claims
        { claim-id: claim-id }
        (merge claim {
          status: (if approve "approved" "rejected"),
          amount-approved: (if approve approved-amount u0),
          processor: (some tx-sender),
          processed-at: (some block-height)
        })
      ))
    )
  )
)

;; Conducts compliance inspection
(define-public (inspect-vessel
  (id (string-ascii 20))
  (inspection-type (string-ascii 30))
  (score uint)
  (deficiencies (list 10 (string-ascii 100)))
  (actions (list 10 (string-ascii 100))))
  
  (let (
    (vessel (unwrap! (map-get? vessels { vessel-id: id }) ERR-VESSEL-NOT-FOUND))
    (record-id (var-get next-record-id))
  )
    (begin
      (asserts! (is-authorized tx-sender role-inspector) ERR-UNAUTHORIZED)
      (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
      (asserts! (is-valid-length inspection-type u30) ERR-EMPTY-STRING)
      (asserts! (is-valid-compliance-score score) ERR-INVALID-COMPLIANCE-SCORE)
      (asserts! (is-valid-string-list deficiencies) ERR-INVALID-LIST-ITEM)
      (asserts! (is-valid-string-list actions) ERR-INVALID-LIST-ITEM)
      
      (map-set compliance-records
        { vessel-id: id, record-id: record-id }
        {
          inspector: tx-sender,
          inspection-type: inspection-type,
          inspected-at: block-height,
          score: score,
          deficiencies: deficiencies,
          corrective-actions: actions,
          next-inspection-due: (+ block-height u4320),
          certificate-issued: (>= score u80)
        }
      )
      
      (map-set vessels
        { vessel-id: id }
        (merge vessel {
          last-inspection: block-height,
          is-compliant: (>= score u80)
        })
      )
      
      (var-set next-record-id (+ record-id u1))
      (ok record-id)
    )
  )
)

;; Retrieves vessel information
(define-read-only (get-vessel (id (string-ascii 20)))
  (begin
    (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
    (ok (map-get? vessels { vessel-id: id }))
  )
)

;; Retrieves risk assessment details
(define-read-only (get-assessment (id (string-ascii 20)) (assessment-id uint))
  (begin
    (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
    (ok (map-get? risk-assessments { vessel-id: id, assessment-id: assessment-id }))
  )
)

;; Retrieves claim information
(define-read-only (get-claim (claim-id uint))
  (ok (map-get? claims { claim-id: claim-id }))
)

;; Retrieves compliance record
(define-read-only (get-compliance-record (id (string-ascii 20)) (record-id uint))
  (begin
    (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
    (ok (map-get? compliance-records { vessel-id: id, record-id: record-id }))
  )
)

;; Retrieves user role information
(define-read-only (get-user-role (user principal))
  (ok (map-get? user-roles { user: user }))
)

;; Determines vessel risk classification
(define-read-only (get-risk-class (id (string-ascii 20)))
  (begin
    (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
    (ok (match (map-get? vessels { vessel-id: id })
      vessel 
      (let ((score (get risk-score vessel)))
        (if (>= score high-risk-threshold)
          "HIGH-RISK"
          (if (>= score medium-risk-threshold)
            "MEDIUM-RISK"
            "LOW-RISK"
          )
        )
      )
      "UNKNOWN"
    ))
  )
)

;; Verifies complete compliance status
(define-read-only (is-fully-compliant (id (string-ascii 20)))
  (begin
    (asserts! (is-valid-vessel-id id) ERR-INVALID-PARAMETER)
    (ok (match (map-get? vessels { vessel-id: id })
      vessel 
      (and 
        (get is-compliant vessel)
        (> (get policy-expires-at vessel) block-height)
      )
      false
    ))
  )
)

;; Initialize owner role
(map-set user-roles
  { user: contract-owner }
  {
    role: role-admin,
    active: true,
    granted-by: contract-owner,
    granted-at: block-height
  }
)