```
Centre for Development of Advanced Computing (C-DAC)
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC
```
# Common API Platform

# Specifications

# (Generic Device Manager)

## Document Version: 1.

## Release Date: 05 Aug 2024

## Submitted to

# Controller of Certifying Authorities

# Ministry of Electronics and Information Technology

## Prepared by

```
CENTRE FOR DEVELOPMENT OF ADVANCED COMPUTING(C-DAC)
(A Scientific Society under Ministry of Electronics and Information Technology, Government of India)
NOIDA Unit
B- 30, Institutional Area, Sector 62
NOIDA – 201 309, INDIA
Tel: +91- 120 - 3063371 - 73, Fax: +91- 120 - 3063374
Web: http://www.cdac.in
```
Doc. No:
CDAC/Embedded/CCA-

Project/GDM/API/ (^)
Date:
05/08/


```
Centre for Development of Advanced Computing (C-DAC)
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC
```
### Amendment History

### Abbreviations

S.N Version Release
Date

```
Prepared
By
```
```
Reviewed By Approved By Amendments
```
```
1 0.1 10 July 2023
```
```
Tanya
&
Aayushi
Choudhary
```
```
Brahmanandha
Prabhu R
```
```
Savita Kashyap
Manish Kr
Verma
```
```
Draft Release
```
```
2 0.2 02 July 20 24
```
```
Tanya
&
Aayushi
Choudhary
```
```
Brahmanandha
Prabhu R
```
```
Savita Kashyap
Changes in API
```
```
3 0.3 15 July 20 24
```
```
Tanya
&
Aayushi
Choudhary
```
```
Brahmanandha
Prabhu R
```
```
Manish Kr
Verma Updated
Introduction,
changes in API
```
```
4 0.4 22 July 20 24
```
```
Tanya
&
Aayushi
Choudhary
```
```
Brahmanandha
Prabhu R
```
```
Manish Kr
Verma
Internal Review
```
```
4 1.0 05 Aug 20 24
```
```
Tanya
&
Aayushi
Choudhary
```
```
Brahmanandha
Prabhu R &
Manish Kr
Verma
```
```
Sourish Behera
& Rajesh Kr
Kushwaha
```
```
1 st Baseline
Version
```
```
# Short Form Abbreviation
```
1. API^ Application Programming Interface^
2. DM^ Device Manager^
3. UI^ User Interface^
4. USB^ Universal Serial Bus^
5. JSON^ JavaScript Object Notation^
6. HTTPS^ Hypertext Transfer Protocol Secure^
7. VID^ Vendor ID^
8. PID^ Product ID^
9. CCA Controller of Certifying Authorities
10. URL^ Uniform Resource Locator^
11. GDM^ Generic Device Manager^
12. TCP Transmission Control Protocol
13. JS^ JavaScript^
14. TSN^ Token Serial Number^
15. ECDH Elliptic Curve Diffie-Hellman
16. TLS^ Transport Layer Security^
17. SSL Secure Socket Layer
18. WSS Web Socket Secure


## Centre for Development of Advanced Computing (C-DAC)

```
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC
```
- Terms and Definition: Contents
- 1 Introduction:
   - 1.1. Target Audience
   - 1.2. Objective of the document
   - 1.3. Terminology
- 2 Understanding of Common API Platform
   - 2.1 Common API Platform Specification Overview
   - 2.2 GDM API Description
- 3 List of APIs...............................................................................................................................
   - 3.1 GDM to Application
   - 3.1.1 Service Name: Application Pairing
   - 3.1.2 Service Name: Key Exchange API..........................................................................
   - 3.1.3 Service Name: Token Detection
   - 3.1.4 Service Name: Certificate Management
   - 3.1.5 Service Name: Reader Detection
   - 3.1.6 Service Name: Error Message...............................................................................
   - 3.2 Application to GDM
   - 3.2.1 Service Name: Execute Operation
- 4 Annexure(s)
   - 4.1 Annexure I: Error Codes
   - 4.2 Annexure II: Security Aspects Considered
   - 4.2.1 Security between Application & GDM
   - I. Data at Rest
   - II. Data in Transit
   - 4.2.2 Security between DM & GDM


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

## Terms and Definition: Contents

## 1 Introduction:

```
The Generic Device Manager (GDM) is a system that facilitates communication with the
```
DSC Token. It handles token detection and operations via this software. The GDM supports a

range of operations in compliance with PKCS#11 standards and enables APDU-level

communication with the token. It provides an interface for client applications, including web,

desktop and android applications, through two methods: Web Sockets and TCP.

### 1.1. Target Audience

```
This document is intended for the client application developers to enhance understanding
```
on the API development for GDM. Using this document, the developer may easily integrate

the same in their application for utilizing the token functionality.

### 1.2. Objective of the document

```
This document serves as a comprehensive reference for implementation of Generic
```
Device Manager (GDM). It provides detailed information about the communication protocol,

services, functionality used/ provided in GDM. Using this document, the application developer

may integrate the GDM for accessing the token connected to it

### 1.3. Terminology

1. GDM software: Using this GDM software the user can communicate with the token
    and perform operation with the token.

```
NOTE: GDM is renamed as Token Sangam
```
2. Product/Device/Token: These are referred to the physical USB token used for DSC
    (Digital Signing) operations issued by CA.


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

3. Developer: The developer who will be using the GDM API, and integrate the same in
    their Desktop/Web application.
4. Application Programming Interface (API): In the context of APIs, the word
    Application refers to any software with a distinct function. Interface can be thought of
    as a contract of service between two applications. This contract defines how the two
    communicate with each other using requests and responses.
5. Common URL: The common URL for accessing the GDM API is mentioned as below:
    i. For integration in the platform such as Windows, Linux & MAC OS platform, the
       GDM API can be accessed using Web Socket connection through URL -
       ws://localhost:5090/GDM. However, efforts are going for enhance/upgrade it to
       WebSocket Security.

```
ii. For Android platform, GDM API can be accessed using TCP/IP connection on
<localhost, port: 8111>.
```
## 2 Understanding of Common API Platform

### 2.1 Common API Platform Specification Overview

```
The Common API Platform developed by CDAC Noida addresses key challenges raised
```
by the Controller of Certifying Authorities (CCA). Its core functionalities include streamlining

the on-boarding and off-boarding processes for vendor tokens, offering a user-friendly

interface for Digital Signature Certificate (DSC) token users, and minimizing the complexities

associated with USB token integration. The platform introduces a mechanism for checking

and validating USB Token certifications, ensuring ongoing security compliance. By providing

a standardized implementation approach, it simplifies the integration process across various

USB token vendors. Incorporating feedback from stakeholders, the platform is now ready for

implementation, offering a comprehensive solution for a more streamlined, user-centric, and

secure ecosystem for token integration.

### 2.2 GDM API Description

1. This service is used by client to establish a Web Socket/TCP connection with GDM
    by sending a Web Socket/TCP handshake request. When a successful connection
    is established between Client application and GDM, then commands or events can
    be exchanged for token operation. Commands & Events are exchanged between
    GDM & Client using a certain communication protocol.
2. Communication Protocol: This protocol is used to transfer data between Client
    application & GDM. The data is transferred in Tag-Length-Value format as
    mentioned below.


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

## 3 List of APIs...............................................................................................................................

```
The following list of APIs provides a comprehensive explanation related to GDM.
```
### 3.1 GDM to Application

