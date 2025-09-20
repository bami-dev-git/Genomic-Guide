;; Genetic Counseling Automation Smart Contract
;; A comprehensive system for managing genetic counseling services

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INSUFFICIENT_FUNDS (err u402))
(define-constant ERR_INVALID_STATUS (err u403))
(define-constant ERR_TIME_CONFLICT (err u405))
(define-constant ERR_CAPACITY_EXCEEDED (err u406))

;; Risk levels for genetic conditions
(define-constant RISK_LOW u1)
(define-constant RISK_MODERATE u2)
(define-constant RISK_HIGH u3)
(define-constant RISK_VERY_HIGH u4)

;; Session status constants
(define-constant STATUS_SCHEDULED u1)
(define-constant STATUS_COMPLETED u2)
(define-constant STATUS_CANCELLED u3)
(define-constant STATUS_IN_PROGRESS u4)

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var next-patient-id uint u1)
(define-data-var next-counselor-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var base-session-fee uint u1000000) ;; 1 STX in microSTX

;; Patient data structure
(define-map patients
    uint
    {
        principal: principal,
        name: (string-ascii 100),
        age: uint,
        email: (string-ascii 100),
        phone: (string-ascii 20),
        medical-history: (string-utf8 1000),
        family-history: (string-utf8 1000),
        genetic-markers: (list 20 (string-ascii 50)),
        risk-assessment: uint,
        created-at: uint,
        last-updated: uint,
        active: bool
    }
)

;; Genetic counselor data structure
(define-map counselors
    uint
    {
        principal: principal,
        name: (string-ascii 100),
        license-number: (string-ascii 50),
        specializations: (list 10 (string-ascii 100)),
        years-experience: uint,
        rating: uint, ;; Out of 100
        total-sessions: uint,
        available-slots: uint,
        hourly-rate: uint,
        active: bool,
        verified: bool
    }
)

;; Counseling session data structure
(define-map sessions
    uint
    {
        patient-id: uint,
        counselor-id: uint,
        session-type: (string-ascii 50),
        scheduled-time: uint,
        duration: uint, ;; in minutes
        status: uint,
        fee: uint,
        genetic-data-analyzed: (list 10 (string-ascii 100)),
        recommendations: (string-utf8 2000),
        follow-up-required: bool,
        follow-up-date: (optional uint),
        notes: (string-utf8 1500),
        created-at: uint
    }
)

;; Genetic condition risk assessments
(define-map genetic-risks
    {patient-id: uint, condition: (string-ascii 100)}
    {
        risk-level: uint,
        probability: uint, ;; percentage
        genetic-markers: (list 10 (string-ascii 50)),
        environmental-factors: (list 5 (string-ascii 100)),
        recommendations: (string-utf8 1000),
        last-assessed: uint
    }
)

;; Payment tracking
(define-map session-payments
    uint ;; session-id
    {
        patient: principal,
        counselor: principal,
        amount: uint,
        paid-at: uint,
        refunded: bool
    }
)

;; Counselor availability slots
(define-map availability-slots
    {counselor-id: uint, date: uint, hour: uint}
    {
        available: bool,
        session-id: (optional uint),
        reserved-until: (optional uint)
    }
)

;; Authorization management
(define-map authorized-admins principal bool)

;; Patient ID lookup by principal
(define-map patient-lookup principal uint)

;; Counselor ID lookup by principal
(define-map counselor-lookup principal uint)

;; Initialize contract admin
(map-set authorized-admins CONTRACT_OWNER true)

;; Helper Functions

;; Check if caller is admin
(define-private (is-admin (caller principal))
    (default-to false (map-get? authorized-admins caller))
)

;; Check if contract is active
(define-private (is-contract-active)
    (var-get contract-active)
)

;; Get current block height as timestamp
(define-private (get-current-time)
    stacks-block-height
)

;; Validate risk level
(define-private (is-valid-risk-level (risk uint))
    (and (>= risk RISK_LOW) (<= risk RISK_VERY_HIGH))
)

;; Validate session status
(define-private (is-valid-status (status uint))
    (and (>= status STATUS_SCHEDULED) (<= status STATUS_IN_PROGRESS))
)

;; Validate string inputs
(define-private (is-valid-string (input (string-ascii 100)))
    (and (> (len input) u0) (<= (len input) u100))
)

(define-private (is-valid-utf8-string (input (string-utf8 1000)))
    (<= (len input) u1000)
)

