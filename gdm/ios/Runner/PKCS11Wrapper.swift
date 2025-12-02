//
//  PKCS11Wrapper.swift
//  Runner
//
//  Swift wrapper for native PKCS#11 library functions
//

import Foundation

/// Swift wrapper for PKCS#11 native library
@available(iOS 16.0, *)
class PKCS11Wrapper {
    
    // MARK: - Singleton
    static let shared = PKCS11Wrapper()
    
    private var isInitialized = false
    private var activeSessions: [CK_SESSION_HANDLE: SessionInfo] = [:]
    
    private struct SessionInfo {
        let slotId: CK_SLOT_ID
        var isLoggedIn: Bool
    }
    
    private init() {}
    
    // MARK: - Initialization
    
    /// Initialize the PKCS#11 library
    func initialize() -> Result<Void, PKCS11Error> {
        guard !isInitialized else {
            print("⚠️ PKCS#11 already initialized")
            return .success(())
        }
        
        print("🔧 Initializing PKCS#11 library...")
        print("🔧 Calling C_Initialize(nil)...")
        
        let rv = C_Initialize(nil)
        
        print("🔧 C_Initialize returned: 0x\(String(format: "%08X", rv)) (\(formatError(rv)))")
        
        guard rv == CKR_OK else {
            print("❌ C_Initialize failed: \(formatError(rv))")
            print("❌ Error code: 0x\(String(format: "%08X", rv))")
            return .failure(.initializationFailed(code: rv))
        }
        
        isInitialized = true
        print("✅ PKCS#11 library initialized successfully")
        return .success(())
    }
    
    /// Finalize the PKCS#11 library
    func finalize() -> Result<Void, PKCS11Error> {
        guard isInitialized else {
            return .success(())
        }
        
        print("🔧 Finalizing PKCS#11 library...")
        
        let rv = C_Finalize(nil)
        
        guard rv == CKR_OK else {
            print("❌ C_Finalize failed: \(formatError(rv))")
            return .failure(.finalizationFailed(code: rv))
        }
        
        isInitialized = false
        activeSessions.removeAll()
        print("✅ PKCS#11 library finalized")
        return .success(())
    }
    