A number of 'Events/Commands' are sent from the GDM to the client application. The
client application can be a desktop, web, or Android application for interacting with the DSC
token

```
Commands:
C1. Application Pairing
```
```
Events:
```
```
PKCS Configuration
E1. Token Detection
```
```
E2. Key Exchange API
```
```
E3. Manage Certificate
```
APDU Configuration

```
E3. Reader Detection
```
```
E4. Error Message
```
### 3.1.1 Service Name: Application Pairing

```
Service
Description
```
```
This service is used to generate an ID on connection of Web
Client.
Communication
Data Format
```
```
Byte []
```
```
Input Tag (1 byte) 81
```
Input Value Format (^) JSON
Input (^) Key Name Data Type Key Description
appId Base64 String
(Fixed Length = 24
characters)
It is a random ID
generated by GDM on
successful web client
connection.
statusCode int Error code
0 – Success
<0 – Failure (Refer
Error Code Table-
Table 1 )
gdmVersion double GDM version
(^1) Length (4 bytes in big endian) represents length of Value. At Present max length 4 bytes –
envisaged.
(^2) All values will be in JSON format
Tag (1 byte) Length (Variable)^1 Value (Variable)^2


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
Sample Input for
Success
```
#### {

```
"appId" : "QfouLi1EzCy4PDMrBRLL7Q==",
"statusCode" : 0 ,
"gdmVersion " : 2.
```
```
}
Sample Input for
Failure
```
#### {

```
"appId" : "",
"statusCode" : - 501 ,
"gdmVersion" : 2.
}
Output Tag (1 byte) 82
Output Value
Format
```
#### JSON

Output (^) Key Name Data Type Key Description
secretCode Numeric String
Fixed Length=
characters)
Code displayed on
GDM GUI
appId Base64 String
(Fixed Length = 24
characters)
It is a random ID
generated by GDM
on successful web
client connection
statusCode int Error code
0 – Success
<0 – Failure
securityMode int Security Mode of
GDM selected by
application (for
security mode
details refer to
Security between
Application & GDM)
0 – Security Mode 0
(default mode)
1 – Security Mode
2 –^ Security Mode^
Sample for
Success

#### {

```
"statusCode" : 0 ,
"appId" : "QfouLi1EzCy4PDMrBRLL7Q==",
"secretCode" : " 5689 ",
"securityMode " : 1
}
```
Sequence Flow (^) Web Socket client initiates connection with GDM using this API. On
successful web client connection, GDM will generate a secret code
& display on its GDM GUI. The same code must be shared by client
in Output. Once the client is authenticated by GDM, then based on
Mode selection by the client commands or events can be
exchanged. If authentication fails, then GDM will send Error
Message event.


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

### 3.1.2 Service Name: Key Exchange API..........................................................................

```
Service
Description
```
```
This service is used to exchange public key between GDM & Web
Client when security mode 2 is selected^3
Communication
Data Format
```
```
Byte []
```
```
Input Tag (
byte)
```
#### 83

```
Input Value
Format
```
#### JSON

Input (^) Key Name Data Type Key Description
serverpublicKey Base64 String
Public key generated
by GDM using ECDH
with nistp256 curve
statusCode int Error code
0 – Success
<0 –^ Failure^
Sample Input for
Success

#### {

```
"statusCode" : 0 ,
"publicKey " : "QfouLi1EzCy4PDMrBRLL7Q=="
}
Sample Input for
Failure
```
#### [

#### {

```
"statusCode" : - 185 ,
"publicKey " : "" }
]
Output Tag (
byte)
```
#### 84

```
Output Value
Format
```
#### JSON

```
Output Key Name Data Type Key Description
appId Base64 String Application Id generated in
Application Pairing API
clientPublicKey Base64 String
Public key generated by
Client using ECDH with
nistp256 curve
statusCode^ int^ error code^
Sample for
Success
```
#### {

```
"appId" : "QfouLi1EzCy4PDMrBRLL7Q==",
"statusCode" : 1,
"clientPublicKey ": " QfouLi1EzCy4PDMrBRLL7Q=="
}
```
```
Sequence Flow After successful authentication of client connected using Application
Pairing API, if Security Mode 2 is selected then GDM will send its
generated public key & wait to receive client’s generated public key
```
(^3) Public/Private key is generated using ECDH with nistp-256 curve & KDF to generate session key


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

### 3.1.3 Service Name: Token Detection

```
Service
Description
```
```
This service is used to detect tokens which are connected to the
system or removed from the system & send the event from GDM to
Web Client.
Communication
Data Format
```
```
Byte []
```
```
Input Tag (
byte)
```
#### 91

```
Input Value
Format
```
#### JSON

Input (^) Key Name Data Type Key Description
pid int Product ID of the
connected token
vid int Vendor ID of the
connected token
tokenSerialNumber String Token Serial Number
of the connected
token
slotDescription String Reader name of the
connected token
statusCode int Error code (Refer
Error Code Table-
Table 1 )
eventCode int Code for token
detection or removal.
(1: Token Connected
2: Token Removed)
remark String Description of error
code^
Sample Input for
Success

#### [

#### {

```
"pid" : 64,
"vid" : 10381,
"tokenSerialNumber" : "BDINX0043E",
"slotDescription" : "CDAC INDIA TrusToken 0",
"statusCode" : 0,
" eventCode " : 1,
" remark " : "Device is registered and active"
}
]
Sample Input for
Failure
```
#### [

#### {

```
"pid" : 64,
"vid" : 10381,
"tokenSerialNumber" : "",
"slotDescription" : "",
"statusCode" : - 1 ,
"eventCode" : 1,
"remark" : "Device not registered"
}
]
Output Tag (
byte)
```
#### 92


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
Output Value
Format
```
#### JSON

Output (^) Key Name Data Type Key Description
appId Base64 String Application Id generated in
Application Pairing API
statusCode int It describes
if detection/removal event is
received successfully by
Web Client.
(1: Token Connected
2: Token Removed
<0: Failure cases)
remark^ String^ Description of error code^
Sample for
Success

#### {

```
"appId" : "QfouLi1EzCy4PDMrBRLL7Q==",
"statusCode" : 1,
"remark" : "Success"
}
```
```
Sequence Flow After successful authentication of client connected using Application
Pairing API, GDM will send events to client if token connection or
removal is detected.
```
### 3.1.4 Service Name: Certificate Management

```
Service
Description
```
```
This service is used to detect certificates in token & send the list of
found certificates from GDM to Web Client.
Communicatio
n Data Format
```
```
Byte []
```
```
Input Tag (
byte)
```
#### 93

```
Input Value
Format
```
#### JSON