(define-private (is-valid-short-string (input (string-ascii 50)))
    (and (> (len input) u0) (<= (len input) u50))
)

(define-private (is-valid-phone (input (string-ascii 20)))
    (and (> (len input) u0) (<= (len input) u20))
)

(define-private (is-valid-email (input (string-ascii 100)))
    (and (> (len input) u0) (<= (len input) u100))
)

;; Validate genetic markers list
(define-private (is-valid-genetic-markers (markers (list 20 (string-ascii 50))))
    (<= (len markers) u20)
)

;; Validate specializations list
(define-private (is-valid-specializations (specs (list 10 (string-ascii 100))))
    (<= (len specs) u10)
)

;; Validate environmental factors list
(define-private (is-valid-env-factors (factors (list 5 (string-ascii 100))))
    (<= (len factors) u5)
)

;; Validate genetic data analyzed list
(define-private (is-valid-genetic-data (data (list 10 (string-ascii 100))))
    (<= (len data) u10)
)

;; Calculate automated risk assessment based on genetic markers and family history
(define-private (calculate-risk-score (markers (list 20 (string-ascii 50))) (family-history (string-utf8 1000)))
    (let ((marker-count (len markers))
          (history-weight (if (> (len family-history) u100) u2 u1)))
        (if (>= marker-count u10)
            RISK_VERY_HIGH
            (if (>= marker-count u5)
                RISK_HIGH
                (if (>= marker-count u2)
                    RISK_MODERATE
                    RISK_LOW))))
)

;; Administrative Functions

;; Add admin
(define-public (add-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-contract-active) ERR_INVALID_STATUS)
        ;; Validate that the new admin principal is not the zero principal
        (asserts! (not (is-eq new-admin 'SP000000000000000000002Q6VF78)) ERR_INVALID_INPUT)
        (ok (map-set authorized-admins new-admin true))
    )
)

;; Remove admin
(define-public (remove-admin (admin-to-remove principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq admin-to-remove CONTRACT_OWNER)) ERR_UNAUTHORIZED)
        (ok (map-delete authorized-admins admin-to-remove))
    )
)

;; Toggle contract active status
(define-public (toggle-contract-status)
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (ok (var-set contract-active (not (var-get contract-active))))
    )
)

;; Patient Management Functions

;; Register new patient
(define-public (register-patient 
    (name (string-ascii 100))
    (age uint)
    (email (string-ascii 100))
    (phone (string-ascii 20))
    (medical-history (string-utf8 1000))
    (family-history (string-utf8 1000))
    (genetic-markers (list 20 (string-ascii 50))))
    (let ((patient-id (var-get next-patient-id))
          (current-time (get-current-time)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (and (> age u0) (< age u150)) ERR_INVALID_INPUT)
            (asserts! (is-valid-string name) ERR_INVALID_INPUT)
            (asserts! (is-valid-email email) ERR_INVALID_INPUT)
            (asserts! (is-valid-phone phone) ERR_INVALID_INPUT)
            (asserts! (is-valid-utf8-string medical-history) ERR_INVALID_INPUT)
            (asserts! (is-valid-utf8-string family-history) ERR_INVALID_INPUT)
            (asserts! (is-valid-genetic-markers genetic-markers) ERR_INVALID_INPUT)
            (asserts! (is-none (map-get? patient-lookup tx-sender)) ERR_ALREADY_EXISTS)
            
            (let ((validated-risk-score (calculate-risk-score genetic-markers family-history)))
                (begin
                    (map-set patients patient-id
                        {
                            principal: tx-sender,
                            name: name,
                            age: age,
                            email: email,
                            phone: phone,
                            medical-history: medical-history,
                            family-history: family-history,
                            genetic-markers: genetic-markers,
                            risk-assessment: validated-risk-score,
                            created-at: current-time,
                            last-updated: current-time,
                            active: true
                        })
                    
                    (map-set patient-lookup tx-sender patient-id)
                    (var-set next-patient-id (+ patient-id u1))
                    (ok patient-id)
                ))
        ))
)

