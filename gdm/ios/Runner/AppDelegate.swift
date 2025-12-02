import Flutter
import UIKit
import CryptoTokenKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var urlChannel: FlutterMethodChannel?
  private var webSocketHandler: WebSocketHandler?
  private var flutterViewController: FlutterViewController?
  
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    
    let controller = window?.rootViewController as! FlutterViewController
    flutterViewController = controller
    
    let tokenChannel = FlutterMethodChannel(
      name: "com.example.gdm/token",
      binaryMessenger: controller.binaryMessenger
    )
    
    tokenChannel.setMethodCallHandler { [weak self] (call, result) in
      self?.handleMethodCall(call, result: result)
    }
    
    // Channel for URL handling
    urlChannel = FlutterMethodChannel(
      name: "com.example.gdm/url",
      binaryMessenger: controller.binaryMessenger
    )
    
    // Start WebSocket server for GDM API v1.5 compliance
    startWebSocketServer()
    
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
  
  // MARK: - WebSocket Server Setup
  
  private func startWebSocketServer() {
    webSocketHandler = WebSocketHandler(port: 5090)
    webSocketHandler?.delegate = self
    
    do {
      try webSocketHandler?.start()
      print("✅ WebSocket server started on port 5090")
      print("📡 URL: ws://localhost:5090/GDM")
    } catch {
      print("❌ Failed to start WebSocket server: \(error)")
    }
  }
  
  // MARK: - Method Call Handler
  
  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "testPKCS11":
      testPKCS11(result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
  
  // MARK: - PKCS#11 Test Method
  
  private func testPKCS11(result: @escaping FlutterResult) {
    if #available(iOS 16.0, *) {
      DispatchQueue.global(qos: .userInitiated).async {
        // Run basic PKCS#11 test
        PKCS11NativeTest.testInitialization()
        
        DispatchQueue.main.async {
          result(["status": "success", "message": "PKCS#11 test completed"])
        }
      }
    } else {
      result(FlutterError(code: "UNAVAILABLE", message: "iOS 16.0+ required", details: nil))
    }
  }
  
  // MARK: - URL Handling
  
  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey : Any] = [:]
  ) -> Bool {
    print("📱 Received URL: \(url.absoluteString)")
    
    // Handle URL scheme
    if url.scheme == "gdm" {
      handleGDMURL(url)
      return true
    }
    
    return super.application(app, open: url, options: options)
  }
  
  private func handleGDMURL(_ url: URL) {
    guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
      return
    }
    
    let path = components.path
    var params: [String: String] = [:]
    
    if let queryItems = components.queryItems {
      for item in queryItems {
        params[item.name] = item.value
      }
    }
    
    print("📱 GDM URL Path: \(path)")
    print("📱 GDM URL Params: \(params)")
    
    // Handle different GDM operations
    // URL format: gdm://v1/listTokens -> host="v1", path="/listTokens"
    switch path {
    case "/listTokens":
      handleListTokens(params: params)
    case "/selectToken":
      handleSelectToken(params: params)
    case "/getCertificates":
      handleGetCertificates(params: params)
    case "/getTokenStructure":
      handleGetTokenStructure(params: params)
    case "/sign":
      handleSign(params: params)
    default:
      print("⚠️ Unknown GDM operation: \(path)")
      // Send to Flutter for handling
      urlChannel?.invokeMethod("handleURL", arguments: params)
    }
  }
  
  // MARK: - GDM URL Handlers
  
  private func handleListTokens(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
        print("❌ Missing callback or requestId")
        return
    }
    
    print("🔍 Listing tokens using CryptoTokenKit...")
    
    DispatchQueue.global(qos: .userInitiated).async {
        if #available(iOS 16.0, *) {
            // Use CryptoTokenKit directly (PKCS#11 library uses PC/SC which doesn't work on iOS)
            let manager = TKSmartCardSlotManager.default
            
            guard let slotNames = manager?.slotNames, !slotNames.isEmpty else {
                print("⚠️ No smart card slots found")
                // Return empty token list
                let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokens=%5B%5D"
                DispatchQueue.main.async {
                    if let url = URL(string: callbackURL) {
                        print("✅ Calling back with empty token list")
                        UIApplication.shared.open(url, options: [:], completionHandler: nil)
                    }
                }
                return
            }
            
            print("✅ Found \(slotNames.count) slot(s): \(slotNames)")
            
            var tokens: [[String: Any]] = []
            
            for slotName in slotNames {
                print("🔍 Checking slot: \(slotName)")
                
                if let slot = manager?.slotNamed(slotName) {
                    print("✅ Slot object created")
                    
                    if let card = slot.makeSmartCard() {
                        print("✅ Smart card detected!")
                        
                        // Get token information using APDU commands
                        let semaphore = DispatchSemaphore(value: 0)
                        var tokenInfo: [String: String] = [:]
                        
                        card.beginSession { success, error in
                            if success {
                                print("✅ Card session started")
                                
                                // Step 1: Select MF (Master File) - CLA=0x00 INS=0xA4 P1=0x00 P2=0x0C Lc=0x02 DATA=3F00
                                let selectMF = Data([0x00, 0xA4, 0x00, 0x0C, 0x02, 0x3F, 0x00])
                                
                                card.transmit(selectMF) { response, error in
                                    if let response = response, response.count >= 2 {
                                        let sw1 = response[response.count - 2]
                                        let sw2 = response[response.count - 1]
                                        
                                        if sw1 == 0x90 && sw2 == 0x00 {
                                            print("✅ MF selected")
                                            
                                            // Step 2: Select Child DF=0x6F00 - CLA=0x00 INS=0xA4 P1=0x01 P2=0x0C Lc=0x02 DATA=6F00
                                            let selectDF = Data([0x00, 0xA4, 0x01, 0x0C, 0x02, 0x6F, 0x00])
                                            
                                            card.transmit(selectDF) { response2, error in
                                                if let response2 = response2, response2.count >= 2 {
                                                    let sw1_2 = response2[response2.count - 2]
                                                    let sw2_2 = response2[response2.count - 1]
                                                    
                                                    if sw1_2 == 0x90 && sw2_2 == 0x00 {
                                                        print("✅ DF 6F00 selected")
                                                        
                                                        // Step 3: Get Data for Serial Number - CLA=0x00 INS=0xCA P1=0x00 P2=0x99 Le=0xFF
                                                        let getSerial = Data([0x00, 0xCA, 0x00, 0x99, 0xFF])
                                                        
                                                        card.transmit(getSerial) { serialResponse, error in
                                                            if let serialResponse = serialResponse, serialResponse.count > 2 {
                                                                let sw1_3 = serialResponse[serialResponse.count - 2]
                                                                let sw2_3 = serialResponse[serialResponse.count - 1]
                                                                
                                                                if sw1_3 == 0x90 && sw2_3 == 0x00 {
                                                                    let serialData = serialResponse.prefix(serialResponse.count - 2)
                                                                    let serialNumber = String(data: serialData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? serialData.map { String(format: "%02X", $0) }.joined()
                                                                    tokenInfo["serialNumber"] = serialNumber
                                                                    print("📇 Serial Number: \(serialNumber)")
                                                                } else {
                                                                    print("⚠️ Get Data failed: SW=\(String(format: "%02X%02X", sw1_3, sw2_3))")
                                                                }
                                                            }
                                                            
                                                            card.endSession()
                                                            semaphore.signal()
                                                        }
                                                    } else {
                                                        print("⚠️ Failed to select DF 6F00: SW=\(String(format: "%02X%02X", sw1_2, sw2_2))")
                                                        card.endSession()
                                                        semaphore.signal()
                                                    }
                                                } else {
                                                    print("⚠️ Invalid response from select DF")
                                                    card.endSession()
                                                    semaphore.signal()
                                                }
                                            }
                                        } else {
                                            print("⚠️ Failed to select MF: SW=\(String(format: "%02X%02X", sw1, sw2))")
                                            card.endSession()
                                            semaphore.signal()
                                        }
                                    } else {
                                        print("⚠️ Invalid response from select MF")
                                        card.endSession()
                                        semaphore.signal()
                                    }
                                }
                            } else {
                                print("❌ Failed to start card session: \(error?.localizedDescription ?? "unknown")")
                                semaphore.signal()
                            }
                        }
                        
                        // Wait for card communication to complete (with timeout)
                        _ = semaphore.wait(timeout: .now() + 5.0)
                        
                        // Generate token ID
                        let tokenId = slotName.replacingOccurrences(of: " ", with: "-")
                        let serialNumber = tokenInfo["serialNumber"] ?? tokenId
                        
                        tokens.append([
                            "id": tokenId,
                            "name": "TrusToken",
                            "manufacturer": "CDAC",
                            "serialNumber": serialNumber,
                            "connectionType": "USB",
                            "isConnected": true
                        ])
                    } else {
                        print("⚠️ No card in slot: \(slotName)")
                    }
                }
            }
            
            print("✅ Total tokens found: \(tokens.count)")
            
            do {
                let jsonData = try JSONSerialization.data(withJSONObject: tokens)
                let jsonString = String(data: jsonData, encoding: .utf8) ?? "[]"
                let encodedJSON = jsonString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                
                let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokens=\(encodedJSON)"
                
                DispatchQueue.main.async {
                    if let url = URL(string: callbackURL) {
                        print("✅ Calling back with \(tokens.count) token(s)")
                        UIApplication.shared.open(url, options: [:], completionHandler: nil)
                    }
                }
            } catch {
                print("❌ Failed to serialize tokens: \(error)")
                self.sendErrorCallback(callback: callback, requestId: requestId, error: "Failed to serialize tokens")
            }
        } else {
            // iOS version too old
            self.sendErrorCallback(callback: callback, requestId: requestId, error: "iOS 16.0+ required")
        }
    }
}
  
  private func handleSelectToken(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"],
          let tokenId = params["tokenId"] else {
      print("❌ Missing required parameters")
      return
    }
    
    print("✅ Token selected: \(tokenId)")
    
    // Get the full token information
    DispatchQueue.global(qos: .userInitiated).async {
        if #available(iOS 16.0, *) {
            let manager = TKSmartCardSlotManager.default
            
            guard let slotNames = manager?.slotNames else {
                self.sendErrorCallback(callback: callback, requestId: requestId, error: "No slots available")
                return
            }
            
            // Find the selected token
            for slotName in slotNames {
                let slotTokenId = slotName.replacingOccurrences(of: " ", with: "-")
                
                if slotTokenId == tokenId {
                    if let slot = manager?.slotNamed(slotName),
                       let card = slot.makeSmartCard() {
                        
                        // Get serial number
                        let semaphore = DispatchSemaphore(value: 0)
                        var serialNumber = tokenId
                        
                        card.beginSession { success, error in
                            if success {
                                // Select MF
                                let selectMF = Data([0x00, 0xA4, 0x00, 0x0C, 0x02, 0x3F, 0x00])
                                card.transmit(selectMF) { response, _ in
                                    if let response = response, response.count >= 2,
                                       response[response.count - 2] == 0x90 {
                                        // Select DF
                                        let selectDF = Data([0x00, 0xA4, 0x01, 0x0C, 0x02, 0x6F, 0x00])
                                        card.transmit(selectDF) { response2, _ in
                                            if let response2 = response2, response2.count >= 2,
                                               response2[response2.count - 2] == 0x90 {
                                                // Get Serial
                                                let getSerial = Data([0x00, 0xCA, 0x00, 0x99, 0xFF])
                                                card.transmit(getSerial) { serialResponse, _ in
                                                    if let serialResponse = serialResponse, serialResponse.count > 2,
                                                       serialResponse[serialResponse.count - 2] == 0x90 {
                                                        let serialData = serialResponse.prefix(serialResponse.count - 2)
                                                        serialNumber = String(data: serialData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? serialNumber
                                                    }
                                                    card.endSession()
                                                    semaphore.signal()
                                                }
                                            } else {
                                                card.endSession()
                                                semaphore.signal()
                                            }
                                        }
                                    } else {
                                        card.endSession()
                                        semaphore.signal()
                                    }
                                }
                            } else {
                                semaphore.signal()
                            }
                        }
                        
                        _ = semaphore.wait(timeout: .now() + 5.0)
                        
                        // Create selected token object
                        let selectedToken: [String: Any] = [
                            "id": tokenId,
                            "name": "TrusToken",
                            "manufacturer": "CDAC",
                            "serialNumber": serialNumber,
                            "connectionType": "USB",
                            "isConnected": true
                        ]
                        
                        do {
                            let jsonData = try JSONSerialization.data(withJSONObject: selectedToken)
                            let jsonString = String(data: jsonData, encoding: .utf8) ?? "{}"
                            let encodedJSON = jsonString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                            
                            let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&selectedToken=\(encodedJSON)"
                            
                            DispatchQueue.main.async {
                                if let url = URL(string: callbackURL) {
                                    print("✅ Calling back with selected token: \(serialNumber)")
                                    UIApplication.shared.open(url, options: [:], completionHandler: nil)
                                }
                            }
                        } catch {
                            self.sendErrorCallback(callback: callback, requestId: requestId, error: "Failed to serialize token")
                        }
                        
                        return
                    }
                }
            }
            
            // Token not found
            self.sendErrorCallback(callback: callback, requestId: requestId, error: "Token not found")
        }
    }
  }
  
  private func handleGetTokenStructure(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
      print("❌ Missing callback or requestId")
      return
    }
    
    guard let pin = params["pin"] else {
      print("❌ Missing PIN")
      sendErrorCallback(callback: callback, requestId: requestId, error: "PIN verification required", errorCode: "PIN_REQUIRED")
      return
    }
    
    print("🔍 Exploring token structure...")
    
    DispatchQueue.global(qos: .userInitiated).async {
        if #available(iOS 16.0, *) {
            let manager = TKSmartCardSlotManager.default
            
            guard let slotNames = manager?.slotNames, !slotNames.isEmpty,
                  let slotName = slotNames.first,
                  let slot = manager?.slotNamed(slotName),
                  let card = slot.makeSmartCard() else {
                self.sendErrorCallback(callback: callback, requestId: requestId, error: "No token found")
                return
            }
            
            print("✅ Using token in slot: \(slotName)")
            
            // Explore token structure
            TokenStructureExplorer.exploreToken(card: card, pin: pin) { result in
                switch result {
                case .success(let structure):
                    print("✅ Token structure retrieved")
                    
                    do {
                        let jsonData = try JSONSerialization.data(withJSONObject: structure)
                        let jsonString = String(data: jsonData, encoding: .utf8) ?? "{}"
                        let encodedJSON = jsonString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                        
                        let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&structure=\(encodedJSON)"
                        
                        DispatchQueue.main.async {
                            if let url = URL(string: callbackURL) {
                                print("✅ Calling back with token structure")
                                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                            }
                        }
                    } catch {
                        print("❌ Failed to serialize structure: \(error)")
                        self.sendErrorCallback(callback: callback, requestId: requestId, error: "Failed to serialize structure")
                    }
                    
                case .failure(let error):
                    print("❌ Structure exploration failed: \(error.localizedDescription)")
                    self.sendErrorCallback(callback: callback, requestId: requestId, error: error.localizedDescription)
                }
            }
        } else {
            self.sendErrorCallback(callback: callback, requestId: requestId, error: "iOS 16.0+ required")
        }
    }
  }
  
  private func handleGetCertificates(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
      print("❌ Missing callback or requestId")
      return
    }
    
    guard let pin = params["pin"] else {
      print("❌ Missing PIN")
      sendErrorCallback(callback: callback, requestId: requestId, error: "PIN verification required", errorCode: "PIN_REQUIRED")
      return
    }
    
    print("📜 Getting certificates with PIN...")
    
    DispatchQueue.global(qos: .userInitiated).async {
        if #available(iOS 16.0, *) {
            let manager = TKSmartCardSlotManager.default
            
            guard let slotNames = manager?.slotNames, !slotNames.isEmpty,
                  let slotName = slotNames.first,
                  let slot = manager?.slotNamed(slotName),
                  let card = slot.makeSmartCard() else {
                self.sendErrorCallback(callback: callback, requestId: requestId, error: "No token found")
                return
            }
            
            print("✅ Using token in slot: \(slotName)")
            
            // Use PKCS#11 to find certificates
            PKCS11CertificateFinder.findCertificates(card: card, pin: pin) { result in
                // Get debug logs
                let debugLogs = PKCS11CertificateFinder.getDebugLogs()
                let debugString = debugLogs.joined(separator: " | ")
                
                switch result {
                case .success(let certificates):
                    print("✅ Retrieved \(certificates.count) certificate(s)")
                    
                    do {
                        let jsonData = try JSONSerialization.data(withJSONObject: certificates)
                        let jsonString = String(data: jsonData, encoding: .utf8) ?? "[]"
                        let encodedJSON = jsonString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                        let encodedDebug = debugString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                        
                        let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&certificates=\(encodedJSON)&debugLog=\(encodedDebug)"
                        
                        DispatchQueue.main.async {
                            if let url = URL(string: callbackURL) {
                                print("✅ Calling back with \(certificates.count) certificate(s)")
                                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                            }
                        }
                    } catch {
                        print("❌ Failed to serialize certificates: \(error)")
                        self.sendErrorCallback(callback: callback, requestId: requestId, error: "Failed to serialize certificates")
                    }
                    
                case .failure(let error):
                    print("❌ Certificate retrieval failed: \(error.localizedDescription)")
                    let encodedDebug = debugString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    self.sendErrorCallback(callback: callback, requestId: requestId, error: error.localizedDescription, errorCode: "CERT_ERROR", debugLog: encodedDebug)
                }
            }
        } else {
            self.sendErrorCallback(callback: callback, requestId: requestId, error: "iOS 16.0+ required")
        }
    }
  }
  
  private func handleSign(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
      print("❌ Missing callback or requestId")
      return
    }
    
    print("✍️ Signing data...")
    
    // TODO: Implement actual PKCS#11 signing
    sendErrorCallback(callback: callback, requestId: requestId, error: "Signing not yet implemented")
  }
  
  // MARK: - Helper Methods
  
  private func sendErrorCallback(callback: String, requestId: String, error: String, errorCode: String = "TOKEN_ERROR", debugLog: String = "") {
    let encodedError = error.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Unknown%20error"
    var callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=\(errorCode)&errorMsg=\(encodedError)"
    
    if !debugLog.isEmpty {
      callbackURL += "&debugLog=\(debugLog)"
    }
    
    DispatchQueue.main.async {
      if let url = URL(string: callbackURL) {
        print("❌ Calling back with error: \(error)")
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
      }
    }
  }
  
  deinit {
    NotificationCenter.default.removeObserver(self)
  }
}

// MARK: - WebSocketHandlerDelegate

extension AppDelegate: WebSocketHandlerDelegate {
  func webSocketHandlerDidStart(_ handler: WebSocketHandler) {
    print("✅ WebSocket handler started")
  }
  
  func webSocketHandlerDidStop(_ handler: WebSocketHandler) {
    print("🛑 WebSocket handler stopped")
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didFailWithError error: Error) {
    print("❌ WebSocket error: \(error)")
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, shouldDisplaySecretCode code: String, for session: ClientSession) {
    print("🔐 Secret code for \(session.appId): \(code)")
    // TODO: Display to user via Flutter
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didAuthenticateSession session: ClientSession) {
    print("✅ Session authenticated: \(session.appId)")
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didReceiveExecuteOperation operation: [String: Any], from session: ClientSession) {
    print("📨 Execute operation: \(operation)")
    // TODO: Handle PKCS#11 operations
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didConnect session: ClientSession) {
    print("🔌 Client connected: \(session.appId)")
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didDisconnect connection: WebSocketConnection) {
    print("🔌 Client disconnected: \(connection.id)")
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didReceiveMessage message: String, from session: WebSocketSession) {
    print("📨 Received message: \(message)")
  }
}