Input (^) Key Name Data Type Key Description
tokenSerialNumb
er
String Token serial number
of the connected
token
slotDescription String Reader name of the
connected token
certificates JSON
Array of JSON object
defined as-
[
{
"commonName":
"",
"keyUsage": "",
"certvalue": "",
"keyid": "",
"expiryDate": "",
"CA": ""
}
]


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
commonName String Name in the
certificate to whom
certificate is issued
keyUsage String Purpose of the key
contained in the
certificate
certValue Base64 String Base64 encoding of
Certificate Data
keyId Base64 String Base64 encoded
Unique ID of the
certificate
expiryDate DateTime String Expiry date of
certificate
CA String Name of Certifying
Authority
statusCode int (Refer Error Code
Table- Table 1 )
remark String Description of error
code^
Sample Input
for Success
```
#### [

#### {

```
"tokenSerialNumber": "HS32302070000003",
"slotDescription": "HYPERSECU USB TOKEN 0",
"certificates": [
{
"commonName": "Class 3 Individual Test",
"keyUsage": "Digital Signature,Non Repudiation",
"certValue":
"MIIGRzCCBS+gAwIBAgIEAVKeAzANBgkqhkiG9w0BAQsFADB8MQs
wCQYDVQQGEwJJTjEYMBYGA1UEChMPZU11ZGhyYSBMaW1pdG
VkMR0wGwYDVQQLExRDZXJ0aWZ5aW5nIEF1dGhvcml0eTE0MDIG
A1UEAxMrZS1NdWRocmEgU3ViIENBIGZvciBDbGFzcyAzIEluZGl2aW
R1YWwgMjAyMjAeFw0yMjAyMjIxMTQyMDFaFw0yNTAyMjExMTQyM
DFaMIH9MQswCQYDVQQGEwJJTjERMA8GA1UEChMIUEVSU09OQ
UwxSTBHBgNVBBQTQDlmZGQ2NDQwNGJhZDNlOGNlYmE0ZDU
MTUwY2E1MWRhNjdlNGEwYzY4YTI1MjVhMDE2MjQ4MzMyZWZlYT
hlY2YxDzANBgNVBBETBjU2MDEwMzESMBAGA1UECBMJS2FybmF
0YWthMUkwRwYDVQQFE0A4MWQ3Y2M2OWQ1N2E4ZThlY2ZmOD
cwNGYxM2ExYTQ2NTAyNjBmM2VjNGFhMjVkMDM1NTZlNDczYjRlM
DMzMzNkMSAwHgYDVQQDExdDbGFzcyAzIEluZGl2aWR1YWwgVG
VzdDCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBALtY
D7Fzc2Wo6JN7/8K8EdUV2p+ZbFcRGSchTrOqrkJpxhYxJaBFHkP3H
hG2nIo8/Ig3LAUvKTS8mLe/ddyS3WjtsEiSzEveBiOfOupZtNgdoL6KIQ
9/7+14Xghnu89lSo0tN2C3QXv015Coq7QNHEi+mZD6SgEq3eoTGi6X
KE5zr9ixnhAz5NApJ1WONZ6PdLMgr6+ckapvfFclZH27VlbBVw3QN9N
WPdrvAlYNjGuLseBV76zSpYM2OwhKGFWu02z/WJBFw7S0K7n7pB
ESDZdBKtHc0XDpKOEgObyFQhHdwDwKENMqhMDfe/ZsfKOc4falx
bhLM7NrU8KTDzBUCAwEAAaOCAk0wggJJMB8GA1UdIwQYMBaAF
P1lUDiW/mpDHX7Mn1+Q55J/tREjMB0GA1UdDgQWBBRQE9XoJ6pJ
H6RTAN3cI21slGlOpjAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQ
EAwIGwDAfBgNVHREEGDAWgRR0ZXN0ZHNjQGUtbXVkaHJhLmNv
bTBABgNVHSUEOTA3BggrBgEFBQcDBAYKKwYBBAGCNwoDDAYJ
KoZIhvcvAQEFBgorBgEEAYI3FAICBggrBgEFBQcDAjCBuwYDVR0gB
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
IGzMIGwMC0GBmCCZGQCAzAjMCEGCCsGAQUFBwICMBUaE0Ns
YXNzIDMgQ2VydGlmaWNhdGUwLQYGYIJkZAICMCMwIQYIKwYBB
QUHAgIwFRoTQ2xhc3MgMiBDZXJ0aWZpY2F0ZTBQBgdggmRkAQg
CMEUwQwYIKwYBBQUHAgEWN2h0dHA6Ly93d3cuZS1tdWRocmEu
Y29tL3JlcG9zaXRvcnkvY3BzL2UtTXVkaHJhX0NQUy5wZGYwfQYIKw
YBBQUHAQEEcTBvMCQGCCsGAQUFBzABhhhodHRwOi8vb2NzcC
lLW11ZGhyYS5jb20wRwYIKwYBBQUHMAKGO2h0dHA6Ly93d3cuZS
1tdWRocmEuY29tL3JlcG9zaXRvcnkvY2FjZXJ0cy9lbWNsM2luZDIwMjI
uY3J0MEkGA1UdHwRCMEAwPqA8oDqGOGh0dHA6Ly93d3cuZS1td
WRocmEuY29tL3JlcG9zaXRvcnkvY3Jscy9lbWNsM2luZDIwMjIuY3Js
MA0GCSqGSIb3DQEBCwUAA4IBAQCnERNwk3HmtGEN8AhQJtCdth
HWtrQShqxW2NA7I7zBwHm/+4WaQCXixdOaNm9Hrb5DboVdmJZc
16xbI+unH4yafG4Dww9Lg7ILBtqBM9g6stphTSVNwEW0mz5EqaxRS
H0fUyfYR1b9KD/cqwNTh/vw7WCx4L/SnGmnoo4hhrOO95zsZUaxDL
JvDSqyQ+9TCYQc7yFU+ygQNJ/bG5dRXqRVZBBPrfMBs2BzORMEc
LHOfTOl76+p6CHQIIDinZJJR/Gmb+F3IgT28X75YhciOBr83hLUyPYtQ
qtN1t/8tHJiLRem9ktIwjiB8lBLkl9i5T8QS2w8QSrr5sRvA+LXnZ",
"keyId":
"MjM1NDFCRjEtNjAyRS00NEYxLThCNDUtQjA3QzI5OTk3MjQ5MQA=
",
"expiryDate": "2025- 02 - 21T11:42:01Z",
"CA": "e-Mudhra Sub CA for Class 3 Individual 2022"
}
],
"statusCode": 0,
"remark": "success"
}
]
Sample Input
for Failure
```
#### [

#### {

```
"tokenSerialNumber" : "BDINX0043E",
"slotDescription" : "CDAC INDIA TrusToken 0",
"certificates" : [],
"statusCode" : - 103 ,
"remark" : "Get Certificate List failed"
}
]
Output Tag (
byte)
```
#### 94

```
Output Value
Format
```
#### JSON

Output (^) Key Name Data Type Key Description
appId Base64 String Application Id generated
in Application Pairing API
statusCode int It describes if certificate
event is received
successfully by Web
Client.
(0: Success
<0: Failure cases)
remark^ String^ Description of error code^
Sample for
Success

#### {

```
"appId" : "QfouLi1EzCy4PDMrBRLL7Q==",
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"statusCode" : 0,
"remark" : "Success"
}
```
```
Sequence Flow i. Application Pairing API
ii. Token Detection API (If Token Connected statusCode is received
from client)
```
### 3.1.5 Service Name: Reader Detection

```
Service
Description
```
```
This service is used to detect readers which are connected to the
system or removed from the system & send the event from GDM to
Web Client when APDU configuration is selected in GDM.
```
```
Communication
Data Format
```
```
Byte []
```
```
Input Tag (
byte)
```
#### C

```
Input Value
Format
```
#### JSON

```
Input Key Name Data
Type
```
```
Key Description
```
```
readerName String Name of the reader
connected
```
```
statusCode int Error code (Refer
Error Code Table-
Table 1 )
```
```
eventCode int Code for
reader/token
detection or
removal.
```
```
(1: Reader
Connected
2: Reader
Removed)
```
```
remark String Description of error
code
```
```
Sample Input for
Success
```
#### [{

```
"readerName" : "CDAC INDIA TrusToken 0",
```
```
"statusCode" : 0,
"eventCode" : 1,
```
```
"remark" : "Reader Detected"
```
```
}]
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
Sample Input for
Failure
```
#### [ {

```
"readerName" : "",
```
```
"statusCode" : - 125 ,
"eventCode" : 1,
```
```
"remark" : "Getting Reader list failed"
}]
```
```
Output Tag (
byte)
```
#### C

```
Output Value
Format
```
#### JSON

Output (^) Key Name Data Type Key Description
appId Base64 String Application Id generated
in Application Pairing API
statusCode int It describes
if detection/removal event
is received successfully by
Web Client.
(1: Reader/Token
Connected
2: Reader/Token
Removed
<0: Failure cases)
remark String Description of error code
Sample for
Success

#### {

```
"appId" : "nd8y4yr1ma8UXaKHjdemzA==",
"statusCode" : 1,
```
```
"remark" : "Success"
```
```
}
API Sequence
Flow
```
```
After successful authentication of client connected using Application
Pairing API & if APDU configuration is selected, GDM will send events
to client if reader connection or removal is detected.
```
### 3.1.6 Service Name: Error Message...............................................................................

```
Service
Description
```
```
This service is used for returning error messages to the connected
clients if any failure/invalid response received from client.
Communication
Data Format
```
```
Byte []
```
```
Input Tag (
byte)
```
#### 99


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
Input Value
Format
```
#### JSON

