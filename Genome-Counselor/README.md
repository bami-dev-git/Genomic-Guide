# Genetic Counseling Automation Smart Contract

## Overview

This smart contract provides a comprehensive system for managing genetic counseling services on the Stacks blockchain. It automates patient registration, counselor verification, session scheduling, risk assessments, and payment processing for genetic counseling services.

## Features

- **Patient Management**: Registration, profile updates, and automated risk assessment
- **Counselor Management**: Registration, verification, and availability tracking
- **Session Management**: Scheduling, payment processing, and completion tracking
- **Genetic Risk Assessment**: Automated risk scoring and condition-specific assessments
- **Payment System**: Secure STX-based payments with automatic distribution
- **Administrative Controls**: Contract management and emergency functions

## Contract Constants

### Error Codes
- `ERR_UNAUTHORIZED (401)`: Insufficient permissions
- `ERR_NOT_FOUND (404)`: Resource not found
- `ERR_INVALID_INPUT (400)`: Invalid input parameters
- `ERR_ALREADY_EXISTS (409)`: Resource already exists
- `ERR_INSUFFICIENT_FUNDS (402)`: Insufficient funds for transaction
- `ERR_INVALID_STATUS (403)`: Invalid status for operation
- `ERR_TIME_CONFLICT (405)`: Scheduling conflict
- `ERR_CAPACITY_EXCEEDED (406)`: Capacity limit exceeded

### Risk Levels
- `RISK_LOW (1)`: Low genetic risk
- `RISK_MODERATE (2)`: Moderate genetic risk
- `RISK_HIGH (3)`: High genetic risk
- `RISK_VERY_HIGH (4)`: Very high genetic risk

### Session Status
- `STATUS_SCHEDULED (1)`: Session scheduled
- `STATUS_COMPLETED (2)`: Session completed
- `STATUS_CANCELLED (3)`: Session cancelled
- `STATUS_IN_PROGRESS (4)`: Session in progress

## Data Structures

### Patient Record
```clarity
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
```

### Counselor Record
```clarity
{
    principal: principal,
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    specializations: (list 10 (string-ascii 100)),
    years-experience: uint,
    rating: uint,
    total-sessions: uint,
    available-slots: uint,
    hourly-rate: uint,
    active: bool,
    verified: bool
}
```

### Session Record
```clarity
{
    patient-id: uint,
    counselor-id: uint,
    session-type: (string-ascii 50),
    scheduled-time: uint,
    duration: uint,
    status: uint,
    fee: uint,
    genetic-data-analyzed: (list 10 (string-ascii 100)),
    recommendations: (string-utf8 2000),
    follow-up-required: bool,
    follow-up-date: (optional uint),
    notes: (string-utf8 1500),
    created-at: uint
}
```

## Public Functions

### Administrative Functions

#### `add-admin(new-admin: principal)`
Adds a new administrator to the contract (contract owner only).

#### `remove-admin(admin-to-remove: principal)`
Removes an administrator from the contract (contract owner only).

#### `toggle-contract-status()`
Toggles the contract's active status (admin only).

#### `emergency-pause()`
Immediately pauses the contract (admin only).

#### `update-base-session-fee(new-fee: uint)`
Updates the base session fee (admin only).

### Patient Functions

#### `register-patient(...)`
Registers a new patient with comprehensive medical and genetic information.

**Parameters:**
- `name`: Patient's full name
- `age`: Patient's age (1-149)
- `email`: Valid email address
- `phone`: Phone number
- `medical-history`: Medical history (max 1000 characters)
- `family-history`: Family medical history (max 1000 characters)
- `genetic-markers`: List of genetic markers (max 20)

**Returns:** Patient ID

#### `update-patient-info(medical-history, family-history, genetic-markers)`
Updates patient's medical information and recalculates risk assessment.

### Counselor Functions

#### `register-counselor(...)`
Registers a new genetic counselor.

**Parameters:**
- `name`: Counselor's full name
- `license-number`: Professional license number
- `specializations`: List of specializations (max 10)
- `years-experience`: Years of experience (max 50)
- `hourly-rate`: Hourly rate in microSTX (max 10 STX)

**Returns:** Counselor ID

#### `verify-counselor(counselor-id: uint)`
Verifies a counselor's credentials (admin only).

#### `update-availability(new-slots: uint)`
Updates counselor's available time slots (max 168 hours/week).

### Session Management

#### `schedule-session(...)`
Schedules a new counseling session with automatic payment processing.

**Parameters:**
- `counselor-id`: ID of the counselor
- `session-type`: Type of session
- `scheduled-time`: Scheduled time (block height)
- `duration`: Duration in minutes (max 480)

**Returns:** Session ID

#### `start-session(session-id: uint)`
Starts a scheduled session (counselor only).

#### `complete-session(...)`
Completes a session and adds recommendations (counselor only).

**Parameters:**
- `session-id`: Session identifier
- `genetic-data-analyzed`: List of analyzed genetic data
- `recommendations`: Counselor recommendations (max 2000 characters)
- `follow-up-required`: Whether follow-up is needed
- `follow-up-date`: Optional follow-up date
- `notes`: Session notes (max 1500 characters)

#### `cancel-session(session-id: uint)`
Cancels a scheduled session with automatic refund.

### Genetic Risk Assessment

#### `add-genetic-risk(...)`
Adds a genetic risk assessment for a specific condition (counselor only).

**Parameters:**
- `patient-id`: Patient identifier
- `condition`: Genetic condition name
- `risk-level`: Risk level (1-4)
- `probability`: Risk probability percentage (0-100)
- `genetic-markers`: Associated genetic markers
- `environmental-factors`: Environmental risk factors
- `recommendations`: Specific recommendations

## Read-Only Functions

### Data Retrieval

#### `get-patient(patient-id: uint)`
Retrieves patient information by ID.

#### `get-patient-by-principal(patient-principal: principal)`
Retrieves patient information by blockchain principal.

#### `get-counselor(counselor-id: uint)`
Retrieves counselor information by ID.

#### `get-session(session-id: uint)`
Retrieves session information by ID.

#### `get-genetic-risk(patient-id: uint, condition: string-ascii)`
Retrieves genetic risk assessment for a specific condition.

#### `get-session-payment(session-id: uint)`
Retrieves payment information for a session.

### Statistics and Information

#### `get-contract-stats()`
Returns contract statistics including total patients, counselors, and sessions.

#### `is-authorized-admin(admin: principal)`
Checks if a principal is an authorized administrator.

#### `get-contract-owner()`
Returns the contract owner's principal.

#### `get-automated-recommendations(patient-id: uint)`
Generates automated recommendations based on patient's risk assessment.

## Risk Assessment Algorithm

The contract includes an automated risk assessment system that evaluates patients based on:

1. **Genetic Markers Count**:
   - 10+ markers: Very High Risk
   - 5-9 markers: High Risk
   - 2-4 markers: Moderate Risk
   - 0-1 markers: Low Risk

2. **Family History Weight**: Additional risk factor based on family history length

## Payment System

- Sessions require upfront payment in STX
- Payments are held in escrow until session completion
- Automatic payment distribution to counselors upon session completion
- Automatic refunds for cancelled sessions
- Fee calculation based on counselor's hourly rate and session duration

## Security Features

- Role-based access control with admin privileges
- Input validation for all parameters
- Principal-based authentication
- Emergency pause functionality
- Secure payment handling with escrow system