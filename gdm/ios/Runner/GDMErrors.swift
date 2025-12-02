//
//  GDMErrors.swift
//  Runner
//
//  Created on 2025-11-27
//  GDM API v1.5 Compliant Error Codes
//

import Foundation

/// GDM Error Domain
let GDMErrorDomain = "com.gdm.error"

/// GDM Error Codes (Based on Official GDM API v1.5 Specification)
enum GDMErrorCode: Int {
    
    // MARK: - Success
    case success = 0
    
    // MARK: - Device Registration/Activation Errors (-1 to -4)
    case deviceNotRegistered = -1
    case deviceNotActive = -2
    case tokenNotAllocated = -3
    case dmConnectionNotAvailable = -4
    
    // MARK: - PKCS#11 Errors (-100 to -123)
    case pkcs11InitializationFailed = -100
    case unableToRetrieveTokenInfo = -101
    case errorInstallingPKCS11 = -102
    case getCertificateListFailed = -103
    case getCertificateDataFailed = -104
    case tokenLoginFailed = -105
    case generateKeyPairFailed = -107
    case loadCertificateFailed = -108
    case keyPairSuccessCSRFailed = -109
    case keyPairSuccessDMNotAvailable = -110
    case keyPairSuccessDMSaveFailed = -111
    case dscAlreadyIssuedToAnotherUser = -112
    case tokenSerialNotRegistered = -113
    case noDSCIssuedCertNotSaved = -114
    case loadCertSuccessCertNotSaved = -115
    case exceptionInGenerateKeyPair = -116
    case exceptionInLoadCertificate = -117
    case selectedCertificateNotFound = -118
    case selectedCertificateExpired = -119
    case tokenValidityFileNotValid = -120
    case tokenValidityFileExpired = -121
    case invalidCommand = -122
    case exceptionInProcessing = -123
    
    // MARK: - Authentication Errors (-124 to -153)
    case invalidAppID = -124
    case failedToGetReaderList = -125
    case failedToGetReaderName = -126
    case invalidSecretCode = -148
    case clientAuthenticationFailed = -149
    case failureResponseReceived = -150
    case exceptionInProcessingClientMessage = -151
    case clientAlreadyConnected = -152
    case clientAuthenticationNotCompleted = -153
    
    // MARK: - Operation Errors (-154 to -186)
    case tokenSerialNumberNotValid = -154
    case functionNameNotValid = -155
    case functionArgumentNotValid = -156
    case commandAPDUNotValid = -157
    case readerNameNotValid = -158
    case executeCommandNoTokenConnected = -159
    case executeCommandNoReaderConnected = -160
    case pkcsFunctionNotFound = -161
    case errorProcessingPKCSFunction = -162
    case tokenSerialNumberNotConnected = -163
    case noCertificatesFoundInToken = -164
    case certificateImportFailed = -165
    case certificateTypeNotValid = -166
    case invalidReaderID = -167
    case invalidKeyIDOrLabel = -168
    case invalidSubjectDN = -169
    case invalidCertificateData = -170
    case invalidCertificateTemplate = -171
    case invalidIssuerName = -172
    case onlyDigitalSignatureCertInCER = -173
    case onlyKeyEnciphermentCertInPFX = -174
    case invalidReaderIDForAPDU = -175
    case invalidCommandAPDU = -176
    case keyAlgorithmTypeNotValid = -177
    case modulusBitNotValid = -178
    case tokenLoginPINNotValid = -179
    case dataPacketLengthMismatch = -180
    case securityModeNotValid = -181
    case notReceivedClientPublicKey = -182
    case invalidClientKey = -183
    case alreadyReceivedClientPublicKey = -184
    case ecKeyPairGenerationFailed = -185
    case clientDataDecryptionFailed = -186
    
