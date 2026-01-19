;; title: CareTrace
;; version: 1.0.0
;; summary: Medical Device Certification NFT & Recall Management System
;; description: Tokenizes medical device certification data as NFTs, enabling rapid,
;;              auditable recall management via smart contracts on the Stacks blockchain.

;; ============================
;; TRAITS
;; ============================

;; ============================
;; TOKEN DEFINITIONS
;; ============================

;; Define the NFT for medical device certifications
(define-non-fungible-token device-certification uint)

;; ============================
;; CONSTANTS
;; ============================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DEVICE-NOT-FOUND (err u101))
(define-constant ERR-DEVICE-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-ALREADY-RECALLED (err u104))
(define-constant ERR-NOT-RECALLED (err u105))
(define-constant ERR-INVALID-INPUT (err u106))
(define-constant ERR-TRANSFER-FAILED (err u107))

;; Device status codes
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-RECALLED u2)
(define-constant STATUS-SUSPENDED u3)
(define-constant STATUS-EXPIRED u4)

;; Recall severity levels
(define-constant RECALL-CLASS-I u1)    ;; Most severe - reasonable probability of serious health consequences
(define-constant RECALL-CLASS-II u2)   ;; May cause temporary health problems
(define-constant RECALL-CLASS-III u3)  ;; Not likely to cause adverse health consequences

;; ============================
;; DATA VARIABLES
;; ============================

;; Contract owner/admin
(define-data-var contract-owner principal tx-sender)

;; Token ID counter
(define-data-var next-device-id uint u1)

;; Total devices registered
(define-data-var total-devices uint u0)

;; Total active recalls
(define-data-var active-recalls uint u0)

;; ============================
;; DATA MAPS
;; ============================

;; Main device certification data
(define-map device-certifications
    uint  ;; device-id (NFT token ID)
    {
        manufacturer: principal,
        device-name: (string-ascii 100),
        model-number: (string-ascii 50),
        serial-number: (string-ascii 50),
        certification-date: uint,
        expiration-date: uint,
        certification-body: (string-ascii 100),
        device-class: uint,
        status: uint,
        metadata-hash: (buff 32)  ;; IPFS hash or other off-chain data reference
    }
)

;; Recall information
(define-map recalls
    uint  ;; device-id
    {
        recall-date: uint,
        recall-class: uint,
        reason: (string-ascii 200),
        initiated-by: principal,
        affected-units: uint,
        resolution-status: bool
    }
)

;; Audit trail for each device
(define-map audit-logs
    { device-id: uint, log-index: uint }
    {
        timestamp: uint,
        action: (string-ascii 50),
        actor: principal,
        details: (string-ascii 200)
    }
)

;; Counter for audit logs per device
(define-map audit-log-counts uint uint)

;; Authorized certifiers who can issue certifications
(define-map authorized-certifiers principal bool)

;; Manufacturer registry
(define-map registered-manufacturers principal bool)

;; ============================
;; PRIVATE FUNCTIONS
;; ============================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is authorized certifier
(define-private (is-authorized-certifier (certifier principal))
    (default-to false (map-get? authorized-certifiers certifier))
)

;; Check if caller is registered manufacturer
(define-private (is-registered-manufacturer (manufacturer principal))
    (default-to false (map-get? registered-manufacturers manufacturer))
)

;; Add audit log entry
(define-private (add-audit-log (device-id uint) (action (string-ascii 50)) (details (string-ascii 200)))
    (let
        (
            (current-count (default-to u0 (map-get? audit-log-counts device-id)))
            (new-count (+ current-count u1))
        )
        (map-set audit-logs
            { device-id: device-id, log-index: new-count }
            {
                timestamp: stacks-block-height,
                action: action,
                actor: tx-sender,
                details: details
            }
        )
        (map-set audit-log-counts device-id new-count)
        new-count
    )
)

;; ============================
;; PUBLIC FUNCTIONS
;; ============================

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; Register a manufacturer
(define-public (register-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set registered-manufacturers manufacturer true)
        (ok true)
    )
)

;; Remove a manufacturer
(define-public (remove-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-delete registered-manufacturers manufacturer)
        (ok true)
    )
)

;; Authorize a certifier
(define-public (authorize-certifier (certifier principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set authorized-certifiers certifier true)
        (ok true)
    )
)

;; Revoke certifier authorization
(define-public (revoke-certifier (certifier principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-delete authorized-certifiers certifier)
        (ok true)
    )
)

