# Maritime Insurance & Compliance Smart Contract

## Overview

A decentralized smart contract system built on the Stacks blockchain for managing vessel registration, dynamic risk assessment, automated insurance policies, regulatory compliance monitoring, and claims management in the maritime shipping industry.

## Core Features

### Vessel Registry
- Comprehensive vessel registration with IMO numbers, flag states, and tonnage data
- Owner-based access control for vessel management
- Vessel status tracking and lifecycle management

### Risk Assessment
- Multi-factor risk scoring system with weighted components
- Six assessment categories: age, maintenance, route, crew, weather, and cargo
- Dynamic risk score calculation (1-100 scale)
- Time-limited assessments with expiration tracking

### Insurance Management
- Automated premium calculation based on vessel risk and insured value
- Flexible coverage periods (30-365 days)
- Policy expiration tracking
- Owner-initiated insurance purchases

### Claims Processing
- Incident-based claim submission with detailed descriptions
- Claims validation against active insurance policies
- Admin-controlled approval workflow
- Maximum claim amount protections

### Compliance Monitoring
- Inspector-conducted vessel inspections
- Deficiency tracking and corrective action management
- Compliance scoring system
- Certificate issuance for vessels meeting standards
- Scheduled re-inspection tracking

## Access Control

### Roles

**Admin (Role 1)**
- Full system administration capabilities
- Role management (grant/revoke permissions)
- Claims processing authorization
- System pause and contract disable functions

**Inspector (Role 2)**
- Risk assessment authorization
- Compliance inspection capabilities
- Cannot process claims or manage roles

**Operator (Role 3)**
- Basic operational access
- Limited to vessel owner functions

### Role Management Functions

```clarity
(grant-role (user principal) (role uint))
(revoke-role (user principal))
```

## Key Functions

### Vessel Management

**Register Vessel**
```clarity
(register-vessel 
  (id (string-ascii 20))
  (vessel-name (string-ascii 50))
  (vtype (string-ascii 20))
  (imo (string-ascii 15))
  (flag (string-ascii 3))
  (tonnage uint)
  (year uint))
```

**Set Vessel Status**
```clarity
(set-vessel-status (id (string-ascii 20)) (active bool))
```

### Risk Assessment

**Assess Risk**
```clarity
(assess-risk
  (id (string-ascii 20))
  (age uint)
  (maintenance uint)
  (route uint)
  (crew uint)
  (weather uint)
  (cargo uint)
  (assessment-notes (string-ascii 200)))
```

Risk factors range from 0-100 and are weighted as follows:
- Age: 15%
- Maintenance: 25%
- Route: 20%
- Crew: 15%
- Weather: 15%
- Cargo: 10%

### Insurance Operations

**Purchase Insurance**
```clarity
(purchase-insurance 
  (id (string-ascii 20))
  (value uint)
  (duration uint))
```

Premium calculation formula:
```
premium = (value * (100 + (risk-score * 10))) / 10000
```

**File Claim**
```clarity
(file-claim
  (id (string-ascii 20))
  (amount uint)
  (incident-type (string-ascii 30))
  (incident-date uint)
  (description (string-ascii 300)))
```

**Process Claim**
```clarity
(process-claim 
  (claim-id uint)
  (approve bool)
  (approved-amount uint))
```

### Compliance Operations

**Inspect Vessel**
```clarity
(inspect-vessel
  (id (string-ascii 20))
  (inspection-type (string-ascii 30))
  (score uint)
  (deficiencies (list 10 (string-ascii 100)))
  (actions (list 10 (string-ascii 100))))
```

Compliance scoring:
- Score 80 or above: Compliant with certificate issuance
- Below 80: Non-compliant, corrective actions required

## Read-Only Functions

### Data Retrieval

```clarity
(get-vessel (id (string-ascii 20)))
(get-assessment (id (string-ascii 20)) (assessment-id uint))
(get-claim (claim-id uint))
(get-compliance-record (id (string-ascii 20)) (record-id uint))
(get-user-role (user principal))
```

### Status Checks

```clarity
(get-risk-class (id (string-ascii 20)))
(is-fully-compliant (id (string-ascii 20)))
(has-role (user principal) (required-role uint))
(is-authorized (user principal) (required-role uint))
```

## Risk Classifications

- **HIGH-RISK**: Score 70 or above
- **MEDIUM-RISK**: Score 40-69
- **LOW-RISK**: Score 1-39

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | ERR-UNAUTHORIZED | Caller lacks required permissions |
| 101 | ERR-VESSEL-NOT-FOUND | Vessel ID does not exist |
| 102 | ERR-VESSEL-EXISTS | Vessel ID already registered |
| 103 | ERR-INVALID-RISK-SCORE | Risk factor outside valid range |
| 104 | ERR-CLAIM-NOT-FOUND | Claim ID does not exist |
| 105 | ERR-CLAIM-PROCESSED | Claim already processed |
| 106 | ERR-INSUFFICIENT-PREMIUM | Premium payment insufficient |
| 107 | ERR-INSURANCE-EXPIRED | Policy coverage has expired |
| 108 | ERR-INVALID-INSPECTION-DATE | Inspection date invalid |
| 109 | ERR-CERTIFICATE-EXPIRED | Compliance certificate expired |
| 110 | ERR-INVALID-CLASSIFICATION | Risk classification invalid |
| 111 | ERR-INVALID-ROLE | Role identifier out of range |
| 112 | ERR-CONTRACT-DISABLED | Contract permanently disabled |
| 113 | ERR-SYSTEM-PAUSED | System in emergency pause state |
| 114 | ERR-INVALID-YEAR | Build year before 1900 |
| 115 | ERR-INVALID-TONNAGE | Tonnage must be greater than 0 |
| 116 | ERR-INVALID-VALUE | Insured value invalid |
| 117 | ERR-INVALID-COVERAGE-PERIOD | Duration outside 30-365 day range |
| 118 | ERR-CLAIM-AMOUNT-EXCESSIVE | Claim exceeds maximum allowed |
| 119 | ERR-INVALID-INCIDENT-DATE | Incident date in future |
| 120 | ERR-INVALID-COMPLIANCE-SCORE | Compliance score outside 0-100 |
| 121 | ERR-INVALID-PARAMETER | General parameter validation failure |
| 122 | ERR-EMPTY-STRING | Required string field empty |
| 123 | ERR-INVALID-LIST-ITEM | List item validation failure |

## System Administration

### Emergency Controls

**Pause System**
```clarity
(set-system-pause (paused bool))
```
Temporarily halts all operations. Owner-only function.

**Disable Contract**
```clarity
(disable-contract)
```
Permanently disables the contract. Irreversible. Owner-only function.

## Constants and Limits

- Maximum risk score: 100
- Minimum risk score: 1
- Base premium rate: 1000
- Risk multiplier: 10
- Maximum claim amount: 10,000,000,000
- Assessment validity: 8,640 blocks (approximately 60 days)
- Next inspection due: 4,320 blocks (approximately 30 days)
- Coverage period: 30-365 days

## Data Structures

### Vessel Record
Contains owner, identification details, specifications, risk metrics, insurance status, inspection history, and compliance flags.

### Risk Assessment
Tracks assessor, weighted factors, total score, timestamps, expiration, and notes.

### Claim
Includes vessel reference, claimant, amounts, incident details, status, and processing information.

### Compliance Record
Records inspector, type, date, score, deficiencies, corrective actions, next due date, and certificate status.