    // MARK: - APDU Errors (-127 to -147)
    case scardEstablishContextFailed = -127
    case scardListReadersFailed = -128
    case scardConnectFailed = -129
    case readerNotFound = -130
    case scardTransmitFailed = -131
    case getResponseCommandFailed = -132
    case retransmitAPDUFailed = -133
    case swResponseLengthInvalid = -134
    case getDataResponseLengthInvalid = -135
    case scardDisconnectFailed = -136
    case scardReleaseContextFailed = -137
    case cardStateEstablishContextFailed = -138
    case cardStateGetStatusChangeFailed = -139
    case deinitReleaseContextFailed = -140
    case deinitDisconnectFailed = -141
    case connectReaderFailed = -142
    case cardStateFailed = -143
    case sendAPDUFailed = -144
    case getAPDUResponseDataFailed = -145
    case disconnectReaderFailed = -146
    case deinitFailed = -147
    
    // MARK: - GDM Activation Errors (-500 to -501)
    case appIDNotGenerated = -500
    case gdmNotActivated = -501
    
    // MARK: - Custom APDU Operation Errors (for internal use)
    case selectMFFailed = -1001
    case selectDFFailed = -1002
    case selectCEFFailed = -1003
    case readBinaryFailed = -1004
    case mseRestoreFailed = -1005
    case verifyPINFailed = -1006
    case signOperationFailed = -1007
    case encryptOperationFailed = -1008
    case decryptOperationFailed = -1009
    case getSerialNumberFailed = -1010
    case noResponse = -1011
    case invalidResponse = -1012
    case operationTimeout = -1013
    case cardNotPresent = -1014
    case sessionBeginFailed = -1015
    
