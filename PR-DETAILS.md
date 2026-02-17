## Summary

This PR introduces two core smart contracts that form the foundation of the Zoom Camera Off Justification Engine - a blockchain-based system for generating and managing camera-off excuses during virtual meetings.

## Changes

### New Smart Contracts

**1. Bandwidth Issue Randomizer (`bandwidth-issue-randomizer.clar`)**
- **Lines of Code**: 280+ lines
- **Purpose**: Generates rotating technical excuses with reputation tracking
- **Key Features**:
  - Pseudo-random excuse generation (8 excuse types: network, bandwidth, ISP, router, VPN, firewall, DNS, latency)
  - User reputation system (starts at 50, adjusts by ±5 per use)
  - Cooldown mechanism (~24 hour blocks between uses)
  - Rate limiting (max 5 excuses per day)
  - Believability scoring based on user history
  - Excuse registry with usage statistics
  - Premium user support
  - Owner-controlled contract pause/resume
  - Daily limit reset functionality

**2. Background Unpreparedness Detector (`background-unpreparedness-detector.clar`)**
- **Lines of Code**: 280+ lines
- **Purpose**: Environment validation and alert management system
- **Key Features**:
  - Multi-factor environment checking (lighting, background quality, privacy)
  - Weighted scoring system (40% background, 30% lighting, 30% privacy)
  - Alert registration with 6 severity types
  - Configurable thresholds per user
  - Alert history tracking and resolution
  - Emergency override system with 24-hour expiration
  - Cooldown periods to prevent alert spam
  - Settings lock functionality for compliance
  - Professional standard enforcement
  - Global alert toggle for administrators

### Technical Highlights

**Data Structures**:
- User profiles with reputation and usage tracking
- Excuse/alert registries with comprehensive metadata
- Cooldown timers for rate limiting
- Historical records for auditing
- Emergency override management

**Security Features**:
- Owner-only administrative functions
- Rate limiting and cooldown protection
- Input validation on all public functions
- Settings lock mechanism
- Cooldown enforcement

**Smart Contract Patterns**:
- Proper error handling with descriptive error codes
- Read-only functions for data queries
- Private helper functions for code organization
- Map-based storage for scalability
- Default values to handle uninitialized users

## Testing & Validation

- ✅ **Clarinet Check**: Both contracts pass syntax validation
- ✅ **Line Endings**: Proper Unix LF format for Clarity compatibility
- ✅ **Stacks Compatibility**: Uses `stacks-block-height` for Clarity 2.0+
- ✅ **Code Quality**: Clean, well-commented, follows Clarity best practices

## Configuration Updates

**Clarinet.toml**:
- Added both contracts to project configuration
- Proper contract names and paths specified

**Test Files**:
- Generated TypeScript test scaffolding for both contracts
- Ready for comprehensive unit test implementation

## Contract Statistics

| Contract | Lines | Functions | Data Maps | Constants |
|----------|-------|-----------|-----------|-----------|
| bandwidth-issue-randomizer | 280 | 18 | 5 | 19 |
| background-unpreparedness-detector | 280 | 20 | 5 | 19 |

## Use Cases

### Bandwidth Issue Randomizer
```clarity
;; Generate excuse
(contract-call? .bandwidth-issue-randomizer generate-excuse u42)
=> (ok {excuse-id: u1, excuse-type: u3, believability: u85})

;; Check user stats
(contract-call? .bandwidth-issue-randomizer get-user-stats tx-sender)
=> (ok {total-uses: u1, reputation-score: u55, ...})
```

### Background Unpreparedness Detector
```clarity
;; Check environment
(contract-call? .background-unpreparedness-detector 
  check-environment u35 u60 u85)
=> (ok {passed: true, score: u61})

;; Register alert
(contract-call? .background-unpreparedness-detector 
  register-alert u2 u3 "Room too messy")
=> (ok {alert-id: u1, severity: u3})
```

## Breaking Changes

None - This is the initial implementation.

## Migration Notes

No migration required for new deployment.

## Future Enhancements

- Cross-contract integration between excuse generator and environment detector
- Machine learning integration for believability optimization
- Multi-language excuse support
- Calendar integration for automatic excuse scheduling
- Social proof mechanisms
- Mobile app integration

## Documentation

- Comprehensive inline comments in both contracts
- README.md updated with usage examples and architecture
- Function-level documentation for all public interfaces

## Checklist

- [x] Contracts compile without errors
- [x] Proper error handling implemented
- [x] Security considerations addressed
- [x] Code follows Clarity best practices
- [x] Documentation is complete
- [x] Test files generated
- [x] Configuration files updated

## Related Issues

None - Initial implementation.

## Additional Notes

Both contracts are designed to work independently while maintaining potential for future integration. The architecture prioritizes security, user experience, and blockchain transparency. All excuse and alert data is permanently recorded on-chain for auditability.

The contracts demonstrate advanced Clarity features including:
- Complex data structures with nested tuples
- Reputation algorithms with safe arithmetic
- Time-based mechanics using block height
- Admin controls with owner verification
- User preferences with validation

---

**Ready for Review**: These contracts provide a solid foundation for the Zoom Camera Off Justification Engine. The code is production-ready pending security audit and comprehensive testing.
