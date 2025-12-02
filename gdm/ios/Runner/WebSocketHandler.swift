import Foundation

/// Simplified WebSocket Handler using JSON instead of TLV
/// This is a temporary implementation until PKCS#11 WebSocket integration is complete
class WebSocketHandler {
    
    // MARK: - Properties
    
    let server: WebSocketServer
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
    
    // MARK: - Message Handling (JSON)
    
    private func handleReceivedText(_ text: String, from connection: WebSocketConnection) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            sendError(statusCode: -501, remark: "Invalid JSON format", to: connection)
            return
        }
        
        guard let type = json["type"] as? String else {
            sendError(statusCode: -502, remark: "Missing message type", to: connection)
            return
        }
        
        do {
            switch type {
            case "pairing":
                try handlePairingResponse(json, from: connection)
            case "operation":
                try handleExecuteOperation(json, from: connection)
            case "ack":
                handleAcknowledgment(json, from: connection)
            default:
                sendError(statusCode: -502, remark: "Unknown message type", to: connection)
            }
        } catch {
            print("❌ Message handling error: \(error)")
            sendError(statusCode: -500, remark: "Internal error", to: connection)
        }
    }
    
    // MARK: - Pairing
    
    private func handlePairingResponse(_ json: [String: Any], from connection: WebSocketConnection) throws {
        guard let session = getSession(for: connection.id) else {
            sendError(statusCode: -124, remark: "Invalid session", to: connection)
            return
        }
        
        guard let appId = json["appId"] as? String,
              let secretCode = json["secretCode"] as? String,
              let securityMode = json["securityMode"] as? Int else {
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
        
        // Send success response
        sendJSON([
            "type": "pairingSuccess",
            "appId": appId,
            "statusCode": 0
        ], to: connection)
        
        delegate?.webSocketHandler(self, didAuthenticateSession: session)
    }
    
    // MARK: - Execute Operation
    
    private func handleExecuteOperation(_ json: [String: Any], from connection: WebSocketConnection) throws {
        guard let session = getSession(for: connection.id), session.isAuthenticated else {
            sendError(statusCode: -124, remark: "Not authenticated", to: connection)
            return
        }
        
        // Forward to delegate for processing
        delegate?.webSocketHandler(self, didReceiveExecuteOperation: json, from: session)
    }
    
    // MARK: - Acknowledgments
    
    private func handleAcknowledgment(_ json: [String: Any], from connection: WebSocketConnection) {
        if let ackType = json["ackType"] as? String {
            print("✅ Received acknowledgment: \(ackType)")
        }
    }
    
    // MARK: - Sending Messages (JSON)
    
    func sendPairingRequest(to connection: WebSocketConnection) {
        guard let session = getSession(for: connection.id) else { return }
        
        let message: [String: Any] = [
            "type": "pairingRequest",
            "appId": session.appId,
            "statusCode": 0,
            "gdmVersion": 2.0
        ]
        
        sendJSON(message, to: connection)
        
        // Notify delegate to display secret code
        delegate?.webSocketHandler(self, shouldDisplaySecretCode: session.secretCode, for: session)
    }
    
    func broadcastTokenDetection(
        pid: Int,
        vid: Int,
        tokenSerialNumber: String,
        slotDescription: String,
        statusCode: Int,
        eventCode: Int,
        remark: String
    ) {
        let message: [String: Any] = [
            "type": "tokenDetection",
            "pid": pid,
            "vid": vid,
            "tokenSerialNumber": tokenSerialNumber,
            "slotDescription": slotDescription,
            "statusCode": statusCode,
            "eventCode": eventCode,
            "remark": remark
        ]
        
        // Send to all authenticated sessions
        for (connectionId, session) in sessions where session.isAuthenticated {
            if let connection = server.getConnection(connectionId) {
                sendJSON(message, to: connection)
            }
        }
    }
    
    func sendError(statusCode: Int, remark: String, to connection: WebSocketConnection) {
        let message: [String: Any] = [
            "type": "error",
            "statusCode": statusCode,
            "remark": remark
        ]
        
        sendJSON(message, to: connection)
    }
    
    private func sendJSON(_ json: [String: Any], to connection: WebSocketConnection) {
        do {
            let data = try JSONSerialization.data(withJSONObject: json)
            if let text = String(data: data, encoding: .utf8) {
                connection.send(text)
            }
        } catch {
            print("❌ Failed to send JSON: \(error)")
        }
    }
    
    // MARK: - Utilities
    
    private func generateAppId() -> String {
        let bytes = (0..<18).map { _ in UInt8.random(in: 0...255) }
        let data = Data(bytes)
        return data.base64EncodedString()
    }
    
    private func generateSecretCode() -> String {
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
        let session = createSession(for: connection)
        print("🔐 Created session: \(session.appId)")
        
        sendPairingRequest(to: connection)
        
        delegate?.webSocketHandler(self, didConnect: session)
    }
    
    func webSocketServer(_ server: WebSocketServer, didCloseConnection connection: WebSocketConnection) {
        removeSession(for: connection.id)
        print("❌ Session closed: \(connection.id)")
        
        delegate?.webSocketHandler(self, didDisconnect: connection)
    }
    
    func webSocketServer(_ server: WebSocketServer, didReceiveData data: Data, from connection: WebSocketConnection) {
        // Try to convert to text
        if let text = String(data: data, encoding: .utf8) {
            handleReceivedText(text, from: connection)
        } else {
            sendError(statusCode: -501, remark: "Invalid data format", to: connection)
        }
    }
    
    func webSocketServer(_ server: WebSocketServer, didReceiveText text: String, from connection: WebSocketConnection) {
        handleReceivedText(text, from: connection)
        delegate?.webSocketHandler(self, didReceiveMessage: text, from: connection)
    }
}

// MARK: - ClientSession

class ClientSession {
    let connectionId: UUID
    let appId: String
    let secretCode: String
    var isAuthenticated: Bool = false
    var securityMode: Int = 0
    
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
    func webSocketHandler(_ handler: WebSocketHandler, didConnect session: ClientSession)
    func webSocketHandler(_ handler: WebSocketHandler, didDisconnect connection: WebSocketConnection)
    func webSocketHandler(_ handler: WebSocketHandler, didReceiveMessage message: String, from session: WebSocketSession)
}

// Make WebSocketSession typealias for compatibility
typealias WebSocketSession = WebSocketConnection