    /// Human-readable error description
    var description: String {
        switch self {
        // Success
        case .success:
            return "Success"
            
        // Device Registration/Activation
        case .deviceNotRegistered:
            return "Device is not registered"
        case .deviceNotActive:
            return "Device is not active"
        case .tokenNotAllocated:
            return "Token is not allocated"
        case .dmConnectionNotAvailable:
            return "DM connection not available"
            
        // PKCS#11 Errors
        case .pkcs11InitializationFailed:
            return "PKCS11 library initialization failed"
        case .unableToRetrieveTokenInfo:
            return "Unable to retrieve token information"
        case .errorInstallingPKCS11:
            return "Error in installing PKCS11"
        case .getCertificateListFailed:
            return "Get certificate list failed"
        case .getCertificateDataFailed:
            return "Get certificate data failed"
        case .tokenLoginFailed:
            return "Token login failed"
        case .generateKeyPairFailed:
            return "Generate key pair failed"
        case .loadCertificateFailed:
            return "Load certificate failed"
        case .keyPairSuccessCSRFailed:
            return "KeyPair generation successful. CSR creation failed"
        case .keyPairSuccessDMNotAvailable:
            return "KeyPair generation successful. DM connection not available to save DSC data"
        case .keyPairSuccessDMSaveFailed:
            return "KeyPair generation successful. DSC data not saved to DM"
        case .dscAlreadyIssuedToAnotherUser:
            return "DSC is already issued to another user"
        case .tokenSerialNotRegistered:
            return "Token serial number is not registered by any Vendor"
        case .noDSCIssuedCertNotSaved:
            return "No DSC is issued for the token serial number. Certificate data not saved in DM"
        case .loadCertSuccessCertNotSaved:
            return "Load certificate successful. Certificate data not saved in DM"
        case .exceptionInGenerateKeyPair:
            return "Exception in generate key pair"
        case .exceptionInLoadCertificate:
            return "Exception in load certificate"
        case .selectedCertificateNotFound:
            return "Selected certificate not found in token"
        case .selectedCertificateExpired:
            return "Selected certificate is expired"
        case .tokenValidityFileNotValid:
            return "Token validity file not valid"
        case .tokenValidityFileExpired:
            return "Token validity file expired"
        case .invalidCommand:
            return "Invalid command"
        case .exceptionInProcessing:
            return "Exception in processing"
            
        // Authentication Errors
        case .invalidAppID:
            return "Invalid AppID"
        case .failedToGetReaderList:
            return "Failed to get reader list"
        case .failedToGetReaderName:
            return "Failed to get reader name"
        case .invalidSecretCode:
            return "Invalid secret code"
        case .clientAuthenticationFailed:
            return "Client authentication failed"
        case .failureResponseReceived:
            return "Failure response received"
        case .exceptionInProcessingClientMessage:
            return "Exception in processing client message"
        case .clientAlreadyConnected:
            return "Client already connected and authenticated"
        case .clientAuthenticationNotCompleted:
            return "Client authentication not completed"
            
        // Operation Errors
        case .tokenSerialNumberNotValid:
            return "Token serial number is not valid"
        case .functionNameNotValid:
            return "Function name provided in PKCS command is not valid"
        case .functionArgumentNotValid:
            return "Function argument provided in PKCS command is not valid"
        case .commandAPDUNotValid:
            return "Command APDU is not valid"
        case .readerNameNotValid:
            return "Reader name is not valid"
        case .executeCommandNoTokenConnected:
            return "Execute command received but no token is connected"
        case .executeCommandNoReaderConnected:
            return "Execute command received but no reader is connected"
        case .pkcsFunctionNotFound:
            return "PKCS function provided in argument not found"
        case .errorProcessingPKCSFunction:
            return "Error in processing PKCS function"
        case .tokenSerialNumberNotConnected:
            return "Token serial number provided in execute command is not connected"
        case .noCertificatesFoundInToken:
            return "No certificates found in token"
        case .certificateImportFailed:
            return "Certificate import failed. Please check certificate file or its password"
        case .certificateTypeNotValid:
            return "Certificate type is not valid"
        case .invalidReaderID:
            return "Invalid reader ID"
        case .invalidKeyIDOrLabel:
            return "Invalid KeyID or Label in template"
        case .invalidSubjectDN:
            return "Invalid Subject DN in template"
        case .invalidCertificateData:
            return "Invalid certificate data in template"
        case .invalidCertificateTemplate:
            return "Invalid certificate template"
        case .invalidIssuerName:
            return "Invalid issuer name"
        case .onlyDigitalSignatureCertInCER:
            return "Only Digital Signature certificate can be imported in CER format"
        case .onlyKeyEnciphermentCertInPFX:
            return "Only Key Encipherment certificate can be imported in PFX format"
        case .invalidReaderIDForAPDU:
            return "Invalid reader ID for APDU operation"
        case .invalidCommandAPDU:
            return "Invalid command APDU"
        case .keyAlgorithmTypeNotValid:
            return "Key algorithm type is not valid"
        case .modulusBitNotValid:
            return "Modulus bit is not valid for RSA key-pair generation"
        case .tokenLoginPINNotValid:
            return "Token login PIN is not valid"
        case .dataPacketLengthMismatch:
            return "The length specified in the data packet does not match the total data received"
        case .securityModeNotValid:
            return "Security mode is not valid"
        case .notReceivedClientPublicKey:
            return "Not received client public key tag for Security Mode 2"
        case .invalidClientKey:
            return "Invalid client key for Security Mode 2"
        case .alreadyReceivedClientPublicKey:
            return "Already received client public key tag for Security Mode 2"
        case .ecKeyPairGenerationFailed:
            return "EC key pair generation failed"
        case .clientDataDecryptionFailed:
            return "Client data decryption failed"
            
        // APDU Errors
        case .scardEstablishContextFailed:
            return "Connect reader - SCardEstablishContext failed"
        case .scardListReadersFailed:
            return "Connect reader - SCardListReaders failed"
        case .scardConnectFailed:
            return "Connect reader - SCardConnect failed"
        case .readerNotFound:
            return "Reader not found"
        case .scardTransmitFailed:
            return "Send APDU - SCardTransmit failed"
        case .getResponseCommandFailed:
            return "Get response command failed"
        case .retransmitAPDUFailed:
            return "Retransmit APDU failed"
        case .swResponseLengthInvalid:
            return "SW response length invalid"
        case .getDataResponseLengthInvalid:
            return "GetData response length invalid"
        case .scardDisconnectFailed:
            return "Disconnect reader - SCardDisconnect failed"
        case .scardReleaseContextFailed:
            return "SCardReleaseContext failed"
        case .cardStateEstablishContextFailed:
            return "CardState SCardEstablishContext failed"
        case .cardStateGetStatusChangeFailed:
            return "CardState SCardGetStatusChange failed"
        case .deinitReleaseContextFailed:
            return "Deinit SCardReleaseContext failed"
        case .deinitDisconnectFailed:
            return "Deinit SCardDisconnect failed"
        case .connectReaderFailed:
            return "Connect reader failed"
        case .cardStateFailed:
            return "Card state failed"
        case .sendAPDUFailed:
            return "Send APDU failed"
        case .getAPDUResponseDataFailed:
            return "Get APDU response data failed"
        case .disconnectReaderFailed:
            return "Disconnect reader failed"
        case .deinitFailed:
            return "Deinit failed"
            
        // GDM Activation
        case .appIDNotGenerated:
            return "AppID not generated"
        case .gdmNotActivated:
            return "GDM is not activated"
            
        // Custom APDU Operation Errors
        case .selectMFFailed:
            return "Failed to select Master File (MF)"
        case .selectDFFailed:
            return "Failed to select Dedicated File (DF)"
        case .selectCEFFailed:
            return "Failed to select Certificate File (CEF)"
        case .readBinaryFailed:
            return "Failed to read binary data"
        case .mseRestoreFailed:
            return "MSE RESTORE command failed"
        case .verifyPINFailed:
            return "PIN verification failed"
        case .signOperationFailed:
            return "Sign operation failed"
        case .encryptOperationFailed:
            return "Encrypt operation failed"
        case .decryptOperationFailed:
            return "Decrypt operation failed"
        case .getSerialNumberFailed:
            return "Failed to get serial number"
        case .noResponse:
            return "No response from token"
        case .invalidResponse:
            return "Invalid response from token"
        case .operationTimeout:
            return "Operation timeout"
        case .cardNotPresent:
            return "Card not present in reader"
        case .sessionBeginFailed:
            return "Failed to begin session with token"
        }
    }
}

