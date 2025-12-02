import Foundation
import Network

/// Represents a single WebSocket connection to a client
class WebSocketConnection {
    
    // MARK: - Properties
    
    let id: UUID
    private let connection: NWConnection
    private let queue = DispatchQueue(label: "com.gdm.websocket.connection")
    
    weak var delegate: WebSocketConnectionDelegate?
    
    var isConnected: Bool {
        return connection.state == .ready
    }
    
    // MARK: - Initialization
    
    init(id: UUID, connection: NWConnection) {
        self.id = id
        self.connection = connection
    }
    
    // MARK: - Connection Control
    
    func start() {
        connection.stateUpdateHandler = { [weak self] state in
            self?.handleStateUpdate(state)
        }
        
        connection.start(queue: queue)
        receiveNextMessage()
    }
    
    func close() {
        connection.cancel()
    }
    
    // MARK: - Sending Data
    
    /// Send binary data to the client
    func send(_ data: Data) {
        let metadata = NWProtocolWebSocket.Metadata(opcode: .binary)
        let context = NWConnection.ContentContext(identifier: "binary", metadata: [metadata])
        
        connection.send(content: data, contentContext: context, isComplete: true, completion: .contentProcessed { [weak self] error in
            if let error = error {
                print("❌ Send error: \(error)")
                self?.delegate?.webSocketConnection(self!, didFailWithError: error)
            }
        })
    }
    
    /// Send text to the client
    func send(_ text: String) {
        guard let data = text.data(using: .utf8) else {
            print("❌ Failed to encode text as UTF-8")
            return
        }
        
        let metadata = NWProtocolWebSocket.Metadata(opcode: .text)
        let context = NWConnection.ContentContext(identifier: "text", metadata: [metadata])
        
        connection.send(content: data, contentContext: context, isComplete: true, completion: .contentProcessed { [weak self] error in
            if let error = error {
                print("❌ Send error: \(error)")
                self?.delegate?.webSocketConnection(self!, didFailWithError: error)
            }
        })
    }
    
    // MARK: - Receiving Data
    
    private func receiveNextMessage() {
        connection.receiveMessage { [weak self] (data, context, isComplete, error) in
            guard let self = self else { return }
            
            if let error = error {
                print("❌ Receive error: \(error)")
                self.delegate?.webSocketConnection(self, didFailWithError: error)
                return
            }
            
            if let data = data, !data.isEmpty {
                self.handleReceivedData(data, context: context)
            }
            
            if isComplete {
                self.delegate?.webSocketConnectionDidClose(self)
            } else {
                // Continue receiving
                self.receiveNextMessage()
            }
        }
    }
    
    private func handleReceivedData(_ data: Data, context: NWConnection.ContentContext?) {
        // Check if it's a WebSocket message
        guard let metadata = context?.protocolMetadata.first as? NWProtocolWebSocket.Metadata else {
            print("⚠️ Received data without WebSocket metadata")
            delegate?.webSocketConnection(self, didReceive: data)
            return
        }
        
        switch metadata.opcode {
        case .binary:
            delegate?.webSocketConnection(self, didReceive: data)
            
        case .text:
            if let text = String(data: data, encoding: .utf8) {
                delegate?.webSocketConnection(self, didReceive: text)
            } else {
                print("⚠️ Failed to decode text message")
            }
            
        case .cont:
            // Continuation frame (for fragmented messages)
            print("⚠️ Received continuation frame (not fully supported)")
            
        case .ping:
            // Ping is handled automatically by autoReplyPing
            print("📡 Received ping")
            
        case .pong:
            print("📡 Received pong")
            
        default:
            print("⚠️ Received unknown opcode: \(metadata.opcode)")
        }
    }
    
    // MARK: - State Handling
    
    private func handleStateUpdate(_ state: NWConnection.State) {
        switch state {
        case .ready:
            print("✅ Connection \(id) ready")
            
        case .failed(let error):
            print("❌ Connection \(id) failed: \(error)")
            delegate?.webSocketConnection(self, didFailWithError: error)
            
        case .cancelled:
            print("🛑 Connection \(id) cancelled")
            delegate?.webSocketConnectionDidClose(self)
            
        case .waiting(let error):
            print("⏳ Connection \(id) waiting: \(error)")
            
        default:
            break
        }
    }
}

// MARK: - WebSocketConnectionDelegate

protocol WebSocketConnectionDelegate: AnyObject {
    func webSocketConnection(_ connection: WebSocketConnection, didReceive data: Data)
    func webSocketConnection(_ connection: WebSocketConnection, didReceive text: String)
    func webSocketConnectionDidClose(_ connection: WebSocketConnection)
    func webSocketConnection(_ connection: WebSocketConnection, didFailWithError error: Error)
}
