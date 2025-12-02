import Foundation

/// WebSocket Handler - Integrates WebSocket server with TLV protocol
/// Manages client sessions, authentication, and message routing
class WebSocketHandler {
    
    // MARK: - Properties
    
    let server: WebSocketServer // Changed from private to internal for AppDelegate access
    private var sessions: [UUID: ClientSession] = [:]
    private let queue = DispatchQueue(label: "com.gdm.websocket.handler")
    
    weak var delegate: WebSocketHandlerDelegate?
    
    // MARK: - Initialization
    
    init(port: UInt16 = 5090) {
        self.server = WebSocketServer(port: port)
        self.server.delegate = self
    }
    
    // MARK: - Server Control
    
    func start() throws {
        try server.start()
    }
    
    func stop() {
        server.stop()
        sessions.removeAll()
    }
    
    // MARK: - Session Management
    
    private func createSession(for connection: WebSocketConnection) -> ClientSession {
        let session = ClientSession(
            connectionId: connection.id,
            appId: generateAppId(),
            secretCode: generateSecretCode()
        )
        
        sessions[connection.id] = session
        return session
    }
    
    private func getSession(for connectionId: UUID) -> ClientSession? {
        return sessions[connectionId]
    }
    
    private func removeSession(for connectionId: UUID) {
        sessions.removeValue(forKey: connectionId)
    }
    
    // MARK: - Message Handling
    
    private func handleReceivedData(_ data: Data, from connection: WebSocketConnection) {
        let parser = TLVParser()
        parser.addData(data)
        
        do {
            let packets = try parser.parsePackets()
            
            for packet in packets {
                try handlePacket(packet, from: connection)
            }
        } catch {
            print("❌ TLV parse error: \(error)")
            sendError(statusCode: -501, remark: "Invalid TLV format", to: connection)
        }
    }
    
    private func handlePacket(_ packet: TLVPacket, from connection: WebSocketConnection) throws {
        switch packet.tag {
        case .applicationPairingResponse:
            try handlePairingResponse(packet.value, from: connection)
            
        case .keyExchangeResponse:
            try handleKeyExchangeResponse(packet.value, from: connection)
            
        case .tokenDetectionAck:
            handleTokenDetectionAck(packet.value, from: connection)
            
        case .certificateAck:
            handleCertificateAck(packet.value, from: connection)
            
        case .executeOperationRequest:
            try handleExecuteOperation(packet.value, from: connection)
            
        case .readerDetectionAck:
            handleReaderDetectionAck(packet.value, from: connection)
            
        default:
            print("⚠️ Unexpected packet tag: \(packet.tag)")
            sendError(statusCode: -502, remark: "Unexpected message type", to: connection)
        }
    }
    
    // MARK: - Pairing
    
    private func handlePairingResponse(_ value: [String: Any], from connection: WebSocketConnection) throws {
        guard let session = getSession(for: connection.id) else {
            sendError(statusCode: -124, remark: "Invalid session", to: connection)
            return
        }
        
        guard let appId = value["appId"] as? String,
              let secretCode = value["secretCode"] as? String,
              let securityMode = value["securityMode"] as? Int else {
            sendError(statusCode: -125, remark: "Invalid pairing response", to: connection)
            return
        }
        
        // Verify appId and secretCode
        guard appId == session.appId, secretCode == session.secretCode else {
            sendError(statusCode: -124, remark: "Authentication failed", to: connection)
            return
        }
        
        // Update session
        session.isAuthenticated = true
        session.securityMode = securityMode
        
        print("✅ Client authenticated: \(appId)")
        
        // If Security Mode 2, initiate key exchange
        if securityMode == 2 {
            try initiateKeyExchange(for: connection)
        }
        
        delegate?.webSocketHandler(self, didAuthenticateSession: session)
    }
    
    // MARK: - Key Exchange
    
    private func initiateKeyExchange(for connection: WebSocketConnection) throws {
        // TODO: Implement ECDH key generation in Phase 3
        // For now, send a placeholder
        let data = try TLVEncoder.createKeyExchangeRequest(
            serverPublicKey: "PLACEHOLDER_PUBLIC_KEY",
            statusCode: 0
        )
        
        connection.send(data)
    }
    
    private func handleKeyExchangeResponse(_ value: [String: Any], from connection: WebSocketConnection) throws {
        guard let session = getSession(for: connection.id) else {
            sendError(statusCode: -124, remark: "Invalid session", to: connection)
            return
        }
        
        guard let clientPublicKey = value["clientPublicKey"] as? String else {
            sendError(statusCode: -185, remark: "Invalid key exchange response", to: connection)
            return
        }
        
        // TODO: Implement ECDH shared secret computation in Phase 3
        session.clientPublicKey = clientPublicKey
        
        print("✅ Key exchange completed for: \(session.appId)")
    }
    
    // MARK: - Execute Operation
    
    private func handleExecuteOperation(_ value: [String: Any], from connection: WebSocketConnection) throws {
        guard let session = getSession(for: connection.id), session.isAuthenticated else {
            sendError(statusCode: -124, remark: "Not authenticated", to: connection)
            return
        }
        
        // Forward to delegate for processing
        delegate?.webSocketHandler(self, didReceiveExecuteOperation: value, from: session)
    }
    
    // MARK: - Acknowledgments
    
    private func handleTokenDetectionAck(_ value: [String: Any], from connection: WebSocketConnection) {
        print("✅ Token detection acknowledged")
    }
    
    private func handleCertificateAck(_ value: [String: Any], from connection: WebSocketConnection) {
        print("✅ Certificate event acknowledged")
    }
    