Input (^) Key Name Data
Type
Key Description
statusCode int Error code
remark String Description of error
code
Sample Input {
"statusCode" : - 124 ,
"remark" : "Invalid AppID"
}
API Sequence
Flow
After Application Pairing API, if any invalid data received from client or
any error occurred in GDM.

### 3.2 Application to GDM

```
The communication between the application and the GDM involves sending
'Events/Commands' from the client application to the GDM to perform operations on the
token.
```
```
Commands:
C1. Execute Operation
```
```
Events:
```
```
NA
```
### 3.2.1 Service Name: Execute Operation

```
Service
Descriptio
n
```
```
This service is used to send commands from the client to the GDM to perform
operations such as key pair generation, loading/importing certificates, PKCS#
functions, and sending APDU commands to the connected token
Communi
cation
Data
Format
```
```
Byte []
```
```
Input Tag
(1 byte)
```
#### 96

```
Input
Value
Format
```
#### JSON

```
Input Key Name Data Type Key Description
appId Base
String
```
```
Application Id generated in
Application Pairing API
input JSON JSON Object defined as
{
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"commandType": 0,
"operationalCommand": {
"operationalCommandType": 0,
"tokenSerialNumber": "",
"pin": "",
"keyPair": {
"keyAlgoType": 0,
"privateKeyTemplate": "",
"publicKeyTemplate": "",
"subjectDN": "",
"keyUsage": ""
},
"loadCertificate": {
"template": "",
"certificateType": 0
}
},
"pkcs": {
"libraryInfoParam": {
"tokenSerialNumber": ""
},
"libraryFunctionParam": {
"functionName": "",
"functionArgument": ""
}
},
"apdu": {
"apduCommandType": 0,
"apduParam": {
"readerName": "",
"commandAPDU": "",
"readerID": 0
}
}
}
commandType int Type of command to be performed
on Token
(0: APDU
1: PKCS
2: OC - High Level operational
Commands)
operationalComman
d
```
```
JSON JSON object defined as-
{
"operationalCommandType":0,
"tokenSerialNumber": "",
"pin": "",
"keyPair": {
"keyAlgoType": 0,
"privateKeyTemplate": "",
"publicKeyTemplate": "",
"subjectDN": "",
"keyUsage": ""
},
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"loadCertificate": {
"template": "",
"certificateType": 0
}
}
operationalComman
dType
```
```
int High level Operational Command to
be performed
(1: Keypair Generation
2: Load/Import Certificate)
tokenSerialNumber String Token Serial number
pin String Token login PIN
keyPair JSON JSON object defined as-
{
"keyAlgoType": 0,
"privateKeyTemplate": "",
"publicKeyTemplate": "",
"subjectDN": "",
"keyUsage": "",
"issuerName": ""
}
keyAlgoType int Key Algorithm type used for Key-
Pair Generation
(0: RSA
1: ECC)
privateKeyTemplate String Private Key Template of JSON
format including keyID, label,
modulusBit converted to String
"{\"keyId\":\"\",\"label\":\"\",\"modulus
Bit\":0}"
```
```
keyId : String
label : String
modulusBit : int
( 2048 – RSA 2048
4096 - RSA 4096
256 – ECC p256 curve)
```
```
publicKeyTemplate String Public Key Template of JSON
format including keyID, label,
modulusBit converted to String
"{\"keyId\":\"\",\"label\":\"\",\"modulus
Bit\":0}"
```
```
keyId : String
label : String
modulusBit : int
( 2048 – RSA 2048
4096 - RSA 4096
256 – ECC p256 curve)
subjectDN String Subject DN in JSON format convert
to String
"{\"commonName\":\"\",\"orgName\"
:\"\",\"organizationUnit\":\"\",\"stateN
ame\":\"\",\"countryName\":\" \"}"
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
commonName : String
orgName : String
organizationUnit : String
countryName : String
keyUsage String Key Usage of the certificate to be
issued
issuerName String Name of the issuer(CA)
loadCertificate JSON JSON object defined as-
{
"template": "",
"certificateType": 0
}
template String Template containing certificate
value, certificate length & password
for load certificate command in
JSON format converted to String.
"{\"certVal\":\"\",\"password\":\"\",\"c
ertLen\":0,\"keyId\":\"\"}"
```
```
certVal : Base64String
password: String
certLen : int
keyId : String
certificateType int Type of certificate to be imported in
token.
(0- Cer certificate
(1- Pfx certificate)
pkcs JSON JSON object defined as-
{
"libraryInfoParam": {
"tokenSerialNumber": ""
},
"libraryFunctionParam": {
"functionName": "",
"functionArgument": ""
}
}
libraryInfoParam JSON JSON object defined as-
{
"tokenSerialNumber": ""
}
tokenSerialNumber String Token serial number
libraryFunctionPara
m
```
```
JSON JSON object defined as-
{
"functionName": "",
"functionArgument": ""
}
functionName String PKCS11 function name
functionArgument String Argument in JSON format required
for PKCS11 function.
apdu JSON JSON object defined as-
{
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"apduCommandType": 0,
"apduParam": {
"readerName": "",
"commandAPDU": "",
"readerID": 0
}
}
apduCommandTyp
e
```
```
int Command type for APDU
(1: Connect
2: Disconnect
3: Command APDU)
apduParam JSON JSON object defined as-
{
"readerName": "",
"commandAPDU": "",
"readerID": 0
}
readerName String Reader Name (if
apduCommandType =1)
commandAPDU String Command APDU (if
apduCommandType =3)
readerID int Reader ID of the connected reader
(if apduCommandType =3)^
Sample
Input
(for High
Level
operation
al
Command
s for
KeyPair
Generatio
n)^4
```
#### {

