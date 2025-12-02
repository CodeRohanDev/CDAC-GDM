import Foundation
import Network

/// WebSocket Server for GDM API v1.5
/// Listens on port 5090 for client connections
/// URL: ws://localhost:5090/GDM
class WebSocketServer {
    
    // MARK: - Properties
    
    private var listener: NWListener?
    private var connections: [UUID: WebSocketConnection] = [:]
    private let port: UInt16
    private let queue = DispatchQueue(label: "com.gdm.websocket.server")
    
    weak var delegate: WebSocketServerDelegate?
    
    // MARK: - Initialization
    
    init(port: UInt16 = 5090) {
        self.port = port
    }
    
    // MARK: - Server Control
    
    /// Start the WebSocket server
    func start() throws {
        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        
        // Configure WebSocket options
        let wsOptions = NWProtocolWebSocket.Options()
        wsOptions.autoReplyPing = true
        parameters.defaultProtocolStack.applicationProtocols.insert(wsOptions, at: 0)
        
        do {
            listener = try NWListener(using: parameters, on: NWEndpoint.Port(integerLiteral: port))
        } catch {
            throw WebSocketServerError.failedToStart(error)
        }
        
        listener?.stateUpdateHandler = { [weak self] state in
            self?.handleStateUpdate(state)
        }
        
        listener?.newConnectionHandler = { [weak self] connection in
            self?.handleNewConnection(connection)
        }
        
        listener?.start(queue: queue)
        
        print("✅ WebSocket server started on port \(port)")
        print("📡 Listening at: ws://localhost:\(port)/GDM")
    }
    
    /// Stop the WebSocket server
    func stop() {
        listener?.cancel()
        listener = nil
        
        // Close all connections
        for (_, connection) in connections {
            connection.close()
        }
        connections.removeAll()
        
        print("🛑 WebSocket server stopped")
    }
    
    // MARK: - Connection Management
    
    private func handleNewConnection(_ nwConnection: NWConnection) {
        let id = UUID()
        let connection = WebSocketConnection(id: id, connection: nwConnection)
        
        connection.delegate = self
        connections[id] = connection
        
        connection.start()
        
        print("🔌 New connection: \(id)")
        delegate?.webSocketServer(self, didAcceptConnection: connection)
    }
    
    private func removeConnection(_ id: UUID) {
        if let connection = connections.removeValue(forKey: id) {
            connection.close()
            print("❌ Connection closed: \(id)")
            delegate?.webSocketServer(self, didCloseConnection: connection)
        }
    }
    
    // MARK: - State Handling
    
    private func handleStateUpdate(_ state: NWListener.State) {
        switch state {
        case .ready:
            print("✅ WebSocket server ready")
            delegate?.webSocketServerDidStart(self)
            
        case .failed(let error):
            print("❌ WebSocket server failed: \(error)")
            delegate?.webSocketServer(self, didFailWithError: .listenerFailed(error))
            
        case .cancelled:
            print("🛑 WebSocket server cancelled")
            delegate?.webSocketServerDidStop(self)
            
        default:
            break
        }
    }
    
    // MARK: - Broadcasting
    
    /// Send data to all connected clients
    func broadcast(_ data: Data) {
        for (_, connection) in connections {
            connection.send(data)
        }
    }
    
    /// Send data to a specific connection
    func send(_ data: Data, to connectionId: UUID) {
        connections[connectionId]?.send(data)
    }
    
    /// Get a connection by ID
    func getConnection(_ connectionId: UUID) -> WebSocketConnection? {
        return connections[connectionId]
    }
    
    // MARK: - Connection Info
    
    var activeConnectionCount: Int {
        return connections.count
    }
    
    var isRunning: Bool {
        return listener?.state == .ready
    }
}

// MARK: - WebSocketConnectionDelegate

extension WebSocketServer: WebSocketConnectionDelegate {
    func webSocketConnection(_ connection: WebSocketConnection, didReceive data: Data) {
        delegate?.webSocketServer(self, didReceiveData: data, from: connection)
    }
    
    func webSocketConnection(_ connection: WebSocketConnection, didReceive text: String) {
        delegate?.webSocketServer(self, didReceiveText: text, from: connection)
    }
    
    func webSocketConnectionDidClose(_ connection: WebSocketConnection) {
        removeConnection(connection.id)
    }
    
    func webSocketConnection(_ connection: WebSocketConnection, didFailWithError error: Error) {
        print("❌ Connection \(connection.id) error: \(error)")
        removeConnection(connection.id)
    }
}

// MARK: - WebSocketServerDelegate

protocol WebSocketServerDelegate: AnyObject {
    func webSocketServerDidStart(_ server: WebSocketServer)
    func webSocketServerDidStop(_ server: WebSocketServer)
    func webSocketServer(_ server: WebSocketServer, didFailWithError error: WebSocketServerError)
    func webSocketServer(_ server: WebSocketServer, didAcceptConnection connection: WebSocketConnection)
    func webSocketServer(_ server: WebSocketServer, didCloseConnection connection: WebSocketConnection)
    func webSocketServer(_ server: WebSocketServer, didReceiveData data: Data, from connection: WebSocketConnection)
    func webSocketServer(_ server: WebSocketServer, didReceiveText text: String, from connection: WebSocketConnection)
}

// MARK: - Errors

enum WebSocketServerError: Error {
    case failedToStart(Error)
    case listenerFailed(Error)
    case invalidPort
    
    var localizedDescription: String {
        switch self {
        case .failedToStart(let error):
            return "Failed to start WebSocket server: \(error.localizedDescription)"
        case .listenerFailed(let error):
            return "WebSocket listener failed: \(error.localizedDescription)"
        case .invalidPort:
            return "Invalid port number"
        }
    }
}