    /// Get library information
    func getInfo() -> Result<LibraryInfo, PKCS11Error> {
        guard isInitialized else {
            return .failure(.notInitialized)
        }
        
        var info = CK_INFO()
        let rv = C_GetInfo(&info)
        
        guard rv == CKR_OK else {
            return .failure(.generalError(code: rv))
        }
        
        let manufacturerID = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &info.manufacturerID.0, count: 32)) + [0])
        let libraryDescription = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &info.libraryDescription.0, count: 32)) + [0])
        
        return .success(LibraryInfo(
            cryptokiVersion: "\(info.cryptokiVersion.major).\(info.cryptokiVersion.minor)",
            manufacturerID: manufacturerID.trimmingCharacters(in: .whitespaces),
            libraryDescription: libraryDescription.trimmingCharacters(in: .whitespaces),
            libraryVersion: "\(info.libraryVersion.major).\(info.libraryVersion.minor)"
        ))
    }
    
    // MARK: - Slot Management
    
    /// Get list of available slots
    func getSlotList(tokenPresent: Bool = true) -> Result<[CK_SLOT_ID], PKCS11Error> {
        guard isInitialized else {
            print("❌ getSlotList: Library not initialized")
            return .failure(.notInitialized)
        }
        
        print("🔍 Getting slot list (tokenPresent: \(tokenPresent))...")
        print("🔍 Calling C_GetSlotList to get count...")
        
        var count: CK_ULONG = 0
        var rv = C_GetSlotList(tokenPresent ? 1 : 0, nil, &count)
        
        print("🔍 C_GetSlotList (count) returned: 0x\(String(format: "%08X", rv)), count: \(count)")
        
        guard rv == CKR_OK else {
            print("❌ C_GetSlotList (count) failed: \(formatError(rv))")
            print("❌ Error code: 0x\(String(format: "%08X", rv))")
            return .failure(.slotListFailed(code: rv))
        }
        
        guard count > 0 else {
            print("⚠️ No slots found (count = 0)")
            return .success([])
        }
        
        print("🔍 Calling C_GetSlotList to get \(count) slot(s)...")
        var slots = [CK_SLOT_ID](repeating: 0, count: Int(count))
        rv = C_GetSlotList(tokenPresent ? 1 : 0, &slots, &count)
        
        print("🔍 C_GetSlotList (slots) returned: 0x\(String(format: "%08X", rv))")
        
        guard rv == CKR_OK else {
            print("❌ C_GetSlotList (slots) failed: \(formatError(rv))")
            print("❌ Error code: 0x\(String(format: "%08X", rv))")
            return .failure(.slotListFailed(code: rv))
        }
        
        print("✅ Found \(count) slot(s): \(slots.prefix(Int(count)))")
        return .success(Array(slots.prefix(Int(count))))
    }
    
    /// Get slot information
    func getSlotInfo(slotId: CK_SLOT_ID) -> Result<SlotInfo, PKCS11Error> {
        guard isInitialized else {
            return .failure(.notInitialized)
        }
        
        var info = CK_SLOT_INFO()
        let rv = C_GetSlotInfo(slotId, &info)
        
        guard rv == CKR_OK else {
            return .failure(.slotInfoFailed(code: rv))
        }
        
        let slotDescription = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &info.slotDescription.0, count: 64)) + [0])
        let manufacturerID = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &info.manufacturerID.0, count: 32)) + [0])
        
        return .success(SlotInfo(
            slotDescription: slotDescription.trimmingCharacters(in: .whitespaces),
            manufacturerID: manufacturerID.trimmingCharacters(in: .whitespaces),
            hardwareVersion: "\(info.hardwareVersion.major).\(info.hardwareVersion.minor)",
            firmwareVersion: "\(info.firmwareVersion.major).\(info.firmwareVersion.minor)"
        ))
    }
    
    /// Get token information
    func getTokenInfo(slotId: CK_SLOT_ID) -> Result<TokenInfo, PKCS11Error> {
        guard isInitialized else {
            return .failure(.notInitialized)
        }
        
        var info = CK_TOKEN_INFO()
        let rv = C_GetTokenInfo(slotId, &info)
        
        guard rv == CKR_OK else {
            return .failure(.tokenInfoFailed(code: rv))
        }
        
        let label = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &info.label.0, count: 32)) + [0])
        let manufacturerID = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &info.manufacturerID.0, count: 32)) + [0])
        let model = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &info.model.0, count: 16)) + [0])
        let serialNumber = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &info.serialNumber.0, count: 16)) + [0])
        
        return .success(TokenInfo(
            label: label.trimmingCharacters(in: .whitespaces),
            manufacturerID: manufacturerID.trimmingCharacters(in: .whitespaces),
            model: model.trimmingCharacters(in: .whitespaces),
            serialNumber: serialNumber.trimmingCharacters(in: .whitespaces),
            maxPinLen: Int(info.ulMaxPinLen),
            minPinLen: Int(info.ulMinPinLen)
        ))
    }
    
    // MARK: - Session Management
    
    /// Open a session
    func openSession(slotId: CK_SLOT_ID, readWrite: Bool = false) -> Result<CK_SESSION_HANDLE, PKCS11Error> {
        guard isInitialized else {
            return .failure(.notInitialized)
        }
        
        print("📂 Opening session on slot \(slotId)...")
        
        var flags: CK_ULONG = CKF_SERIAL_SESSION
        if readWrite {
            flags |= CKF_RW_SESSION
        }
        
        var sessionHandle: CK_SESSION_HANDLE = 0
        let rv = C_OpenSession(slotId, flags, nil, nil, &sessionHandle)
        
        guard rv == CKR_OK else {
            print("❌ C_OpenSession failed: \(formatError(rv))")
            return .failure(.sessionOpenFailed(code: rv))
        }
        
        activeSessions[sessionHandle] = SessionInfo(slotId: slotId, isLoggedIn: false)
        print("✅ Session opened: \(sessionHandle)")
        return .success(sessionHandle)
    }
    
    /// Close a session
    func closeSession(sessionHandle: CK_SESSION_HANDLE) -> Result<Void, PKCS11Error> {
        guard isInitialized else {
            return .failure(.notInitialized)
        }
        
        print("📂 Closing session \(sessionHandle)...")
        
        let rv = C_CloseSession(sessionHandle)
        
        guard rv == CKR_OK else {
            print("❌ C_CloseSession failed: \(formatError(rv))")
            return .failure(.sessionCloseFailed(code: rv))
        }
        
        activeSessions.removeValue(forKey: sessionHandle)
        print("✅ Session closed")
        return .success(())
    }
    
    /// Get session information
    func getSessionInfo(sessionHandle: CK_SESSION_HANDLE) -> Result<SessionInfoData, PKCS11Error> {
        guard isInitialized else {
            return .failure(.notInitialized)
        }
        
        var info = CK_SESSION_INFO()
        let rv = C_GetSessionInfo(sessionHandle, &info)
        
        guard rv == CKR_OK else {
            return .failure(.sessionInfoFailed(code: rv))
        }
        
        return .success(SessionInfoData(
            slotID: info.slotID,
            state: info.state,
            flags: info.flags
        ))
    }
    
    // MARK: - Authentication
    
    /// Login to the token
    func login(sessionHandle: CK_SESSION_HANDLE, pin: String, userType: CK_ULONG = CKU_USER) -> Result<Void, PKCS11Error> {
        guard isInitialized else {
            return .failure(.notInitialized)
        }
        
        print("🔐 Logging in...")
        
        guard var sessionInfo = activeSessions[sessionHandle] else {
            return .failure(.invalidSession)
        }
        
        var pinBytes = [CK_BYTE](pin.utf8)
        let rv = C_Login(sessionHandle, userType, &pinBytes, CK_ULONG(pinBytes.count))
        
        guard rv == CKR_OK else {
            print("❌ C_Login failed: \(formatError(rv))")
            if rv == CKR_PIN_INCORRECT {
                return .failure(.pinIncorrect)
            } else if rv == CKR_PIN_LOCKED {
                return .failure(.pinLocked)
            }
            return .failure(.loginFailed(code: rv))
        }
        
        sessionInfo.isLoggedIn = true
        activeSessions[sessionHandle] = sessionInfo
        print("✅ Login successful")
        return .success(())
    }
    
    /// Logout from the token
    func logout(sessionHandle: CK_SESSION_HANDLE) -> Result<Void, PKCS11Error> {
        guard isInitialized else {
            return .failure(.notInitialized)
        }
        
        print("🔐 Logging out...")
        
        guard var sessionInfo = activeSessions[sessionHandle] else {
            return .failure(.invalidSession)
        }
        
        let rv = C_Logout(sessionHandle)
        
        guard rv == CKR_OK else {
            print("❌ C_Logout failed: \(formatError(rv))")
            return .failure(.logoutFailed(code: rv))
        }
        
        sessionInfo.isLoggedIn = false
        activeSessions[sessionHandle] = sessionInfo
        print("✅ Logout successful")
        return .success(())
    }
    
    // MARK: - Helper Methods
    
    private func formatError(_ code: CK_RV) -> String {
        switch code {
        case CKR_OK: return "CKR_OK"
        case CKR_CANCEL: return "CKR_CANCEL"
        case CKR_HOST_MEMORY: return "CKR_HOST_MEMORY"
        case CKR_SLOT_ID_INVALID: return "CKR_SLOT_ID_INVALID"
        case CKR_GENERAL_ERROR: return "CKR_GENERAL_ERROR"
        case CKR_FUNCTION_FAILED: return "CKR_FUNCTION_FAILED"
        case CKR_ARGUMENTS_BAD: return "CKR_ARGUMENTS_BAD"
        case CKR_PIN_INCORRECT: return "CKR_PIN_INCORRECT"
        case CKR_PIN_LOCKED: return "CKR_PIN_LOCKED"
        case CKR_SESSION_CLOSED: return "CKR_SESSION_CLOSED"
        case CKR_SESSION_HANDLE_INVALID: return "CKR_SESSION_HANDLE_INVALID"
        case CKR_USER_NOT_LOGGED_IN: return "CKR_USER_NOT_LOGGED_IN"
        case CKR_TOKEN_NOT_PRESENT: return "CKR_TOKEN_NOT_PRESENT"
        case CKR_TOKEN_NOT_RECOGNIZED: return "CKR_TOKEN_NOT_RECOGNIZED"
        case CKR_DEVICE_ERROR: return "CKR_DEVICE_ERROR"
        case CKR_DEVICE_REMOVED: return "CKR_DEVICE_REMOVED"
        default: return "UNKNOWN_ERROR(0x\(String(format: "%08X", code)))"
        }
    }
}