```
"appId": "QfouLi1EzCy4PDMrBRLL7Q==",
"input": {
"commandType": 2,
"operationalCommand": {
"operationalCommandType": 1,
"tokenSerialNumber": "BDINX0100E",
"pin": "1234",
"keyPair": {
"keyAlgoType": 0,
"privateKeyTemplate":
"{\"keyId\":\"Test123\",\"label\":\"TestLabel\",\"modulusBit\":2048}",
"publicKeyTemplate":
"{\"keyId\":\"Test123\",\"label\":\"TestLabel\",\"modulusBit\":2048}",
"subjectDN":
"{\"commonName\":\"Test\",\"orgName\":\"CDAC\",\"organizationUnit\":\"EMB\",
\"stateName\":\"UP\",\"countryName\":\"India\"}",
"keyUsage": "Sign",
"issuerName": "CA Name"
},
"loadCertificate": {
"template": "",
"certificateType": 0
}
},
"pkcs": {
"libraryInfoParam": {
```
(^4) Multiple Key-pairs can be generated for same commonName (provided in subjectDN). Key-pair
generation for different commonName in single token is not allowed


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"tokenSerialNumber": ""
},
"libraryFunctionParam": {
"functionName": "",
"functionArgument": ""
}
},
"apdu": {
"apduCommandType": 0,
"apduParam": {
"readerName": "",
"commandAPDU": "",
"readerID": 0
}
}
}
}
Sample
Input (for
Load
Certificate
)^5
```
#### {

```
"appId": "QfouLi1EzCy4PDMrBRLL7Q==",
"input": {
"commandType": 2,
"operationalCommand": {
"operationalCommandType": 2,
"tokenSerialNumber": "BDINX0100E",
"pin": "1234",
"keyPair": {
"keyAlgoType": 0,
"privateKeyTemplate": "",
"publicKeyTemplate": "",
"subjectDN": "",
"keyUsage": "",
"issuerName": ""
},
"loadCertificate": {
"template":
"{\"certVal\":\"MIIDHDCCAgSgAwIBAgIHANtuDUDdjDANBgkqhkiG9w0BAQsF
ADA+MQ4wDAYDVQQGEwVOT0lEQTENMAsGA1UEChMEQ0RBQzELMAk
GA1UECxMCRVMxEDAOBgNVBAMTB2NkYWMtY2EwHhcNMjQwNzA4MDcz
MDA3WhcNMjUwNzA4MDczMDA3WjBLMQ4wDAYDVQQGEwVJbmRpYTEO
MAwGA1UEBhMFSW5kaWExCzAJBgNVBAgTAlVQMQ0wCwYDVQQKEwRD
REFDMQ0wCwYDVQQDEwRUZXN0MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ
8AMIIBCgKCAQEArJf613dWA0TFHZDBeUXLFYbV/YoEIXaD0wCsRjNnWBO
+7SrL1SyWxykd6a/TEjvplN/IVft8HXSPwaVUT38BSQgxFjrPm/Z5dIyHn36ROT
Tu63643MYiPyIWSvZNZkHIfRxAmRUd7bWvQhkvdY9Lk7nojgw+EUaf/RvKD
/E14DYYncNEStN3rejuXCMZBYAzqliYbagAk4RIGami2AXtXTDqvUTcza8vlpl
Buff0qTFWsgHxGrvvcv+vOrpmqMw7YUpHxQPnURBffOl+tphpHIaKluibfGdTa
WmUSJs2M/E90Y+Kz6mTqN4SUcGrRIlcotpsi4DDZF7iWbVAf6rEQIDAQABo
xIwEDAOBgNVHQ8BAf8EBAMCBeAwDQYJKoZIhvcNAQELBQADggEBADvS
AEmZjBxzCUMNyefgGX0DibYR/OMZGwWqCqcmXtzb27JrOZy5+Kpw1qCzH
d8AiHWycMHPK7L3K6pgTi5fsP+Q1cOdTdBbfSxN/oexHpUVR9DYjtUkvoGXA
```
(^5) Multiple certificates can be loaded/imported for same username( common name). Certificate can’t
be imported for different username( common name).


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
doYPHsGGK5O/1G046Zwjm/R+zcwyWt+eOaJgvFJBWWe8BLZ9ieGkwNAm9
heosskZHg2ura0e4xjDjL2IQnpIMt6GF9EQH/pyppWbsSidYE/dYqvZLcSlBu/q7
RVLOF19Uy5m+FYoFRD8ULqDgzkMtkIKDsqBvj8jmNV7ozilGVKq/r60sh4Eh
OnaJs20jFyN/j58i8RjNQ/UaSXY6WxB08o1TAOJk0=\",\"password\":\"\",\"certL
en\":800,\"keyId\":\"1234567\"}",
"certificateType": 0
}
},
"pkcs": {
"libraryInfoParam": {
"tokenSerialNumber": ""
},
"libraryFunctionParam": {
"functionName": "",
"functionArgument": ""
}
},
"apdu": {
"apduCommandType": 0,
"apduParam": {
"readerName": "",
"commandAPDU": "",
"readerID": 0
}
}
}
}
Sample
Input
(for PKCS
Operation
s)
```
#### {

```
"appId": "QfouLi1EzCy4PDMrBRLL7Q==",
"input": {
"commandType": 1,
"operationalCommand": {
"operationalCommandType": 0,
"tokenSerialNumber": "",
"pin": "",
"keyPair": {
"keyAlgoType": 0,
"privateKeyTemplate": "",
"publicKeyTemplate": "",
"subjectDN": "",
"keyUsage": "",
"issuerName": ""
```
```
},
"loadCertificate": {
"template": "",
"certificateType": 0
}
},
"pkcs": {
"libraryInfoParam": {
"tokenSerialNumber": "BDINX0043E"
},
"libraryFunctionParam": {
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"functionName": "C_GetSlotList",
"functionArgument": "{\"tokenPresent\":true,\"pSlotList\":[],\"pulCount\":0}"
}
},
"apdu": {
"apduCommandType": 0,
"apduParam": {
"readerName": "",
"commandAPDU": "",
"readerID": 0
}
}
}
}
Sample
Input
(for APDU
operation)
```
#### {

```
"appId": "QfouLi1EzCy4PDMrBRLL7Q==",
"input": {
"commandType": 0,
"operationalCommand": {
"operationalCommandType":0,
"tokenSerialNumber": "",
"pin": "",
"keyPair": {
"keyAlgoType": 0,
"privateKeyTemplate": "",
"publicKeyTemplate": "",
"subjectDN": "",
"keyUsage": "",
"issuerName": ""
},
"loadCertificate": {
"template": "",
"certificateType": 0
}
},
"pkcs": {
"libraryInfoParam": {
"tokenSerialNumber": ""
},
"libraryFunctionParam": {
"functionName": "",
"functionArgument": ""
}
},
"apdu": {
"apduCommandType": 1,
"apduParam": {
"readerName": "HYPERSECU USB TOKEN 0",
"commandAPDU": "",
"readerID": 0
}
}
}
}
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
Output
Tag (1
byte)
```
#### 97

```
Output
Value
Format
```
#### JSON

Output (^) Key Name Data Type Key Description
output JSON JSON Object defined as
{
"responseType": 0,
"statusCode": 0,
"remark": "",
"apdu": {
"apduResponseType": 0,
"apduResponse": {
"readerID": 0,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
} ,
"pkcs": {
"functionName": "",
"pkcsResponse": "",
"pkcsResponseLen": 0
},
"operationalResponse": {
"operationalResponseType":
0,
"keyPairResponse": {
"publicKeyValue": "",
"publicKeyModulus": "",
"publicKeyExponent": "",
"csr": ""
},
"loadCertificateResponse": {
"loadCertRemark": ""
}
}
}
responseType int Type of command executed.
(0: APDU
1: PKCS
2: OC)
statusCode int Success/Error Code (Refer Error
Code Table- Table 1 )
remark String Description of error code.
operationalRespons
e
JSON JSON object defined as-
{
"operationalResponseType":
0,
"keyPairResponse": {
"publicKeyValue": "",


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"publicKeyModulus": "",
"publicKeyExponent": "",
"csr": ""
},
"loadCertificateResponse": {
"loadCertRemark": ""
}
}
operationalRespons
eType
```
```
int Type High level Operation
performed
(1: KeyPair Generation
2: LoadCertificate)
keyPairResponse JSON JSON object defined as-
{
"publicKeyValue": "",
"publicKeyModulus": "",
"publicKeyExponent": "",
"csr": ""
}
publicKeyValue Base64 String Base64 encoded public key
value, result of Key-Pair
Generation
publicKeyModulus Base64 String Base64 encoded public key
modulus, result of Key-Pair
Generation
publicKeyExponent Base64 String Base64 encoded public key
exponent, result of Key-Pair
Generation
csr Base64 String Base64 encoded Signed CSR
data created after Key Pair
Generation
loadCertificateResp
onse
```
```
JSON JSON object defined as-
{
"loadCertRemark": ""
}
loadCertRemark String Response status of load
certificate command
pkcs JSON {
"functionName": "",
"pkcsResponse": "",
"pkcsResponseLen": 0
}
pkcsResponse String Response of PKCS11 function in
JSON format converted to String.
pkcsResponseLen int Length of pkcsResponse String.
functionName String PKCS11 function name which is
executed
apdu JSON JSON object defined as-
{
"apduResponseType": 1,
"apduResponse": {
"readerID": 0,
"sw1sw2": "",
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"response": "",
"apduRespLen": 0
}
}
apduResponseTyp
e
```
```
int R: Response type
(1: Connect
2: Disconnect
3: Command APDU)
apduResponse JSON JSON object defined as-
{
"readerID": 0,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
sw1sw2 Hexadecimal
String
```
```
APDU response status code.
```
```
response Base64 String APDU response.
apduRespLen int APDU response length.
readerID long Reader ID generated after
Reader connection.^
Sample
Output for
Success
(for High
Level
operation
al
Command
s for
KeyPair
Generatio
n)
```
#### {

```
"output": {
"responseType": 2,
"statusCode": 0,
"remark": "KeyPair Generation successful!",
"apdu": {
"apduResponseType": 1,
"apduResponse": {
"readerID": 0,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
},
"pkcs": {
"functionName": "",
"pkcsResponse": "",
"pkcsResponseLen": 0
},
"operationalResponse": {
"operationalResponseType": 1,
"keyPairResponse": {
"publicKeyValue":
"MIIBCgKCAQEAoBbTbHz51mPeM3De89bC6dP8p6Ya5a0rzGq9iaEtLInvhaT
Alu5ls4WoKkK3Q3eoju46hFxyw30qAxEoamtFb/Ipf2vObm27bqiFF4xJC84W/1
KR+u8NMwQR3NMaqo838imoWSHeerKeMMGFGnK/QL6NIB9KfGQjfuVEPU
uGfhd9rLMz9JCVI7Oph1XAOSvRkSGJCBh+YA0sI5O9atBBCEk9SVtnrGA1K
9I4Q4oYDH3KAJShIjovSNen5+ogAevSwVa66XajJO2SXB/vBhHWuIRf8ld0M5
CBOORytSjif7zLPeyf/VFzKgbHqdu14Z8dH4O6JNTfPMG6pCaEvpnDHwIDAQ
AB",
"publicKeyModulus":
"oBbTbHz51mPeM3De89bC6dP8p6Ya5a0rzGq9iaEtLInvhaTAlu5ls4WoKkK3
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
Q3eoju46hFxyw30qAxEoamtFb/Ipf2vObm27bqiFF4xJC84W/1KR+u8NMwQR
3NMaqo838imoWSHeerKeMMGFGnK/QL6NIB9KfGQjfuVEPUuGfhd9rLMz9J
CVI7Oph1XAOSvRkSGJCBh+YA0sI5O9atBBCEk9SVtnrGA1K9I4Q4oYDH3K
AJShIjovSNen5+ogAevSwVa66XajJO2SXB/vBhHWuIRf8ld0M5CBOORytSjif7
zLPeyf/VFzKgbHqdu14Z8dH4O6JNTfPMG6pCaEvpnDHw==",
"publicKeyExponent": "AQAB",
"csr":
"MIICkjCCAXoCAQEwTzERMA8GA1UEAwwIVGVzdENEQUMxDTALBgNVB
AoMBENEQUMxCzAJBgNVBAgMAlVQMQ4wDAYDVQQGDAVJbmRpYTEO
MAwGA1UEBgwFSW5kaWEwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwg
gEKAoIBAQCgFtNsfPnWY94zcN7z1sLp0/ynphrlrSvMar2JoS0sie+FpMCW7m
WzhagqQrdDd6iO7jqEXHLDfSoDEShqa0Vv8il/a85ubbtuqIUXjEkLzhb/UpH67
w0zBBHc0xqqjzfyKahZId56sp4wwYUacr9Avo0gH0p8ZCN+5UQ9S4Z+F32ssz
P0kJUjs6mHVcA5K9GRIYkIGH5gDSwjk71q0EEIST1JW2esYDUr0jhDihgMfco
AlKEiOi9I16fn6iAB69LBVrrpdqMk7ZJcH+8GEda4hF/yV3QzkIE45HK1KOJ/vM
s97J/9UXMqBsep27Xhnx0fg7ok1N88wbqkJoS+mcMfAgMBAAEwDQYJKoZIh
vcNAQELBQADggEBAI7eE1nQ2QhvsSk1eaYAqU5AM1CaVEIyqlfeq5a4RG/S
WkPLx5Ml3pptj7wpkTNhI+NTSh27ho0YsolSiWgwEre0MXZlCR8oM6iveFwHE
gh7mEvff/JYsaVAwZ2nxjfdxzj8NKI+WvNcWpJVWBpIw5VLCOtNgaW4kfTspO
VX13Scf3cYdP94WQGfGje3wRcvPEU9V3SO9MtJNQV51xG/3cQNIW+u4AZ
Dj5kifK6XIg7s8aidPk8DV/xJHCcY3IQZslJ21f2krZqXqay7AaGP3r5kAYiOBS7R
eDkOuXIHeZBc8UCm9ycf+HCuxyTBvnLx+4u/XUlUQGoRODY/DmhY64w="
},
"loadCertificateResponse": {
"loadCertRemark": ""
}
}
}
}
Sample
Output for
Failure
(for High
Level
operation
al
Command
s for
KeyPair
Generatio
n)
```
#### {

```
"output": {
"responseType": 2,
"statusCode": - 105 ,
"remark": "Token login failed",
"apdu": {
"apduResponseType": 1,
"apduResponse": {
"readerID": 0,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
},
"pkcs": {
"functionName": "",
"pkcsResponse": "",
"pkcsResponseLen": 0
},
"operationalResponse": {
"operationalResponseType": 1,
"keyPairResponse": {
"publicKeyValue": "",
"publicKeyModulus": "",
"publicKeyExponent": "",
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"csr": ""
},
"loadCertificateResponse": {
"loadCertRemark": ""
}
}
}
}
Sample
Output for
Success
(for High
Level
operation
al
Command
s for
Load/Impo
rt
Certificate
)
```
#### {

```
"output": {
"responseType": 2,
"statusCode": 0,
"remark": "Load certificate succesful",
"apdu": {
"apduResponseType": 1,
"apduResponse": {
"readerID": 0,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
},
"pkcs": {
"functionName": "",
"pkcsResponse": "",
"pkcsResponseLen": 0
},
"operationalResponse": {
"operationalResponseType": 2,
"keyPairResponse": {
"publicKeyValue": "",
"publicKeyModulus": "",
"publicKeyExponent": "",
"csr": ""
},
"loadCertificateResponse": {
"loadCertRemark": "Load certificate successful"
}
}
}
}
Sample
Output for
Success
(for
PKCS11
operation)
```
#### {

```
"output": {
"responseType": 1,
"statusCode": 0,
"remark": "C_GetSlotList successful",
"apdu": {
"apduResponseType": 1,
"apduResponse": {
"readerID": 0,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

#### } ,

```
"pkcs": {
"functionName": "C_GetSlotList",
"pkcsResponse": "{\"tokenPresent\":true,\"pSlotList\":[1],\"pulCount\":1}",
"pkcsResponseLen": 28
},
"operationalResponse": {
"operationalResponseType": 0,
"keyPairResponse": {
"publicKeyValue": "",
"publicKeyModulus": "",
"publicKeyExponent": "",
"csr": ""
},
"loadCertificateResponse": {
"loadCertRemark": ""
}
}
}
}
Sample
Output for
Failure
(for
PKCS11
operation)
```
#### {

```
"output": {
"responseType": 1,
"statusCode": 160,
"remark": "C_Login failed!\nError code: 0x000000A0",
"apdu": {
"apduResponseType": 1,
"apduResponse": {
"readerID": 0,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
} ,
"pkcs": {
"functionName": "C_Login",
"pkcsResponse": "" ,
"pkcsResponseLen": - 1
},
"operationalResponse": {
"operationalResponseType": 0,
"keyPairResponse": {
"publicKeyValue": "",
"publicKeyModulus": "",
"publicKeyExponent": "",
"csr": ""
},
"loadCertificateResponse": {
"loadCertRemark": ""
}
}
}
}
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
Sample
Output for
Success
(for APDU
operation)
```
#### {

```
"output": {
"responseType": 0,
"statusCode": 0,
"remark": "Connect Reader successful",
"apdu": {
"apduResponseType": 1,
"apduResponse": {
"readerID": 555,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
},
"pkcs": {
"functionName": "",
"pkcsResponse": "",
"pkcsResponseLen": 0
},
"operationalResponse": {
"operationalResponseType": 0,
"keyPairResponse": {
"publicKeyValue": "",
"publicKeyModulus": "",
"publicKeyExponent": "",
"csr": ""
},
"loadCertificateResponse": {
"loadCertRemark": ""
}
}
}
}
Sample
Output for
Failure
(for APDU
operation)
```
#### {

```
"output": {
"responseType": 0,
"statusCode": - 130 ,
"remark": "Reader not found",
"apdu": {
"apduResponseType": 1,
"apduResponse": {
"readerID": 0,
"sw1sw2": "",
"response": "",
"apduRespLen": 0
}
},
"pkcs": {
"functionName": "",
"pkcsResponse": "",
"pkcsResponseLen": 0
},
"operationalResponse": {
"operationalResponseType": 0,
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
"keyPairResponse": {
"publicKeyValue": "",
"publicKeyModulus": "",
"publicKeyExponent": "",
"csr": ""
},
"loadCertificateResponse": {
"loadCertRemark": ""
}
}
}
}
Sequence
Flow
```
```
1)Application Pairing API
For PKCS Configuration
2)Token Detection API
3)Certificate Management API
For APDU Configuration
2)Reader Detection API
```
## 4 Annexure(s)

### 4.1 Annexure I: Error Codes

```
The following table 1 list the number of error code documented,
# API Name Response/Error
code
```
```
Description Type
```
```
1 Application
Pairing
```
```
0 Success Success
```
- 500 AppID not generated Failure
- 501 GDM is not activated Failure
2 Token
Detection

```
0 Success Success
```
- 1 Device is not registered Failure
- 2 Device is not active Failure
- 3 Token is not allocated Failure
- 4 DM connection not available Failure
- 100 PKCS11 library initialization failed Failure
- 101 Unable to retrieve token information Failure
- 102 Error in installing PKCS11 Failure

```
3 Certificate
Management
```
```
0 Success Success
```
- 100 PKCS11 library initialization failed Failure
- 101 Unable to retrieve token information Failure
- 103 Failed to get certificate list Failure
- 104 Get Certificate Data failed Failure
- 164 Failed to get certificate data Failure


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
4 Reader
Detection
```
```
0 Success Success^
```
- 125 Failed to get Reader List Failure^
- 126 Failed to get Reader Name Failure

```
5
Execute
Operation
```
```
0 Success Success
```
- 105 Token login failed Failure
- 107 Generate Key pair failed Failure
- 108 Load Certificate failed Failure^
- 109 KeyPair Generation successful. CSR
    creation failed

```
Failure
```
- 110 KeyPair Generation successful. DM
    connection not available to save DSC
    data

```
Failure
```
- 111 KeyPair Generation successful. DSC data
    not saved to DM.

```
Failure
```
- 112 DSC is already issued to another user Failure^
- 113 Token serial number is not registered by
    any Vendor

```
Failure
```
- 114 No dsc is issued for the token serial
    number. Certificate data not saved in
    DM

```
Failure
```
- 115 Load Certificate successful. Certificate
    data not saved in DM

```
Failure
```
- 116 Exception in Generate key pair Failure
- 117 Exception in Load Certificate Failure^
- 118 Selected certificate not found in token Failure^
- 119 Selected certificate is expired Failure^
- 120 Token Validity file not valid Failure^
- 121 Token Validity file expired Failure
- 122 Invalid command Failure^
- 123 Exception in Processing Failure^
- 124 Invalid AppID Failure^
- 127 Connect Reader-^ SCardEstablishContext
    failed

```
Failure
```
- 128 Connect Reader- SCardListReaders failed Failure
- 129 Connect Reader- SCardConnect failed Failure


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

- 130 Reader not found Failure^
- 131 Send APDU- SCardTransmit failed Failure^
- 132 Get Response command failed Failure
- 133 Retransmit APDU failed Failure
- 134 SW response length invalid Failure
- 135 getData response length invalid Failure^
- 136 Disconnect Reader-^ SCardDisconnect
    failed

```
Failure
```
- 137 SCardReleaseContext failed Failure
- 138 CardState SCardEstablishContext failed Failure
- 139 CardState SCardGetStatusChange failed Failure
- 140 Deinit SCardReleaseContext failed Failure
- 141 Deinit SCardDisconnect failed Failure
- 142 Connect Reader failed Failure
- 143 Card State failed Failure
- 144 Send APDU failed Failure
- 145 Get APDU Response Data failed Failure
- 146 Disconnect Reader failed Failure
- 147 Deinit failed Failure
- 153 Client Authentication not completed Failure
- 154 Token Serial Number is not valid Failure
- 155 Function Name provided in PKCS
    command is not valid

```
Failure
```
- 156 Function Arguement provided in PKCS
    command is not valid

```
Failure
```
- 157 Command APDU is not valid Failure
- 158 Reader name is not valid Failure
- 159 Execute command received but no token
    is connected

```
Failure
```
- 160 Execute command received but no
    reader is connected

```
Failure
```
- 161 PKCS function provided in Arguement
    not found

```
Failure
```
- 162 Error in processing PKCS function Failure^


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

- 163 Token Serial Number provided in
    execute command is not connected

```
Failure
```
- 164 No certificates found in token Failure
- 165 Certificate import failed. Please check
    certificate file or its password

```
Failure
```
- 166 Certificate type is not valid Failure
- 167 Invalid Reader ID Failure^
- 168 Invalid KeyID or Label in Template Failure^
- 169 Invalid Subject DN in Template Failure
- 170 Invalid Certificate data in Template Failure

- (^171) Invalid Certificate Template Failure
- (^172) Invalid Issuer Name Failure
- (^173) Only Digital Signature certificate can be
imported in cer format
Failure
- (^174) Only Key Encipherment certificate can
be imported in pfx format
Failure
- (^175) Invalid Reader ID Failure
- (^176) Invalid Command APDU Failure
- (^177) Key Algorithm type is not valid Failure
- (^178) Modulus Bit is not valid for RSA key-pair
generation
Failure
- (^179) Token login PIN is not valid Failure
- (^180) Failure
6 Error Message - 124 Invalid AppID Failure

- 148 Invalid Secret Code Failure
- 149 Client Authentication failed Failure
- 150 Failure response received Failure
- 151 Exception in processing client message Failure
- 122 Invalid command Failure
- 152 Client already connected &
    authenticated

```
Failure
```
- 153 Client Authentication not completed Failure

- (^180) The length specified in the data packet
does not match the total data received
by WebSocket
Failure


_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

- (^181) Security Mode is not valid Failure
- (^182) Not received client public key tag for
Security Mode 2
Failure
- (^183) Invalid Client key for Security Mode 2 Failure
- (^184) Already received client public key tag for
Security Mode 2
Failure

-^185 EC key pair generation failed Failure
-^186 Client Data decryption failed Failure

```
Table 1 : List of GDM API Error code
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

4.2 Annexure III: Sequence Flow between GDM & Client

### 4.2 Annexure II: Security Aspects Considered

### 4.2.1 Security between Application & GDM

It is understood that any system/software developed must follow a few security guidelines

based on the approaches or security threats. Security threats are defined or classified primarily

into two modes: “Data-At-Rest” and “Data-On-Transit.”

### I. Data at Rest

```
The files are stored in the local directory of the application.
```
```
1) Sensitive data: Activation file, Token Validity file, Sign count file
i. All file data is encrypted using AES-256 encryption.
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
2) Non-Sensitive data: Log file
```
### i. Log files are stored in the application's local directory in plain text format, allowing

```
users to easily access and examine them for troubleshooting and identifying any
```
### issues.

### II. Data in Transit

```
i. GDM uses a Secret Code authentication process for active connection.
ii. Uses Web Socket Secure, which operates over the TLS protocol to enable secure
communication.
iii. GDM provides additional security by encrypting the request & response data using
AES-256 encryption based on selection of different modes.
```
```
The different modes provided by GDM are described below,
```
```
1) Mode 0: M0 Protocol (Default)
```
```
Figure 1 : M0 Protocol Sequence diagram
```
```
i. Provides Web Socket Secure (WSS), which operates over the TLS protocol
using pre-installed self-signed SSL certificate to enable secure
communication.
ii. GDM follows Secret Code authentication process for active connection.
```
```
NOTE:
a. If the SSL certificate is expired, then GDM will request for new
certificate from DM & install in the application’s local directory.
b. Since SSL is self-signed so it is not automatically trusted by browser.
c. If system is not connected to network, & SSL certificate is deleted
by the user & then service is started, it will run without TLS but will
refuse any web-socket client connection. In that case, system has to
be connected to network & service has to be restarted again.
d. GDM will show message like “SSL Certificate not available to provide WSS.
Connection to client refused. Connect to network & restart service”. In logs.
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
2) Mode 1: M0 protocol + Data encryption with Session Key using Secret Code
```
### Figure 2 : Mode 1 Sequence diagram

```
i. Mode 1 operation follows M0 protocol & also provides data encryption
through session key establishment using Secret Code.
ii. Both the application and GDM generate session keys by applying the SHA-
256 hash function to Secret Code. ‘Ks’ = SHA-256(SC)
iii. All subsequent data exchanged (i.e Value in TLV) between the Application
and GDM are encrypted using AES-256 with the session key ‘Ks.’
```
```
NOTE:
a. Once key is generated, only the Value (json data) in TLV packets
will be encrypted using that key.
b. Length in TLV contains the length of encrypted Value
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
3) Mode 2: M0 protocol + Data encryption with Session key using ECDH
```
```
Figure 3 : Mode 2 Sequence diagram
```
```
i. Mode 2 operation follows M0 protocol & also provides data encryption
through session key establishment using ECDH.
```
```
NOTE:
a. Once key is generated, only the Value (json data) in TLV packets
will be encrypted using that key.
b. Length in TLV contains the length of encrypted Value
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

### 4.2.2 Security between DM & GDM

### Figure 4 : Sequence flow diagram for proposed approach

```
i. GDM communicates with the DM over HTTPS for the activation process, and
sends the MacId of the system.
ii. The DM will generate the “Activation data” including activation number,
“Unique GDM serial number,” and Validity Date.
iii. The DM generates or derives a Derived Key (Kd) using the Key Derivation
Function using the activation number and GDM serial number generated.
Kd= KDF (Activation Number/ GDM Serial Number)
iv. GDM receives the activation data and generates a Derived Key (Kd) using a
Key Derivation Function with activation number and GDM serial number.
v. GDM will store Activation details like Activation number/ GDM serial
numbers securely (by encrypting using system’s key registry/ key ring) in its
local directory.
vi. Whenever GDM communicates with the DM, it fetches the Activation
number/ GDM serial number from its local directory & decrypt it using the
system’s key registry and generates a Derived Key (Kd) using KDF.
vii. The payload exchanged between GDM & DM will be encrypted using Kd in
all subsequent requests.
```
```
NOTE:
a. If system is not connected to network, & the key ring is deleted or
Activation file data is manipulated, then GDM will show in message
like “Failed to verify Activation details for current machine” or "Activation is not
valid for current machine". In that case user has to connect to network &
refresh the GDM webpage to sync details with DM.
```

_Centre for Development of Advanced Computing (C-DAC)_
© C-DAC 2024-25. All rights reserved. This document is the Intellectual Property of C-DAC. No part of this document should be reproduced
in any manner, stored or transmitted without prior written permission of C-DAC

```
b. If system is connected to network, & the key ring is deleted or
Activation file data is manipulated, then GDM will automatically
sync details with DM.
```