    private func handleReaderDetectionAck(_ value: [String: Any], from connection: WebSocketConnection) {
        print("✅ Reader detection acknowledged")
    }
    
    // MARK: - Sending Events
    
    /// Send Application Pairing Request to a new connection
    func sendPairingRequest(to connection: WebSocketConnection) {
        guard let session = getSession(for: connection.id) else { return }
        
        do {
            let data = try TLVEncoder.createPairingRequest(
                appId: session.appId,
                statusCode: 0,
                gdmVersion: 2.0
            )
            
            connection.send(data)
            
            // Notify delegate to display secret code
            delegate?.webSocketHandler(self, shouldDisplaySecretCode: session.secretCode, for: session)
            
        } catch {
            print("❌ Failed to send pairing request: \(error)")
        }
    }
    
    /// Broadcast token detection event to all authenticated clients
    func broadcastTokenDetection(
        pid: Int,
        vid: Int,
        tokenSerialNumber: String,
        slotDescription: String,
        statusCode: Int,
        eventCode: Int,
        remark: String
    ) {
        do {
            let data = try TLVEncoder.createTokenDetectionEvent(
                pid: pid,
                vid: vid,
                tokenSerialNumber: tokenSerialNumber,
                slotDescription: slotDescription,
                statusCode: statusCode,
                eventCode: eventCode,
                remark: remark
            )
            
            // Send to all authenticated sessions
            for (connectionId, session) in sessions where session.isAuthenticated {
                server.send(data, to: connectionId)
            }
        } catch {
            print("❌ Failed to broadcast token detection: \(error)")
        }
    }
    
    /// Send certificate event to a specific connection
    func sendCertificateEvent(
        tokenSerialNumber: String,
        slotDescription: String,
        certificates: [[String: Any]],
        statusCode: Int,
        remark: String,
        to connectionId: UUID
    ) {
        do {
            let data = try TLVEncoder.createCertificateEvent(
                tokenSerialNumber: tokenSerialNumber,
                slotDescription: slotDescription,
                certificates: certificates,
                statusCode: statusCode,
                remark: remark
            )
            
            server.send(data, to: connectionId)
        } catch {
            print("❌ Failed to send certificate event: \(error)")
        }
    }
    
    /// Send error message to a connection
    func sendError(statusCode: Int, remark: String, to connection: WebSocketConnection) {
        do {
            let data = try TLVEncoder.createErrorMessage(statusCode: statusCode, remark: remark)
            connection.send(data)
        } catch {
            print("❌ Failed to send error message: \(error)")
        }
    }
    
    // MARK: - Utilities
    
    private func generateAppId() -> String {
        // Generate 24-character Base64 string
        let bytes = (0..<18).map { _ in UInt8.random(in: 0...255) }
        let data = Data(bytes)
        return data.base64EncodedString()
    }
    
    private func generateSecretCode() -> String {
        // Generate 4-digit code
        return String(format: "%04d", Int.random(in: 0...9999))
    }
}

// MARK: - WebSocketServerDelegate

extension WebSocketHandler: WebSocketServerDelegate {
    func webSocketServerDidStart(_ server: WebSocketServer) {
        print("✅ WebSocket handler ready")
        delegate?.webSocketHandlerDidStart(self)
    }
    
    func webSocketServerDidStop(_ server: WebSocketServer) {
        print("🛑 WebSocket handler stopped")
        delegate?.webSocketHandlerDidStop(self)
    }
    
    func webSocketServer(_ server: WebSocketServer, didFailWithError error: WebSocketServerError) {
        print("❌ WebSocket handler error: \(error)")
        delegate?.webSocketHandler(self, didFailWithError: error)
    }
    
    func webSocketServer(_ server: WebSocketServer, didAcceptConnection connection: WebSocketConnection) {
        // Create session and send pairing request
        let session = createSession(for: connection)
        print("🔐 Created session: \(session.appId)")
        
        sendPairingRequest(to: connection)
    }
    
    func webSocketServer(_ server: WebSocketServer, didCloseConnection connection: WebSocketConnection) {
        removeSession(for: connection.id)
        print("❌ Session closed: \(connection.id)")
    }
    
    func webSocketServer(_ server: WebSocketServer, didReceiveData data: Data, from connection: WebSocketConnection) {
        handleReceivedData(data, from: connection)
    }
    
    func webSocketServer(_ server: WebSocketServer, didReceiveText text: String, from connection: WebSocketConnection) {
        print("⚠️ Received text message (expected binary TLV): \(text)")
    }
}

// MARK: - ClientSession

class ClientSession {
    let connectionId: UUID
    let appId: String
    let secretCode: String
    var isAuthenticated: Bool = false
    var securityMode: Int = 0
    var clientPublicKey: String?
    
    init(connectionId: UUID, appId: String, secretCode: String) {
        self.connectionId = connectionId
        self.appId = appId
        self.secretCode = secretCode
    }
}

// MARK: - WebSocketHandlerDelegate

protocol WebSocketHandlerDelegate: AnyObject {
    func webSocketHandlerDidStart(_ handler: WebSocketHandler)
    func webSocketHandlerDidStop(_ handler: WebSocketHandler)
    func webSocketHandler(_ handler: WebSocketHandler, didFailWithError error: Error)
    func webSocketHandler(_ handler: WebSocketHandler, shouldDisplaySecretCode code: String, for session: ClientSession)
    func webSocketHandler(_ handler: WebSocketHandler, didAuthenticateSession session: ClientSession)
    func webSocketHandler(_ handler: WebSocketHandler, didReceiveExecuteOperation operation: [String: Any], from session: ClientSession)
}