/// APDU Status Word to GDM Error Code Mapping
struct APDUStatusWord {
    let sw1: UInt8
    let sw2: UInt8
    
    /// Convert APDU status word to GDM error
    func toGDMError() -> NSError {
        let statusCode = (Int(sw1) << 8) | Int(sw2)
        
        // Success
        if sw1 == 0x90 && sw2 == 0x00 {
            return createError(.success)
        }
        
        // Common APDU errors
        switch (sw1, sw2) {
        // Warning conditions
        case (0x62, 0x00):
            return createError(.invalidResponse, "No information given")
        case (0x62, 0x81):
            return createError(.invalidResponse, "Part of returned data may be corrupted")
        case (0x62, 0x82):
            return createError(.invalidResponse, "End of file reached before reading Le bytes")
        case (0x62, 0x83):
            return createError(.invalidResponse, "Selected file invalidated")
        case (0x62, 0x84):
            return createError(.invalidResponse, "FCI not formatted")
            
        // Execution errors
        case (0x63, 0x00):
            return createError(.verifyPINFailed, "Verification failed")
        case (0x63, 0xC0...0xCF):
            let retriesLeft = sw2 & 0x0F
            return createError(.verifyPINFailed, "Verification failed, \(retriesLeft) retries left")
            
        // Checking errors
        case (0x64, 0x00):
            return createError(.invalidResponse, "Execution error")
        case (0x65, 0x00):
            return createError(.invalidResponse, "No precise diagnosis")
        case (0x65, 0x81):
            return createError(.invalidResponse, "Memory failure")
            
        // Wrong length
        case (0x67, 0x00):
            return createError(.invalidResponse, "Wrong length")
            
        // Functions in CLA not supported
        case (0x68, 0x00):
            return createError(.invalidCommand, "No information given")
        case (0x68, 0x81):
            return createError(.invalidCommand, "Logical channel not supported")
        case (0x68, 0x82):
            return createError(.invalidCommand, "Secure messaging not supported")
            
        // Command not allowed
        case (0x69, 0x00):
            return createError(.invalidCommand, "No information given")
        case (0x69, 0x81):
            return createError(.invalidCommand, "Command incompatible with file structure")
        case (0x69, 0x82):
            return createError(.tokenLoginFailed, "Security status not satisfied")
        case (0x69, 0x83):
            return createError(.verifyPINFailed, "Authentication method blocked")
        case (0x69, 0x84):
            return createError(.invalidResponse, "Referenced data invalidated")
        case (0x69, 0x85):
            return createError(.invalidCommand, "Conditions of use not satisfied")
        case (0x69, 0x86):
            return createError(.invalidCommand, "Command not allowed (no current EF)")
        case (0x69, 0x87):
            return createError(.invalidCommand, "Expected SM data objects missing")
        case (0x69, 0x88):
            return createError(.invalidCommand, "SM data objects incorrect")
            
        // Wrong parameters
        case (0x6A, 0x00):
            return createError(.invalidCommand, "No information given")
        case (0x6A, 0x80):
            return createError(.invalidCertificateData, "Incorrect parameters in data field")
        case (0x6A, 0x81):
            return createError(.invalidCommand, "Function not supported")
        case (0x6A, 0x82):
            return createError(.selectCEFFailed, "File not found")
        case (0x6A, 0x83):
            return createError(.invalidCommand, "Record not found")
        case (0x6A, 0x84):
            return createError(.invalidResponse, "Not enough memory space")
        case (0x6A, 0x85):
            return createError(.invalidCommand, "Lc inconsistent with TLV structure")
        case (0x6A, 0x86):
            return createError(.invalidCommand, "Incorrect parameters P1-P2")
        case (0x6A, 0x87):
            return createError(.invalidCommand, "Lc inconsistent with P1-P2")
        case (0x6A, 0x88):
            return createError(.invalidCommand, "Referenced data not found")
            
        // Wrong parameters P1-P2
        case (0x6B, 0x00):
            return createError(.invalidCommand, "Wrong parameters P1-P2")
            
        // Instruction code not supported
        case (0x6D, 0x00):
            return createError(.invalidCommand, "Instruction code not supported or invalid")
            
        // Class not supported
        case (0x6E, 0x00):
            return createError(.invalidCommand, "Class not supported")
            
        // No precise diagnosis
        case (0x6F, 0x00):
            return createError(.exceptionInProcessing, "No precise diagnosis")
            
        default:
            return createError(.invalidResponse, "Unknown status word: \(String(format: "%02X %02X", sw1, sw2))")
        }
    }
    