;; Update patient information
(define-public (update-patient-info
    (medical-history (string-utf8 1000))
    (family-history (string-utf8 1000))
    (genetic-markers (list 20 (string-ascii 50))))
    (let ((patient-id (unwrap! (map-get? patient-lookup tx-sender) ERR_NOT_FOUND))
          (patient-data (unwrap! (map-get? patients patient-id) ERR_NOT_FOUND)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (get active patient-data) ERR_INVALID_STATUS)
            (asserts! (is-valid-utf8-string medical-history) ERR_INVALID_INPUT)
            (asserts! (is-valid-utf8-string family-history) ERR_INVALID_INPUT)
            (asserts! (is-valid-genetic-markers genetic-markers) ERR_INVALID_INPUT)
            
            (let ((validated-risk-score (calculate-risk-score genetic-markers family-history)))
                (begin
                    (map-set patients patient-id
                        (merge patient-data
                            {
                                medical-history: medical-history,
                                family-history: family-history,
                                genetic-markers: genetic-markers,
                                risk-assessment: validated-risk-score,
                                last-updated: (get-current-time)
                            }))
                    (ok true)
                ))
        ))
)

;; Counselor Management Functions

;; Register new counselor
(define-public (register-counselor
    (name (string-ascii 100))
    (license-number (string-ascii 50))
    (specializations (list 10 (string-ascii 100)))
    (years-experience uint)
    (hourly-rate uint))
    (let ((counselor-id (var-get next-counselor-id)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (is-valid-string name) ERR_INVALID_INPUT)
            (asserts! (is-valid-short-string license-number) ERR_INVALID_INPUT)
            (asserts! (is-valid-specializations specializations) ERR_INVALID_INPUT)
            (asserts! (<= years-experience u50) ERR_INVALID_INPUT) ;; Max 50 years experience
            (asserts! (and (> hourly-rate u0) (<= hourly-rate u10000000)) ERR_INVALID_INPUT) ;; Max 10 STX per hour
            (asserts! (is-none (map-get? counselor-lookup tx-sender)) ERR_ALREADY_EXISTS)
            
            (map-set counselors counselor-id
                {
                    principal: tx-sender,
                    name: name,
                    license-number: license-number,
                    specializations: specializations,
                    years-experience: years-experience,
                    rating: u75, ;; Default rating
                    total-sessions: u0,
                    available-slots: u40, ;; Default weekly slots
                    hourly-rate: hourly-rate,
                    active: true,
                    verified: false
                })
            
            (map-set counselor-lookup tx-sender counselor-id)
            (var-set next-counselor-id (+ counselor-id u1))
            (ok counselor-id)
        ))
)

;; Verify counselor (admin only)
(define-public (verify-counselor (counselor-id uint))
    (let ((counselor-data (unwrap! (map-get? counselors counselor-id) ERR_NOT_FOUND)))
        (begin
            (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (> counselor-id u0) ERR_INVALID_INPUT) ;; Validate counselor ID
            
            (map-set counselors counselor-id
                (merge counselor-data { verified: true }))
            (ok true)
        ))
)

;; Update counselor availability
(define-public (update-availability (new-slots uint))
    (let ((counselor-id (unwrap! (map-get? counselor-lookup tx-sender) ERR_NOT_FOUND))
          (counselor-data (unwrap! (map-get? counselors counselor-id) ERR_NOT_FOUND)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (get active counselor-data) ERR_INVALID_STATUS)
            (asserts! (<= new-slots u168) ERR_INVALID_INPUT) ;; Max 168 hours per week
            
            (map-set counselors counselor-id
                (merge counselor-data { available-slots: new-slots }))
            (ok true)
        ))
)

;; Session Management Functions

;; Schedule counseling session
(define-public (schedule-session
    (counselor-id uint)
    (session-type (string-ascii 50))
    (scheduled-time uint)
    (duration uint))
    (let ((session-id (var-get next-session-id))
          (patient-id (unwrap! (map-get? patient-lookup tx-sender) ERR_NOT_FOUND))
          (counselor-data (unwrap! (map-get? counselors counselor-id) ERR_NOT_FOUND)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (get verified counselor-data) ERR_UNAUTHORIZED)
            (asserts! (get active counselor-data) ERR_INVALID_STATUS)
            (asserts! (is-valid-short-string session-type) ERR_INVALID_INPUT)
            (asserts! (and (> duration u0) (<= duration u480)) ERR_INVALID_INPUT) ;; Max 8 hours
            (asserts! (>= scheduled-time (get-current-time)) ERR_INVALID_INPUT)
            
            (let ((validated-fee (* (get hourly-rate counselor-data) duration)))
                (begin
                    ;; Check payment
                    (try! (stx-transfer? validated-fee tx-sender (as-contract tx-sender)))
                    
                    (map-set sessions session-id
                        {
                            patient-id: patient-id,
                            counselor-id: counselor-id,
                            session-type: session-type,
                            scheduled-time: scheduled-time,
                            duration: duration,
                            status: STATUS_SCHEDULED,
                            fee: validated-fee,
                            genetic-data-analyzed: (list),
                            recommendations: u"",
                            follow-up-required: false,
                            follow-up-date: none,
                            notes: u"",
                            created-at: (get-current-time)
                        })
                    
                    (map-set session-payments session-id
                        {
                            patient: tx-sender,
                            counselor: (get principal counselor-data),
                            amount: validated-fee,
                            paid-at: (get-current-time),
                            refunded: false
                        })
                    
                    (var-set next-session-id (+ session-id u1))
                    (ok session-id)
                ))
        ))
)

