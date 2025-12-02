import Flutter
import UIKit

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
    
    // Start token detection monitoring
    startTokenDetectionMonitoring()
    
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
  
  // MARK: - Token Detection Monitoring
  
  private func startTokenDetectionMonitoring() {
    // Monitor token detection events
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleTokenConnected(_:)),
      name: NSNotification.Name("TokenConnected"),
      object: nil
    )
    
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleTokenDisconnected(_:)),
      name: NSNotification.Name("TokenDisconnected"),
      object: nil
    )
  }
  
  @objc private func handleTokenConnected(_ notification: Notification) {
    guard let userInfo = notification.userInfo,
          let tokenInfo = userInfo["token"] as? [String: Any] else {
      return
    }
    
    // Broadcast token detection event via WebSocket
    let pid = tokenInfo["pid"] as? Int ?? 0
    let vid = tokenInfo["vid"] as? Int ?? 0
    let serialNumber = tokenInfo["serialNumber"] as? String ?? ""
    let slotDescription = tokenInfo["slotDescription"] as? String ?? ""
    
    webSocketHandler?.broadcastTokenDetection(
      pid: pid,
      vid: vid,
      tokenSerialNumber: serialNumber,
      slotDescription: slotDescription,
      statusCode: 0,
      eventCode: 1, // 1 = Connected
      remark: "Device is registered and active"
    )
  }
  
  @objc private func handleTokenDisconnected(_ notification: Notification) {
    guard let userInfo = notification.userInfo,
          let tokenInfo = userInfo["token"] as? [String: Any] else {
      return
    }
    
    // Broadcast token removal event via WebSocket
    let pid = tokenInfo["pid"] as? Int ?? 0
    let vid = tokenInfo["vid"] as? Int ?? 0
    let serialNumber = tokenInfo["serialNumber"] as? String ?? ""
    let slotDescription = tokenInfo["slotDescription"] as? String ?? ""
    
    webSocketHandler?.broadcastTokenDetection(
      pid: pid,
      vid: vid,
      tokenSerialNumber: serialNumber,
      slotDescription: slotDescription,
      statusCode: 0,
      eventCode: 2, // 2 = Removed
      remark: "Device removed"
    )
  }
  
  deinit {
    NotificationCenter.default.removeObserver(self)
    webSocketHandler?.stop()
  }
  
  // Handle URL scheme - this is called BEFORE app UI appears
  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey : Any] = [:]
  ) -> Bool {
    
    // Parse URL immediately
    guard url.scheme == "gdm",
          url.host == "v1" else {
      return false
    }
    
    let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
    guard let queryItems = components?.queryItems else {
      return false
    }
    
    var params: [String: String] = [:]
    for item in queryItems {
      if let value = item.value {
        params[item.name] = value
      }
    }
    
    // Handle different endpoints
    switch url.path {
    case "/listTokens":
      handleListTokens(params: params)
      return true
      
    case "/selectToken":
      handleSelectToken(params: params)
      return true
      
    case "/getCertificates":
      handleGetCertificates(params: params)
      return true
      
    case "/verifyPIN":
      handleVerifyPIN(params: params)
      return true
      
    case "/getSerialNumber":
      handleGetSerialNumber(params: params)
      return true
      
    case "/perform":
      guard let operation = params["op"],
            let requestId = params["requestId"],
            let callback = params["callback"],
            let dataString = params["data"] else {
        return false
      }
      
      processRequestInBackground(
        operation: operation,
        requestId: requestId,
        callback: callback,
        data: dataString,
        requiresConfirmation: params["confirm"] == "true"
      )
      return true
      
    default:
      return false
    }
  }
  
  // Handle token list request
  private func handleListTokens(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
      return
    }
    
    DispatchQueue.global(qos: .userInitiated).async {
      let tokenService = TokenDetectionService.shared
      let tokens = tokenService.getAvailableTokens()
      
      var callbackURL: String
      if let tokensJSON = tokenService.getTokensAsJSON() {
        let encodedJSON = tokensJSON.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokens=\(encodedJSON)"
      } else {
        callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=NO_TOKENS&errorMsg=No%20tokens%20found"
      }
      
      DispatchQueue.main.async {
        if let url = URL(string: callbackURL) {
          UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
      }
    }
  }
  
  // Handle token selection
  private func handleSelectToken(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"],
          let tokenId = params["tokenId"] else {
      return
    }
    
    DispatchQueue.global(qos: .userInitiated).async {
      let tokenService = TokenDetectionService.shared
      let success = tokenService.selectToken(id: tokenId)
      
      var callbackURL: String
      if success {
        if let selectedToken = tokenService.getSelectedToken(),
           let tokenJSON = try? JSONEncoder().encode(selectedToken),
           let tokenString = String(data: tokenJSON, encoding: .utf8) {
          let encodedJSON = tokenString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
          callbackURL = "\(callback)?status=ok&requestId=\(requestId)&selectedToken=\(encodedJSON)"
        } else {
          callbackURL = "\(callback)?status=ok&requestId=\(requestId)&message=Token%20selected"
        }
      } else {
        callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=INVALID_TOKEN&errorMsg=Token%20not%20found"
      }
      
      DispatchQueue.main.async {
        if let url = URL(string: callbackURL) {
          UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
      }
    }
  }
  
  // Handle get certificates request
  private func handleGetCertificates(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
      return
    }
    
    // Check if PKCS#11 mode is requested
    let usePKCS11 = params["pkcs11"] == "true"
    
    if #available(iOS 16.0, *), usePKCS11 {
      handleGetCertificatesWithPKCS11(callback: callback, requestId: requestId)
    } else {
      handleGetCertificatesLegacy(callback: callback, requestId: requestId)
    }
  }
  
  // Legacy certificate handling (existing method)
  private func handleGetCertificatesLegacy(callback: String, requestId: String) {
    DispatchQueue.global(qos: .userInitiated).async {
      let tokenService = UsbTokenService.shared
      
      if !tokenService.connect() {
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=TOKEN_NOT_CONNECTED&errorMsg=Token%20not%20connected"
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
        return
      }
      
      if let certificates = tokenService.getCertificates() {
        tokenService.disconnect()
        
        if let certificatesJSON = try? JSONSerialization.data(withJSONObject: certificates, options: []),
           let certificatesString = String(data: certificatesJSON, encoding: .utf8) {
          let encodedJSON = certificatesString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
          let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&certificates=\(encodedJSON)"
          
          DispatchQueue.main.async {
            if let url = URL(string: callbackURL) {
              UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
          }
        }
      } else {
        tokenService.disconnect()
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=NO_CERTIFICATES&errorMsg=No%20certificates%20found"
        
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
      }
    }
  }
  
  // PKCS#11-style certificate handling
  @available(iOS 16.0, *)
  private func handleGetCertificatesWithPKCS11(callback: String, requestId: String) {
    print("📜 Using PKCS#11-style abstraction")
    
    DispatchQueue.global(qos: .userInitiated).async {
      let tokenService = UsbTokenService.shared
      
      // Connect to get token ID
      if !tokenService.connect() {
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=CONNECTION_FAILED&errorMsg=Failed%20to%20connect%20to%20token"
        
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
        return
      }
      
      guard let tokenId = tokenService.connectedTokenId else {
        tokenService.disconnect()
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=NO_TOKEN_ID&errorMsg=No%20token%20ID%20available"
        
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
        return
      }
      
      // Use PKCS#11 abstraction
      let token = PKCS11Token(tokenId: tokenId, watcher: nil)
      
      guard case .success(let session) = token.openSession() else {
        tokenService.disconnect()
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=SESSION_FAILED&errorMsg=Failed%20to%20open%20PKCS11%20session"
        
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
        return
      }
      
      token.findCertificates(session: session) { result in
        // Cleanup
        token.closeSession(session)
        tokenService.disconnect()
        
        switch result {
        case .success(let certificates):
          print("✅ PKCS#11: Found \(certificates.count) certificates")
          
          // Convert PKCS11Certificate to dictionary format with PEM
          let certificatesDict = certificates.map { cert in
            // Create PEM format
            let base64Cert = cert.derData.base64EncodedString()
            let pemCert = self.formatAsPEM(base64Cert)
            
            return [
              "subject": cert.subject,
              "issuer": cert.issuer,
              "serialNumber": cert.serialNumber,
              "keyUsage": cert.certificateType.rawValue,
              "fileId": cert.id,
              "size": cert.derData.count,
              "certValue": cert.derData.base64EncodedString(),
              "certPem": pemCert
            ]
          }
          
          if let certificatesJSON = try? JSONSerialization.data(withJSONObject: certificatesDict, options: []),
             let certificatesString = String(data: certificatesJSON, encoding: .utf8) {
            let encodedJSON = certificatesString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&certificates=\(encodedJSON)&method=pkcs11"
            
            DispatchQueue.main.async {
              if let url = URL(string: callbackURL) {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
              }
            }
          }
          
        case .failure(let error):
          print("❌ PKCS#11: Failed to get certificates: \(error.localizedDescription)")
          let errorMsg = error.localizedDescription.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Unknown%20error"
          let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=PKCS11_ERROR&errorMsg=\(errorMsg)"
          
          DispatchQueue.main.async {
            if let url = URL(string: callbackURL) {
              UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
          }
        }
      }
    }
  }
  
  // Handle PIN verification request
  private func handleVerifyPIN(params: [String: String]) {
    print("🔑 handleVerifyPIN called")
    guard let callback = params["callback"],
          let requestId = params["requestId"],
          let pin = params["pin"] else {
      print("❌ Missing parameters for PIN verification")
      return
    }
    
    print("📝 Callback: \(callback)")
    print("📝 RequestId: \(requestId)")
    print("📝 PIN length: \(pin.count)")
    
    DispatchQueue.global(qos: .userInitiated).async {
      let tokenService = UsbTokenService.shared
      
      print("🔌 Attempting to connect to token...")
      if !tokenService.connect() {
        print("❌ Token connection failed")
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=TOKEN_NOT_CONNECTED&errorMsg=Token%20not%20connected"
        print("📤 Sending error callback: \(callbackURL)")
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
        return
      }
      
      print("✅ Token connected")
      
      // Verify PIN with token
      if let tokenId = tokenService.connectedTokenId {
        if #available(iOS 16.0, *) {
          var pinVerified = false
          var errorMessage = ""
          let semaphore = DispatchSemaphore(value: 0)
          
          CCIDTokenService.shared.performOperation(tokenID: tokenId, operation: "verifyPIN", data: pin.data(using: .utf8) ?? Data()) { result in
            switch result {
            case .success:
              pinVerified = true
            case .failure(let error):
              errorMessage = error.localizedDescription
            }
            semaphore.signal()
          }
          
          _ = semaphore.wait(timeout: .now() + 10)
          
          tokenService.disconnect()
          
          if pinVerified {
            print("✅ PIN verified successfully")
            let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&verified=true"
            print("📤 Sending success callback: \(callbackURL)")
            DispatchQueue.main.async {
              if let url = URL(string: callbackURL) {
                print("🚀 Opening callback URL...")
                UIApplication.shared.open(url, options: [:]) { success in
                  print(success ? "✅ Callback URL opened successfully" : "❌ Failed to open callback URL")
                }
              }
            }
          } else {
            print("❌ PIN verification failed: \(errorMessage)")
            let encodedError = errorMessage.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Unknown%20error"
            let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=PIN_VERIFICATION_FAILED&errorMsg=\(encodedError)"
            print("📤 Sending error callback: \(callbackURL)")
            DispatchQueue.main.async {
              if let url = URL(string: callbackURL) {
                print("🚀 Opening callback URL...")
                UIApplication.shared.open(url, options: [:]) { success in
                  print(success ? "✅ Callback URL opened successfully" : "❌ Failed to open callback URL")
                }
              }
            }
          }
        } else {
          tokenService.disconnect()
          let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=IOS_VERSION&errorMsg=iOS%2016%2B%20required"
          DispatchQueue.main.async {
            if let url = URL(string: callbackURL) {
              UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
          }
        }
      } else {
        tokenService.disconnect()
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=NO_TOKEN_ID&errorMsg=Token%20ID%20not%20found"
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
      }
    }
  }
  
  // Handle get serial number request
  private func handleGetSerialNumber(params: [String: String]) {
    print("🔢 handleGetSerialNumber called")
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
      print("❌ Missing parameters for serial number retrieval")
      return
    }
    
    print("📝 Callback: \(callback)")
    print("📝 RequestId: \(requestId)")
    
    DispatchQueue.global(qos: .userInitiated).async {
      let tokenService = UsbTokenService.shared
      
      print("🔌 Attempting to connect to token...")
      if !tokenService.connect() {
        print("❌ Token connection failed")
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=TOKEN_NOT_CONNECTED&errorMsg=Token%20not%20connected"
        print("📤 Sending error callback: \(callbackURL)")
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
        return
      }
      
      print("✅ Token connected")
      
      // Get serial number from token
      if let tokenId = tokenService.connectedTokenId {
        if #available(iOS 16.0, *) {
          var serialNumber = ""
          var errorMessage = ""
          let semaphore = DispatchSemaphore(value: 0)
          
          CCIDTokenService.shared.performOperation(tokenID: tokenId, operation: "getSerialNumber", data: Data()) { result in
            switch result {
            case .success(let data):
              serialNumber = String(data: data, encoding: .utf8) ?? ""
            case .failure(let error):
              errorMessage = error.localizedDescription
            }
            semaphore.signal()
          }
          
          _ = semaphore.wait(timeout: .now() + 10)
          
          tokenService.disconnect()
          
          if !serialNumber.isEmpty {
            print("✅ Serial number retrieved: \(serialNumber)")
            let encodedSerial = serialNumber.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&serialNumber=\(encodedSerial)"
            print("📤 Sending success callback: \(callbackURL)")
            DispatchQueue.main.async {
              if let url = URL(string: callbackURL) {
                print("🚀 Opening callback URL...")
                UIApplication.shared.open(url, options: [:]) { success in
                  print(success ? "✅ Callback URL opened successfully" : "❌ Failed to open callback URL")
                }
              }
            }
          } else {
            print("❌ Serial number retrieval failed: \(errorMessage)")
            let encodedError = errorMessage.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Unknown%20error"
            let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=SERIAL_NUMBER_FAILED&errorMsg=\(encodedError)"
            print("📤 Sending error callback: \(callbackURL)")
            DispatchQueue.main.async {
              if let url = URL(string: callbackURL) {
                print("🚀 Opening callback URL...")
                UIApplication.shared.open(url, options: [:]) { success in
                  print(success ? "✅ Callback URL opened successfully" : "❌ Failed to open callback URL")
                }
              }
            }
          }
        } else {
          tokenService.disconnect()
          let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=IOS_VERSION&errorMsg=iOS%2016%2B%20required"
          DispatchQueue.main.async {
            if let url = URL(string: callbackURL) {
              UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
          }
        }
      } else {
        tokenService.disconnect()
        let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=NO_TOKEN_ID&errorMsg=Token%20ID%20not%20found"
        DispatchQueue.main.async {
          if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
        }
      }
    }
  }
  
  // Process request in background (before showing UI)
  private func processRequestInBackground(
    operation: String,
    requestId: String,
    callback: String,
    data: String,
    requiresConfirmation: Bool
  ) {
    
    // If confirmation required, show UI
    if requiresConfirmation {
      // Send to Flutter for UI confirmation
      DispatchQueue.main.async { [weak self] in
        self?.urlChannel?.invokeMethod("handleURL", arguments: [
          "operation": operation,
          "requestId": requestId,
          "callback": callback,
          "data": data
        ])
      }
      return
    }
    
    // Process immediately without UI
    print("🔄 Processing request in background: \(operation)")
    print("   RequestID: \(requestId)")
    print("   Callback: \(callback)")
    
    DispatchQueue.global(qos: .userInitiated).async {
      let result = self.performTokenOperation(operation: operation, dataString: data)
      
      print("✅ Operation completed: success=\(result.success)")
      
      var callbackURL: String
      if result.success {
        // Convert base64 to base64url (URL-safe base64)
        // Replace + with -, / with _, and remove = padding
        let base64urlResult = (result.data ?? "")
          .replacingOccurrences(of: "+", with: "-")
          .replacingOccurrences(of: "/", with: "_")
          .replacingOccurrences(of: "=", with: "")
        callbackURL = "\(callback)?status=ok&requestId=\(requestId)&resultData=\(base64urlResult)&gdmVersion=1.0.0"
      } else {
        let errorCode = result.errorCode ?? "INTERNAL_ERROR"
        let errorMsg = result.errorMessage?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=\(errorCode)&errorMsg=\(errorMsg)"
      }
      
      print("📞 Calling back: \(callbackURL)")
      
      // Return to calling app immediately
      DispatchQueue.main.async {
        if let url = URL(string: callbackURL) {
          print("🚀 Opening callback URL")
          UIApplication.shared.open(url, options: [:]) { success in
            print("📱 Callback opened: \(success)")
          }
        } else {
          print("❌ Invalid callback URL")
        }
      }
    }
  }
  
  // Perform token operation synchronously
  private func performTokenOperation(operation: String, dataString: String) -> (success: Bool, data: String?, errorCode: String?, errorMessage: String?) {
    
    guard let data = Data(base64Encoded: dataString) else {
      return (false, nil, "INVALID_REQUEST", "Invalid base64 data")
    }
    
    let tokenService = UsbTokenService.shared
    
    if !tokenService.connect() {
      return (false, nil, "TOKEN_NOT_CONNECTED", "USB token not detected")
    }
    
    var operationResult: Data?
    
    switch operation {
    case "sign":
      operationResult = tokenService.sign(data)
    case "encrypt":
      operationResult = tokenService.encrypt(data)
    case "decrypt":
      operationResult = tokenService.decrypt(data)
    default:
      tokenService.disconnect()
      return (false, nil, "UNSUPPORTED_OPERATION", "Operation not supported")
    }
    
    tokenService.disconnect()
    
    if let operationResult = operationResult {
      return (true, operationResult.base64EncodedString(), nil, nil)
    } else {
      return (false, nil, "INTERNAL_ERROR", "Operation failed")
    }
  }
  
  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "performOperation":
      guard let args = call.arguments as? [String: Any],
            let operation = args["operation"] as? String,
            let dataString = args["data"] as? String else {
        result(FlutterError(code: "INVALID_REQUEST", message: "Invalid parameters", details: nil))
        return
      }
      
      let operationResult = performTokenOperation(operation: operation, dataString: dataString)
      
      if operationResult.success {
        result(operationResult.data)
      } else {
        result(FlutterError(
          code: operationResult.errorCode ?? "INTERNAL_ERROR",
          message: operationResult.errorMessage ?? "Unknown error",
          details: nil
        ))
      }
      
    case "getCertificates":
      let tokenService = UsbTokenService.shared
      
      if !tokenService.connect() {
        result(FlutterError(code: "TOKEN_NOT_CONNECTED", message: "USB token not detected", details: nil))
        return
      }
      
      if let certificates = tokenService.getCertificates() {
        tokenService.disconnect()
        result(certificates)
      } else {
        tokenService.disconnect()
        result(FlutterError(code: "NO_CERTIFICATES", message: "No certificates found", details: nil))
      }
      
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}


