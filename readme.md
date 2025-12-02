📘 GDM & FrontendApp – Integration & Development Specification
Version 1.0

Two independent iOS apps built using Flutter + native iOS capabilities

App 1: GDM (USB Token Crypto Service)

App 2: FrontendApp (Example third-party integration app)

🚀 Overview

You will build two completely separate iOS applications:

1. GDM (Core Service App)

Acts as the hardware-backed crypto engine

Connects to a user-owned USB token using native Swift code

Performs signing, encryption, and decryption

Exposes a URL Scheme API that other apps can call

Returns results to caller via callback URL

2. FrontendApp (Third-party-style App)

A sample frontend demonstrating how external apps will communicate with GDM

Calls GDM via custom URL scheme

Receives results via deep link callback

No App Groups. No shared containers.
Only URL-based communication.

🧱 System Architecture
FrontendApp ---> (URL Scheme) ---> GDM
FrontendApp <--- (Callback URL) <--- GDM

GDM:

Does all hardware and crypto operations

Connects to USB token on-demand

Confirms operations via UI

Returns results via callback

FrontendApp:

Prepares data

Opens GDM using URL scheme

Waits for callback

Displays result

📱 APP 1 – GDM (Token Operation App)
Name: GDM
Platform: Flutter (UI) + Native Swift (USB Token Engine)
Bundle ID: com.example.gdm
🔑 GDM Responsibilities

Register custom URL scheme:

gdm


Receive requests through URL:

gdm://v1/perform?op=sign&data=...&callback=...&requestId=...


Parse parameters:

op

data

callback

requestId

meta (optional)

Show confirmation UI to user.

Perform USB token operation using native Swift:

connectToToken()

signData()

encryptData()

decryptData()

disconnect()

Return result via callback URL:

<callback>?status=ok&requestId=...&resultData=<base64>


Handle errors:

<callback>?status=error&requestId=...&errorCode=...&errorMsg=...

🧩 Supported Operations (v1)

sign

encrypt

decrypt

🧵 Request Format (Partner App → GDM)

Base scheme:

gdm://v1/perform

Query Parameters
Key	Required	Description
op	✓	sign / encrypt / decrypt
requestId	✓	Unique ID from caller
callback	✓	Partner app deep link
data	✓	Base64 encoded input
meta	Optional	Base64 JSON (algorithm, key id)
partnerId	Optional	For future authentication
auth	Optional	HMAC signature
Example Request
gdm://v1/perform?
op=sign
&requestId=abc-123
&callback=myapp%3A%2F%2Fgdm-result
&data=BASE64DATA

🎯 Response Format (GDM → Partner App)
Success
myapp://gdm-result?
status=ok
&requestId=abc-123
&resultData=<BASE64_SIGNATURE>
&gdmVersion=1.0.0

Error
myapp://gdm-result?
status=error
&requestId=abc-123
&errorCode=TOKEN_NOT_CONNECTED
&errorMsg=USB%20token%20not%20detected

User Cancelled
myapp://gdm-result?
status=cancelled
&requestId=abc-123
&errorMsg=User%20cancelled%20operation

⚠️ Error Codes
Code	Meaning
TOKEN_NOT_CONNECTED	USB token missing
TOKEN_TIMEOUT	Token didn’t respond
INVALID_REQUEST	Bad parameters
UNSUPPORTED_OPERATION	Op not supported
USER_CANCELLED	User cancelled
INTERNAL_ERROR	Unknown failure
📱 APP 2 – FrontendApp (Example Third-Party App)
Name: FrontendApp
Platform: Flutter
Bundle ID: com.example.frontendapp
🎯 FrontendApp Responsibilities

Register own URL scheme:

frontendapp


Callback endpoint:

frontendapp://gdm-result


Prepare request data

Launch GDM using URL scheme

Handle callback URL result

Display UI to user

📤 Launching GDM from FrontendApp (Flutter)
Dart Function
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';

Future<void> openGDM(String op, List<int> dataBytes) async {
  final requestId = DateTime.now().millisecondsSinceEpoch.toString();
  final callback = Uri.encodeComponent('frontendapp://gdm-result');
  final data = Uri.encodeComponent(base64Encode(dataBytes));

  final uri = Uri.parse(
    'gdm://v1/perform'
    '?op=$op'
    '&requestId=$requestId'
    '&callback=$callback'
    '&data=$data'
  );

  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else {
    // GDM not installed
  }
}

📥 Handling Callback in FrontendApp (Flutter)

Use uni_links:

import 'package:uni_links/uni_links.dart';

void initUniLinks() {
  linkStream.listen((String? link) {
    if (link != null && link.contains('gdm-result')) {
      final uri = Uri.parse(link);
      final status = uri.queryParameters['status'];
      final requestId = uri.queryParameters['requestId'];
      final resultData = uri.queryParameters['resultData'];
      // Show results in UI
    }
  });
}

🧩 Native Swift Structure for GDM

Below is the expected native module structure (GDM):

ios/
 └── Runner/
      ├── TokenManager.swift
      ├── URLHandler.swift
      ├── GDMOperationController.swift
      └── UsbTokenService.swift

Expected Swift Methods
class UsbTokenService {
    func connect() -> Bool { ... }
    func sign(_ data: Data) -> Data? { ... }
    func encrypt(_ data: Data) -> Data? { ... }
    func decrypt(_ data: Data) -> Data? { ... }
    func disconnect() { ... }
}

🎨 GDM UI Requirements

When GDM receives a request:

Show operation type

Show app requesting operation

Show short hash or filename

Confirm with user

Display progress

Return via callback URL

🛡️ Security Model
v1 Basic:

URL scheme validation

RequestId matching

Data base64 encoded

User must approve each operation

v2 (Future):

Partner registration

HMAC-signed requests

Tokenized operations

Time-limited invocation keys

🧩 Completed Deliverables (What Kiro IDE Should Generate)
App 1: GDM

Flutter app structure

URL scheme registration

Native Swift token handler

URL parsing system

Operation confirmation UI

Callback system

App 2: FrontendApp

Flutter app structure

URL scheme registration

Invoke-GDM UI

Deep link handler

Result screen