// MARK: - Data Models

struct LibraryInfo {
    let cryptokiVersion: String
    let manufacturerID: String
    let libraryDescription: String
    let libraryVersion: String
}

struct SlotInfo {
    let slotDescription: String
    let manufacturerID: String
    let hardwareVersion: String
    let firmwareVersion: String
}

struct TokenInfo {
    let label: String
    let manufacturerID: String
    let model: String
    let serialNumber: String
    let maxPinLen: Int
    let minPinLen: Int
}

struct SessionInfoData {
    let slotID: CK_SLOT_ID
    let state: CK_ULONG
    let flags: CK_ULONG
}

// MARK: - Error Types

enum PKCS11Error: Error, LocalizedError {
    case notInitialized
    case initializationFailed(code: CK_RV)
    case finalizationFailed(code: CK_RV)
    case slotListFailed(code: CK_RV)
    case slotInfoFailed(code: CK_RV)
    case tokenInfoFailed(code: CK_RV)
    case sessionOpenFailed(code: CK_RV)
    case sessionCloseFailed(code: CK_RV)
    case sessionInfoFailed(code: CK_RV)
    case invalidSession
    case loginFailed(code: CK_RV)
    case logoutFailed(code: CK_RV)
    case pinIncorrect
    case pinLocked
    case generalError(code: CK_RV)
    