// MARK: - WebSocketHandlerDelegate

extension AppDelegate: WebSocketHandlerDelegate {
  func webSocketHandlerDidStart(_ handler: WebSocketHandler) {
    print("✅ WebSocket handler ready")
  }
  
  func webSocketHandlerDidStop(_ handler: WebSocketHandler) {
    print("🛑 WebSocket handler stopped")
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didFailWithError error: Error) {
    print("❌ WebSocket handler error: \(error)")
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, shouldDisplaySecretCode code: String, for session: ClientSession) {
    print("🔐 Secret Code for pairing: \(code)")
    print("📱 AppID: \(session.appId)")
    
    // Send secret code to Flutter UI for display
    DispatchQueue.main.async { [weak self] in
      self?.urlChannel?.invokeMethod("displaySecretCode", arguments: [
        "secretCode": code,
        "appId": session.appId
      ])
    }
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didAuthenticateSession session: ClientSession) {
    print("✅ Client authenticated: \(session.appId)")
    print("🔒 Security Mode: \(session.securityMode)")
    
    // Notify Flutter UI
    DispatchQueue.main.async { [weak self] in
      self?.urlChannel?.invokeMethod("clientAuthenticated", arguments: [
        "appId": session.appId,
        "securityMode": session.securityMode
      ])
    }
  }
  
