# Add Smart Contracts for Peer Counselling Network

## Overview

This pull request introduces two comprehensive smart contracts that form the foundation of the peer counselling network platform built on the Stacks blockchain. These contracts enable decentralized mental health support through trained community members.

## Changes Made

### New Smart Contracts

#### 1. Counsellor Coordination Contract (`counsellor-coordination.clar`)
**371 lines of Clarity code**

This contract manages the core counsellor ecosystem including:

- **Counsellor Registration & Management**
  - `register-counsellor`: Register new peer counsellors with specializations
  - `update-availability`: Toggle counsellor availability status
  - `assign-supervisor`: Administrative function to assign supervisors

- **Training Program Management** 
  - `create-training-program`: Create comprehensive training curricula
  - `enroll-in-training`: Enroll counsellors in certification programs
  - `complete-training`: Mark training completion and update certifications

- **Session Coordination**
  - `schedule-session`: Book counselling sessions with participants
  - `complete-session`: Mark sessions as completed with notes

- **Crisis Intervention System**
  - `trigger-crisis-intervention`: Initiate emergency response protocols
  - `assign-crisis-counsellor`: Assign qualified crisis counsellors
  - `resolve-crisis`: Mark crisis situations as resolved

#### 2. Support Programs Contract (`support-programs.clar`)
**441 lines of Clarity code**

This contract handles group activities and educational initiatives:

- **Support Program Management**
  - `create-support-program`: Create group therapy and support programs
  - `join-support-program`: Allow participants to join programs (with anonymous option)

- **Group Session Coordination**
  - `schedule-group-session`: Schedule group therapy sessions
  - `join-group-session`: Join group sessions (anonymous or identified)
  - `complete-group-session`: Finalize sessions with notes and resources

- **Educational Programs**
  - `create-educational-program`: Develop mental health education content
  - Comprehensive curriculum management with prerequisites and outcomes

- **Wellness Resource Management**
  - `create-wellness-resource`: Upload mental health resources
  - `access-wellness-resource`: Track resource usage and engagement

- **Anonymous Support Services**
  - `request-anonymous-support`: Anonymous peer support matching
  - Privacy-first crisis support system

- **Community Events**
  - `organize-community-event`: Schedule community wellness events
  - Support for both virtual and in-person activities

### Key Features Implemented

#### 🔐 Privacy & Security
- Multi-level privacy controls (Public, Private, Anonymous)
- Cryptographic session hashing for anonymous support
- Role-based access control for sensitive operations

#### 📊 Data Management
- Comprehensive counsellor profiles with certifications and specializations
- Training progress tracking with completion verification
- Session management with detailed notes and follow-up tracking
- Crisis intervention logging with resolution tracking

#### 🎯 Quality Assurance
- Certification level requirements for different types of interventions
- Supervisor assignment and oversight capabilities
- Training completion verification before service provision
- Crisis response authorization controls

#### 📈 Analytics & Monitoring
- Usage statistics for resources and programs
- Attendance and completion rate tracking
- Performance metrics for counsellors and programs
- Anonymous session analytics

### Technical Implementation

#### Contract Architecture
- **Error Handling**: Comprehensive error codes for all failure scenarios
- **Data Validation**: Input validation for all user-provided data
- **Access Control**: Role-based permissions for administrative functions
- **State Management**: Efficient data structures for scalable operations

#### Data Structures
- Maps for counsellor profiles, training programs, and sessions
- Composite keys for enrollment and participation tracking
- Optional fields for flexible data modeling
- List types for multi-value attributes

#### Security Considerations
- Contract owner restrictions on sensitive operations
- Availability checks before session scheduling
- Certification level requirements for crisis intervention
- Anonymous session privacy protection

## Testing & Validation

✅ **Contract Syntax Validation**: Both contracts pass `clarinet check`  
✅ **Error Handling**: Comprehensive error codes implemented  
✅ **Access Control**: Role-based permissions verified  
✅ **Data Integrity**: Input validation and type checking  

## Code Quality

- **Total Lines**: 812 lines of clean, well-documented Clarity code
- **Documentation**: Comprehensive inline comments explaining functionality
- **Naming**: Clear, descriptive function and variable names
- **Structure**: Logical organization with clear separation of concerns

## Future Enhancements

While this initial implementation provides core functionality, future iterations could include:

- Token-based incentive mechanisms for counsellors
- Integration with external mental health services APIs
- Advanced matching algorithms for counsellor-participant pairing
- Multi-language support for global accessibility
- Integration with professional licensing verification systems

## Impact

These smart contracts enable:
- **Decentralized Mental Health Support**: Removing barriers to accessing peer counselling
- **Transparency**: Blockchain-based accountability without compromising privacy
- **Community Governance**: Democratic oversight of platform operations
- **Global Accessibility**: 24/7 availability regardless of geographic location
- **Privacy Protection**: Anonymous support options for sensitive situations

---

**Ready for Review**: Both contracts are syntactically valid, well-documented, and implement the complete feature set outlined in the project requirements.