    var errorDescription: String? {
        switch self {
        case .notInitialized:
            return "PKCS#11 library not initialized"
        case .initializationFailed(let code):
            return "Initialization failed: 0x\(String(format: "%08X", code))"
        case .finalizationFailed(let code):
            return "Finalization failed: 0x\(String(format: "%08X", code))"
        case .slotListFailed(let code):
            return "Get slot list failed: 0x\(String(format: "%08X", code))"
        case .slotInfoFailed(let code):
            return "Get slot info failed: 0x\(String(format: "%08X", code))"
        case .tokenInfoFailed(let code):
            return "Get token info failed: 0x\(String(format: "%08X", code))"
        case .sessionOpenFailed(let code):
            return "Open session failed: 0x\(String(format: "%08X", code))"
        case .sessionCloseFailed(let code):
            return "Close session failed: 0x\(String(format: "%08X", code))"
        case .sessionInfoFailed(let code):
            return "Get session info failed: 0x\(String(format: "%08X", code))"
        case .invalidSession:
            return "Invalid session handle"
        case .loginFailed(let code):
            return "Login failed: 0x\(String(format: "%08X", code))"
        case .logoutFailed(let code):
            return "Logout failed: 0x\(String(format: "%08X", code))"
        case .pinIncorrect:
            return "Incorrect PIN"
        case .pinLocked:
            return "PIN is locked"
        case .generalError(let code):
            return "General error: 0x\(String(format: "%08X", code))"
        }
    }
}
