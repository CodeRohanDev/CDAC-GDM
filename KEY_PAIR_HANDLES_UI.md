# Key Pair Handles UI - Implementation Complete

## Overview
Added a dedicated UI section to display certificate-key pair handles, making it easy to see and copy private key handles needed for signing operations.

## Files Created/Modified

### 1. New Widget: `thirdpartyapp/lib/widgets/key_pair_handles_dialog.dart`
A comprehensive dialog that displays:
- Certificate handles
- Private key handles (highlighted in green)
- Key type (RSA/ECC)
- Key size (2048, 3072, 4096 bits, etc.)
- Certificate ID (CKA_ID)
- Whether the certificate has a matching private key

### 2. Updated: `thirdpartyapp/lib/screens/home_screen.dart`
- Added import for `KeyPairHandlesDialog`
- Added `_showKeyPairHandles()` method
- Added "View Key Pair Handles" button in the UI

## UI Features

### Button Location
The "View Key Pair Handles" button is located in the Token Operations section:
```
┌─────────────────────────────────┐
│ Select Token  │  Refresh Certs  │
├─────────────────────────────────┤
│   View Key Pair Handles  🔑     │  ← NEW BUTTON
├─────────────────────────────────┤
│   Explore Token Structure       │
├─────────────────────────────────┤
│   Verify PIN                    │
└─────────────────────────────────┘
```

### Button States
- **Enabled** (Green): When certificates are loaded
- **Disabled** (Grey): When no certificates are loaded

### Dialog Features

#### 1. **Expandable Cards**
Each certificate-key pair is shown in an expandable card:

```
┌─────────────────────────────────────────┐
│ ✅ Pair 1: User Certificate             │
│    RSA (2048 bits) - Private key found  │
│                                    ▼    │
└─────────────────────────────────────────┘
```

When expanded:
```
┌─────────────────────────────────────────┐
│ ✅ Pair 1: User Certificate             │
│    RSA (2048 bits) - Private key found  │
│                                    ▲    │
├─────────────────────────────────────────┤
│ 📜 Certificate                          │
│   Handle:    12345                 📋   │
│   Size:      2985 bytes            📋   │
│   ID:        01 02 03 04           📋   │
│                                         │
│ 🔐 Private Key                          │
│   Handle:    67890                 📋   │ ← HIGHLIGHTED
│   Type:      RSA                   📋   │
│   Size:      2048 bits             📋   │
│   Can Sign:  ✅ Yes                📋   │
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │  📋 Copy Private Key Handle         │ │
│ └─────────────────────────────────────┘ │
└─────────────────────────────────────────┘
```

#### 2. **Visual Indicators**
- ✅ **Green** = Certificate has private key (can sign)
- ⚠️ **Orange** = Certificate only, no private key (cannot sign)

#### 3. **Copy Functionality**
- **Tap any value** to copy it to clipboard
- **"Copy Private Key Handle"** button for quick access
- **"Copy All"** button in footer to copy all handles

#### 4. **Information Display**

**For each certificate:**
- Certificate handle (PKCS#11 object handle)
- Certificate size in bytes
- Certificate ID (CKA_ID in hex format)

**For each private key (if found):**
- Private key handle (needed for C_Sign!)
- Key type (RSA or ECC)
- Key size in bits
- Signing capability

#### 5. **No Private Key Warning**
If a certificate doesn't have a matching private key:
```
┌─────────────────────────────────────────┐
│ ⚠️  No private key found.               │
│     Cannot use for signing.             │
└─────────────────────────────────────────┘
```

## Usage Flow

### 1. Load Certificates
```
User clicks "Refresh Certs" button
  ↓
GDM finds certificates and private keys
  ↓
Returns certificate-key pairs with handles
```

### 2. View Handles
```
User clicks "View Key Pair Handles" button
  ↓
Dialog opens showing all pairs
  ↓
User expands a pair to see details
  ↓
User copies private key handle
```

### 3. Use Handle for Signing
```
Private Key Handle: 67890
  ↓
Use in C_SignInit(session, &mechanism, 67890)
  ↓
Sign data with C_Sign()
```

## Example Output

### Certificate with Private Key
```
📜 Pair 1: sudhansh
   🔑 Key Type: RSA (2048 bits)
   🔐 Private Key: ✅ Found

📜 Certificate
   Handle:    12345
   Size:      2985 bytes
   ID:        01 02 03 04

🔐 Private Key
   Handle:    67890        ← USE THIS FOR SIGNING!
   Type:      RSA
   Size:      2048 bits
   Can Sign:  ✅ Yes
```

### Certificate without Private Key
```
📜 Pair 2: CA Certificate
   🔑 Key Type: Unknown
   🔐 Private Key: ❌ Not found

📜 Certificate
   Handle:    12346
   Size:      1234 bytes
   ID:        05 06 07 08

⚠️ No private key found. Cannot use for signing.
```

## Benefits

### 1. **Easy Access to Handles**
- No need to dig through logs
- All handles in one place
- Quick copy functionality

### 2. **Clear Visual Feedback**
- See which certificates can sign
- Identify key types and sizes
- Understand certificate-key relationships

### 3. **Developer Friendly**
- Monospace font for handles
- Hex format for IDs
- Copy-paste ready

### 4. **Debugging Support**
- See all PKCS#11 object handles
- Verify key pair matching
- Check key capabilities

## Testing

### Test Scenario 1: Certificate with Private Key
1. Load certificates
2. Click "View Key Pair Handles"
3. Expand a pair
4. Verify:
   - ✅ Green indicator
   - Private key handle is shown
   - "Copy Private Key Handle" button works
   - Key type and size are correct

### Test Scenario 2: Certificate without Private Key
1. Load certificates (if any cert-only exists)
2. Click "View Key Pair Handles"
3. Expand the cert-only pair
4. Verify:
   - ⚠️ Orange indicator
   - Warning message is shown
   - No private key section

### Test Scenario 3: Copy Functionality
1. Open handles dialog
2. Tap on any value
3. Verify clipboard contains the value
4. Click "Copy All" button
5. Verify clipboard contains formatted list

## Integration with Signing

When implementing signing operations, use the private key handle:

```dart
// Get the private key handle from the dialog
final privateKeyHandle = pair['privateKeyHandle'];

// Pass it to GDM for signing
await GDMService.signData(
  data: dataToSign,
  privateKeyHandle: privateKeyHandle,
);
```

## Future Enhancements

Possible additions:
1. **Filter by key type** (RSA/ECC)
2. **Search/filter** by label
3. **Export to JSON** for documentation
4. **Test signing** button per key pair
5. **Show certificate details** (subject, issuer, etc.)

## Summary

✅ **Created** comprehensive key pair handles dialog
✅ **Added** button in home screen
✅ **Displays** certificate and private key handles
✅ **Highlights** private key handles for signing
✅ **Provides** copy functionality
✅ **Shows** key type and size information
✅ **Indicates** which certificates can sign

The UI is now ready to display private key handles returned by the PKCS#11 key pair finder!