  func webSocketHandler(_ handler: WebSocketHandler, didReceiveExecuteOperation operation: [String: Any], from session: ClientSession) {
    print("📥 Received execute operation from: \(session.appId)")
    
    // Parse command type
    guard let commandType = operation["commandType"] as? Int else {
      print("❌ Invalid command type")
      return
    }
    
    switch commandType {
    case 0: // APDU
      handleAPDUOperation(operation, session: session)
    case 1: // PKCS#11
      handlePKCSOperation(operation, session: session)
    case 2: // High-level operational command
      handleOperationalCommand(operation, session: session)
    default:
      print("❌ Unknown command type: \(commandType)")
      sendOperationError(
        statusCode: -502,
        remark: "Unknown command type",
        to: session
      )
    }
  }
  
  // MARK: - Operation Handlers
  
  private func handleAPDUOperation(_ operation: [String: Any], session: ClientSession) {
    guard let apdu = operation["apdu"] as? [String: Any],
          let apduParam = apdu["apduParam"] as? [String: Any],
          let commandAPDU = apduParam["commandAPDU"] as? String else {
      sendOperationError(statusCode: -125, remark: "Invalid APDU parameters", to: session)
      return
    }
    
    // TODO: Implement APDU command execution
    print("⚠️ APDU operation not yet implemented")
    sendOperationError(statusCode: -100, remark: "APDU operation not yet implemented", to: session)
  }
  