;; Complete session and add recommendations (counselor only)
(define-public (complete-session
    (session-id uint)
    (genetic-data-analyzed (list 10 (string-ascii 100)))
    (recommendations (string-utf8 2000))
    (follow-up-required bool)
    (follow-up-date (optional uint))
    (notes (string-utf8 1500)))
    (let ((session-data (unwrap! (map-get? sessions session-id) ERR_NOT_FOUND))
          (counselor-id (unwrap! (map-get? counselor-lookup tx-sender) ERR_NOT_FOUND)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (is-eq (get counselor-id session-data) counselor-id) ERR_UNAUTHORIZED)
            (asserts! (is-eq (get status session-data) STATUS_IN_PROGRESS) ERR_INVALID_STATUS)
            (asserts! (is-valid-genetic-data genetic-data-analyzed) ERR_INVALID_INPUT)
            (asserts! (<= (len recommendations) u2000) ERR_INVALID_INPUT)
            (asserts! (<= (len notes) u1500) ERR_INVALID_INPUT)
            
            (map-set sessions session-id
                (merge session-data
                    {
                        status: STATUS_COMPLETED,
                        genetic-data-analyzed: genetic-data-analyzed,
                        recommendations: recommendations,
                        follow-up-required: follow-up-required,
                        follow-up-date: follow-up-date,
                        notes: notes
                    }))
            
            ;; Transfer payment to counselor
            (let ((payment-data (unwrap! (map-get? session-payments session-id) ERR_NOT_FOUND)))
                (try! (as-contract (stx-transfer? (get amount payment-data) tx-sender (get counselor payment-data)))))
            
            ;; Update counselor statistics
            (let ((counselor-data (unwrap! (map-get? counselors counselor-id) ERR_NOT_FOUND)))
                (map-set counselors counselor-id
                    (merge counselor-data
                        { total-sessions: (+ (get total-sessions counselor-data) u1) })))
            
            (ok true)
        ))
)

;; Start session (counselor only)
(define-public (start-session (session-id uint))
    (let ((session-data (unwrap! (map-get? sessions session-id) ERR_NOT_FOUND))
          (counselor-id (unwrap! (map-get? counselor-lookup tx-sender) ERR_NOT_FOUND)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (is-eq (get counselor-id session-data) counselor-id) ERR_UNAUTHORIZED)
            (asserts! (is-eq (get status session-data) STATUS_SCHEDULED) ERR_INVALID_STATUS)
            
            (map-set sessions session-id
                (merge session-data { status: STATUS_IN_PROGRESS }))
            (ok true)
        ))
)

;; Cancel session
(define-public (cancel-session (session-id uint))
    (let ((session-data (unwrap! (map-get? sessions session-id) ERR_NOT_FOUND))
          (patient-id (map-get? patient-lookup tx-sender))
          (counselor-id (map-get? counselor-lookup tx-sender)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (is-eq (get status session-data) STATUS_SCHEDULED) ERR_INVALID_STATUS)
            
            ;; Check if caller is patient or counselor
            (asserts! (or 
                (is-eq (some (get patient-id session-data)) patient-id)
                (is-eq (some (get counselor-id session-data)) counselor-id))
                ERR_UNAUTHORIZED)
            
            (map-set sessions session-id
                (merge session-data { status: STATUS_CANCELLED }))
            
            ;; Refund patient
            (let ((payment-data (unwrap! (map-get? session-payments session-id) ERR_NOT_FOUND)))
                (begin
                    (try! (as-contract (stx-transfer? (get amount payment-data) tx-sender (get patient payment-data))))
                    (map-set session-payments session-id
                        (merge payment-data { refunded: true }))))
            
            (ok true)
        ))
)

