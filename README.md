# ScholarshipDistribution Smart Contract

## Overview
ScholarshipDistribution automates the management and allocation of educational grants on Stacks using Clarity. It streamlines application submission, multi-reviewer approval, and fund distribution for scholarship programs.

## Features
- **Fund Management**: Create and manage multiple scholarship programs
- **Application System**: Student application submission with academic tracking
- **Multi-Stage Review**: Submission → Review → Approval → Distribution workflow
- **Academic Eligibility**: Enforces minimum 70% GPA equivalent for approval
- **Budget Tracking**: Automatic budget enforcement and spending tracking
- **Role-Based Control**: Distinct roles for administrators, reviewers, and students
- **Safe Transfers**: Protected STX transfer mechanisms
- **Emergency Controls**: Pausable functionality for contract administration

## Security Features
- Role-Based Access Control (RBAC) with granular permissions
- Academic eligibility verification (minimum 70% GPA)
- Budget enforcement to prevent overspending
- Safe STX transfer pattern with validation
- Pausable mechanism for emergency situations
- Comprehensive state validation
- Application status tracking
- Max scholarship amount limits per student

## Contract Functions

### Admin Functions (Administrator)
- `register-reviewer(name)`: Register review committee member
- `create-scholarship-fund(name, focus, allocation, max-per-student)`: Create fund
- `activate-reviewer(reviewer)`: Approve reviewer
- `deactivate-reviewer(reviewer)`: Deactivate reviewer
- `transfer-administrator(new-admin)`: Transfer admin privileges

### Student Functions
- `submit-application(student-name, education-level, gpa-equivalent, requested-amount)`: Apply for scholarship

### Reviewer Functions
- `submit-review(app-id, approved, notes)`: Review application

### Processor Functions
- `disburse-scholarship(app-id)`: Distribute approved scholarship

### Read-Only Functions
- `get-reviewer(reviewer)`: View reviewer info
- `get-scholarship-fund(fund-id)`: View fund details
- `get-application(app-id)`: View application status
- `get-available-budget()`: Check remaining budget
- `get-total-students-funded()`: Total scholarships awarded

## Testing Recommendations
- Verify role-based permission enforcement
- Test application workflow from submission to funding
- Validate budget constraints and tracking
- Verify GPA eligibility enforcement
- Test multi-reviewer approval process
- Verify program lifecycle management

## Deployment Checklist
- [ ] Configure admin address
- [ ] Set up reviewer team (minimum 2)
- [ ] Test role assignments
- [ ] Deploy on testnet
- [ ] Conduct security audit
- [ ] Test GPA validation logic

## License
MIT