  private func handlePKCSOperation(_ operation: [String: Any], session: ClientSession) {
    guard let pkcs = operation["pkcs"] as? [String: Any],
          let libraryFunctionParam = pkcs["libraryFunctionParam"] as? [String: Any],
          let functionName = libraryFunctionParam["functionName"] as? String else {
      sendOperationError(statusCode: -125, remark: "Invalid PKCS#11 parameters", to: session)
      return
    }
    
    // TODO: Implement PKCS#11 functions
    print("⚠️ PKCS#11 operation not yet implemented: \(functionName)")
    sendOperationError(statusCode: -100, remark: "PKCS#11 operation not yet implemented", to: session)
  }
  
  private func handleOperationalCommand(_ operation: [String: Any], session: ClientSession) {
    guard let operationalCommand = operation["operationalCommand"] as? [String: Any],
          let commandType = operationalCommand["operationalCommandType"] as? Int,
          let tokenSerialNumber = operationalCommand["tokenSerialNumber"] as? String,
          let pin = operationalCommand["pin"] as? String else {
      sendOperationError(statusCode: -125, remark: "Invalid operational command parameters", to: session)
      return
    }
    
    switch commandType {
    case 1: // Key pair generation
      handleKeyPairGeneration(operationalCommand, session: session)
    case 2: // Certificate import
      handleCertificateImport(operationalCommand, session: session)
    default:
      print("❌ Unknown operational command type: \(commandType)")
      sendOperationError(statusCode: -502, remark: "Unknown operational command type", to: session)
    }
  }
  