;; Genetic Risk Assessment Functions

;; Add genetic risk assessment
(define-public (add-genetic-risk
    (patient-id uint)
    (condition (string-ascii 100))
    (risk-level uint)
    (probability uint)
    (genetic-markers (list 10 (string-ascii 50)))
    (environmental-factors (list 5 (string-ascii 100)))
    (recommendations (string-utf8 1000)))
    (let ((counselor-id (unwrap! (map-get? counselor-lookup tx-sender) ERR_NOT_FOUND)))
        (begin
            (asserts! (is-contract-active) ERR_INVALID_STATUS)
            (asserts! (> patient-id u0) ERR_INVALID_INPUT)
            (asserts! (is-valid-string condition) ERR_INVALID_INPUT)
            (asserts! (is-valid-risk-level risk-level) ERR_INVALID_INPUT)
            (asserts! (<= probability u100) ERR_INVALID_INPUT)
            (asserts! (is-valid-genetic-markers genetic-markers) ERR_INVALID_INPUT)
            (asserts! (is-valid-env-factors environmental-factors) ERR_INVALID_INPUT)
            (asserts! (is-valid-utf8-string recommendations) ERR_INVALID_INPUT)
            (asserts! (is-some (map-get? patients patient-id)) ERR_NOT_FOUND)
            
            (map-set genetic-risks
                { patient-id: patient-id, condition: condition }
                {
                    risk-level: risk-level,
                    probability: probability,
                    genetic-markers: genetic-markers,
                    environmental-factors: environmental-factors,
                    recommendations: recommendations,
                    last-assessed: (get-current-time)
                })
            (ok true)
        ))
)

;; Read-only Functions

;; Get patient information
(define-read-only (get-patient (patient-id uint))
    (map-get? patients patient-id)
)

;; Get patient by principal
(define-read-only (get-patient-by-principal (patient-principal principal))
    (match (map-get? patient-lookup patient-principal)
        patient-id (map-get? patients patient-id)
        none
    )
)

;; Get counselor information
(define-read-only (get-counselor (counselor-id uint))
    (map-get? counselors counselor-id)
)

;; Get session information
(define-read-only (get-session (session-id uint))
    (map-get? sessions session-id)
)

;; Get genetic risk assessment
(define-read-only (get-genetic-risk (patient-id uint) (condition (string-ascii 100)))
    (map-get? genetic-risks { patient-id: patient-id, condition: condition })
)

;; Get session payment information
(define-read-only (get-session-payment (session-id uint))
    (map-get? session-payments session-id)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-patients: (- (var-get next-patient-id) u1),
        total-counselors: (- (var-get next-counselor-id) u1),
        total-sessions: (- (var-get next-session-id) u1),
        contract-active: (var-get contract-active),
        base-session-fee: (var-get base-session-fee)
    }
)

;; Check if principal is admin
(define-read-only (is-authorized-admin (admin principal))
    (default-to false (map-get? authorized-admins admin))
)

;; Get current contract owner
(define-read-only (get-contract-owner)
    CONTRACT_OWNER
)

;; Automated recommendation system based on risk assessment
(define-read-only (get-automated-recommendations (patient-id uint))
    (match (map-get? patients patient-id)
        patient-data
        (let ((risk-level (get risk-assessment patient-data)))
            (if (is-eq risk-level RISK_VERY_HIGH)
                "Immediate genetic counseling recommended. Consider prophylactic measures and frequent monitoring."
                (if (is-eq risk-level RISK_HIGH)
                    "Genetic counseling strongly recommended. Regular screening and lifestyle modifications advised."
                    (if (is-eq risk-level RISK_MODERATE)
                        "Consider genetic counseling. Maintain regular health checkups and healthy lifestyle."
                        "Low genetic risk. Continue routine healthcare and maintain healthy lifestyle."))))
        "Patient not found")
)

;; Emergency Functions

;; Emergency pause (admin only)
(define-public (emergency-pause)
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (var-set contract-active false)
        (ok true)
    )
)

;; Update base session fee (admin only)
(define-public (update-base-session-fee (new-fee uint))
    (begin
        (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> new-fee u0) ERR_INVALID_INPUT)
        (var-set base-session-fee new-fee)
        (ok true)
    )
)