;; Mint a new device certification NFT
(define-public (mint-device-certification
    (device-name (string-ascii 100))
    (model-number (string-ascii 50))
    (serial-number (string-ascii 50))
    (expiration-date uint)
    (certification-body (string-ascii 100))
    (device-class uint)
    (metadata-hash (buff 32))
)
    (let
        (
            (device-id (var-get next-device-id))
            (manufacturer tx-sender)
        )
        ;; Verify caller is registered manufacturer or authorized certifier
        (asserts! (or (is-registered-manufacturer tx-sender) (is-authorized-certifier tx-sender) (is-contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Validate device class (1-3 for medical devices)
        (asserts! (and (>= device-class u1) (<= device-class u3)) ERR-INVALID-INPUT)

        ;; Mint the NFT
        (try! (nft-mint? device-certification device-id manufacturer))

        ;; Store certification data
        (map-set device-certifications device-id
            {
                manufacturer: manufacturer,
                device-name: device-name,
                model-number: model-number,
                serial-number: serial-number,
                certification-date: stacks-block-height,
                expiration-date: expiration-date,
                certification-body: certification-body,
                device-class: device-class,
                status: STATUS-ACTIVE,
                metadata-hash: metadata-hash
            }
        )

        ;; Update counters
        (var-set next-device-id (+ device-id u1))
        (var-set total-devices (+ (var-get total-devices) u1))

        ;; Add audit log
        (add-audit-log device-id "CERTIFICATION_ISSUED" "New device certification minted")

        (ok device-id)
    )
)

;; Transfer device certification NFT
(define-public (transfer-certification (device-id uint) (recipient principal))
    (let
        (
            (current-owner (unwrap! (nft-get-owner? device-certification device-id) ERR-DEVICE-NOT-FOUND))
        )
        ;; Verify caller is current owner
        (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)

        ;; Transfer the NFT
        (try! (nft-transfer? device-certification device-id current-owner recipient))

        ;; Update manufacturer in certification data
        (match (map-get? device-certifications device-id)
            cert-data (begin
                (map-set device-certifications device-id
                    (merge cert-data { manufacturer: recipient })
                )
                (add-audit-log device-id "OWNERSHIP_TRANSFERRED" "Device certification transferred to new owner")
                (ok true)
            )
            ERR-DEVICE-NOT-FOUND
        )
    )
)

;; Initiate a recall
(define-public (initiate-recall
    (device-id uint)
    (recall-class uint)
    (reason (string-ascii 200))
    (affected-units uint)
)
    (let
        (
            (cert-data (unwrap! (map-get? device-certifications device-id) ERR-DEVICE-NOT-FOUND))
        )
        ;; Only manufacturer, authorized certifier, or contract owner can initiate recall
        (asserts! (or
            (is-eq tx-sender (get manufacturer cert-data))
            (is-authorized-certifier tx-sender)
            (is-contract-owner)
        ) ERR-NOT-AUTHORIZED)

        ;; Validate recall class
        (asserts! (and (>= recall-class RECALL-CLASS-I) (<= recall-class RECALL-CLASS-III)) ERR-INVALID-INPUT)

        ;; Check device is not already recalled
        (asserts! (not (is-eq (get status cert-data) STATUS-RECALLED)) ERR-ALREADY-RECALLED)

        ;; Update device status
        (map-set device-certifications device-id
            (merge cert-data { status: STATUS-RECALLED })
        )

        ;; Create recall record
        (map-set recalls device-id
            {
                recall-date: stacks-block-height,
                recall-class: recall-class,
                reason: reason,
                initiated-by: tx-sender,
                affected-units: affected-units,
                resolution-status: false
            }
        )

        ;; Update active recalls counter
        (var-set active-recalls (+ (var-get active-recalls) u1))

        ;; Add audit log
        (add-audit-log device-id "RECALL_INITIATED" reason)

        (ok true)
    )
)

;; Resolve a recall
(define-public (resolve-recall (device-id uint) (resolution-details (string-ascii 200)))
    (let
        (
            (cert-data (unwrap! (map-get? device-certifications device-id) ERR-DEVICE-NOT-FOUND))
            (recall-data (unwrap! (map-get? recalls device-id) ERR-NOT-RECALLED))
        )
        ;; Only recall initiator, manufacturer, or contract owner can resolve
        (asserts! (or
            (is-eq tx-sender (get initiated-by recall-data))
            (is-eq tx-sender (get manufacturer cert-data))
            (is-contract-owner)
        ) ERR-NOT-AUTHORIZED)

        ;; Verify device is in recalled status
        (asserts! (is-eq (get status cert-data) STATUS-RECALLED) ERR-NOT-RECALLED)

        ;; Update recall resolution status
        (map-set recalls device-id
            (merge recall-data { resolution-status: true })
        )

        ;; Update device status back to active
        (map-set device-certifications device-id
            (merge cert-data { status: STATUS-ACTIVE })
        )

        ;; Decrease active recalls counter
        (var-set active-recalls (- (var-get active-recalls) u1))

        ;; Add audit log
        (add-audit-log device-id "RECALL_RESOLVED" resolution-details)

        (ok true)
    )
)

;; Suspend a device certification
(define-public (suspend-certification (device-id uint) (reason (string-ascii 200)))
    (let
        (
            (cert-data (unwrap! (map-get? device-certifications device-id) ERR-DEVICE-NOT-FOUND))
        )
        ;; Only authorized certifier or contract owner can suspend
        (asserts! (or (is-authorized-certifier tx-sender) (is-contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Cannot suspend if already recalled
        (asserts! (not (is-eq (get status cert-data) STATUS-RECALLED)) ERR-ALREADY-RECALLED)

        ;; Update status to suspended
        (map-set device-certifications device-id
            (merge cert-data { status: STATUS-SUSPENDED })
        )

        ;; Add audit log
        (add-audit-log device-id "CERTIFICATION_SUSPENDED" reason)

        (ok true)
    )
)

;; Reinstate a suspended certification
(define-public (reinstate-certification (device-id uint) (reason (string-ascii 200)))
    (let
        (
            (cert-data (unwrap! (map-get? device-certifications device-id) ERR-DEVICE-NOT-FOUND))
        )
        ;; Only authorized certifier or contract owner can reinstate
        (asserts! (or (is-authorized-certifier tx-sender) (is-contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Can only reinstate suspended devices
        (asserts! (is-eq (get status cert-data) STATUS-SUSPENDED) ERR-INVALID-STATUS)

        ;; Update status to active
        (map-set device-certifications device-id
            (merge cert-data { status: STATUS-ACTIVE })
        )

        ;; Add audit log
        (add-audit-log device-id "CERTIFICATION_REINSTATED" reason)

        (ok true)
    )
)

;; Update certification expiration
(define-public (renew-certification (device-id uint) (new-expiration uint))
    (let
        (
            (cert-data (unwrap! (map-get? device-certifications device-id) ERR-DEVICE-NOT-FOUND))
        )
        ;; Only authorized certifier or contract owner can renew
        (asserts! (or (is-authorized-certifier tx-sender) (is-contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Update expiration date
        (map-set device-certifications device-id
            (merge cert-data { expiration-date: new-expiration })
        )

        ;; Add audit log
        (add-audit-log device-id "CERTIFICATION_RENEWED" "Certification expiration date updated")

        (ok true)
    )
)

;; Update metadata hash (for updating off-chain documentation)
(define-public (update-metadata (device-id uint) (new-metadata-hash (buff 32)))
    (let
        (
            (cert-data (unwrap! (map-get? device-certifications device-id) ERR-DEVICE-NOT-FOUND))
        )
        ;; Only manufacturer or contract owner can update metadata
        (asserts! (or (is-eq tx-sender (get manufacturer cert-data)) (is-contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Update metadata hash
        (map-set device-certifications device-id
            (merge cert-data { metadata-hash: new-metadata-hash })
        )

        ;; Add audit log
        (add-audit-log device-id "METADATA_UPDATED" "Device metadata reference updated")

        (ok true)
    )
)

;; ============================
;; READ-ONLY FUNCTIONS
;; ============================

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Get device certification details
(define-read-only (get-device-certification (device-id uint))
    (map-get? device-certifications device-id)
)

;; Get recall information
(define-read-only (get-recall-info (device-id uint))
    (map-get? recalls device-id)
)

;; Get device owner (NFT owner)
(define-read-only (get-device-owner (device-id uint))
    (nft-get-owner? device-certification device-id)
)

;; Check if device is recalled
(define-read-only (is-device-recalled (device-id uint))
    (match (map-get? device-certifications device-id)
        cert-data (is-eq (get status cert-data) STATUS-RECALLED)
        false
    )
)

;; Check if device certification is active
(define-read-only (is-certification-active (device-id uint))
    (match (map-get? device-certifications device-id)
        cert-data (is-eq (get status cert-data) STATUS-ACTIVE)
        false
    )
)

;; Get device status
(define-read-only (get-device-status (device-id uint))
    (match (map-get? device-certifications device-id)
        cert-data (some (get status cert-data))
        none
    )
)

;; Get total registered devices
(define-read-only (get-total-devices)
    (var-get total-devices)
)

;; Get total active recalls
(define-read-only (get-active-recalls-count)
    (var-get active-recalls)
)

;; Get next device ID
(define-read-only (get-next-device-id)
    (var-get next-device-id)
)

;; Check if principal is authorized certifier
(define-read-only (is-certifier (certifier principal))
    (is-authorized-certifier certifier)
)

;; Check if principal is registered manufacturer
(define-read-only (is-manufacturer (manufacturer principal))
    (is-registered-manufacturer manufacturer)
)

;; Get audit log entry
(define-read-only (get-audit-log (device-id uint) (log-index uint))
    (map-get? audit-logs { device-id: device-id, log-index: log-index })
)

;; Get audit log count for a device
(define-read-only (get-audit-log-count (device-id uint))
    (default-to u0 (map-get? audit-log-counts device-id))
)

;; Verify certification validity (not expired and active status)
(define-read-only (verify-certification (device-id uint))
    (match (map-get? device-certifications device-id)
        cert-data (ok {
            is-valid: (and
                (is-eq (get status cert-data) STATUS-ACTIVE)
                (> (get expiration-date cert-data) stacks-block-height)
            ),
            status: (get status cert-data),
            expiration-date: (get expiration-date cert-data),
            manufacturer: (get manufacturer cert-data)
        })
        ERR-DEVICE-NOT-FOUND
    )
)