  private func handleKeyPairGeneration(_ command: [String: Any], session: ClientSession) {
    // TODO: Implement key pair generation
    print("⚠️ Key pair generation not yet implemented")
    sendOperationError(statusCode: -100, remark: "Key pair generation not yet implemented", to: session)
  }
  
  private func handleCertificateImport(_ command: [String: Any], session: ClientSession) {
    // TODO: Implement certificate import
    print("⚠️ Certificate import not yet implemented")
    sendOperationError(statusCode: -100, remark: "Certificate import not yet implemented", to: session)
  }
  
  private func sendOperationError(statusCode: Int, remark: String, to session: ClientSession) {
    // Send error via WebSocket
    do {
      let data = try TLVEncoder.createErrorMessage(statusCode: statusCode, remark: remark)
      webSocketHandler?.server.send(data, to: session.connectionId)
    } catch {
      print("❌ Failed to send error message: \(error)")
    }
  }
  
  // MARK: - Helper Methods
  
  /// Format Base64 certificate as PEM
  private func formatAsPEM(_ base64Cert: String) -> String {
    // Split into 64-character lines
    var pem = "-----BEGIN CERTIFICATE-----\n"
    var index = base64Cert.startIndex
    
    while index < base64Cert.endIndex {
      let endIndex = base64Cert.index(index, offsetBy: 64, limitedBy: base64Cert.endIndex) ?? base64Cert.endIndex
      pem += base64Cert[index..<endIndex] + "\n"
      index = endIndex
    }
    
    pem += "-----END CERTIFICATE-----"
    return pem
  }
}