    /// Create NSError from GDM error code
    private func createError(_ code: GDMErrorCode, _ additionalInfo: String? = nil) -> NSError {
        var userInfo: [String: Any] = [
            NSLocalizedDescriptionKey: code.description,
            "statusWord": String(format: "%02X%02X", sw1, sw2),
            "errorCode": code.rawValue
        ]
        
        if let info = additionalInfo {
            userInfo[NSLocalizedFailureReasonErrorKey] = info
        }
        
        return NSError(domain: GDMErrorDomain, code: code.rawValue, userInfo: userInfo)
    }
}

/// Helper extension to create GDM errors easily
extension NSError {
    /// Create a GDM error with code and optional additional info
    static func gdmError(_ code: GDMErrorCode, additionalInfo: String? = nil) -> NSError {
        var userInfo: [String: Any] = [
            NSLocalizedDescriptionKey: code.description,
            "errorCode": code.rawValue
        ]
        
        if let info = additionalInfo {
            userInfo[NSLocalizedFailureReasonErrorKey] = info
        }
        
        return NSError(domain: GDMErrorDomain, code: code.rawValue, userInfo: userInfo)
    }
    
    /// Create a GDM error from APDU status word
    static func gdmError(sw1: UInt8, sw2: UInt8) -> NSError {
        return APDUStatusWord(sw1: sw1, sw2: sw2).toGDMError()
    }
}
