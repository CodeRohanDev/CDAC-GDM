//
//  PKCS11Native.h
//  Runner
//
//  C header for PKCS#11 native library functions
//

#ifndef PKCS11Native_h
#define PKCS11Native_h

#include <stdint.h>
#include <stddef.h>

// PKCS#11 Types
typedef unsigned long CK_RV;
typedef unsigned long CK_SLOT_ID;
typedef unsigned long CK_SESSION_HANDLE;
typedef unsigned long CK_OBJECT_HANDLE;
typedef unsigned long CK_ULONG;
typedef unsigned long CK_OBJECT_CLASS;
typedef unsigned long CK_ATTRIBUTE_TYPE;
typedef unsigned char CK_BYTE;
typedef unsigned char CK_UTF8CHAR;
typedef CK_BYTE* CK_BYTE_PTR;
typedef CK_UTF8CHAR* CK_UTF8CHAR_PTR;
typedef CK_ULONG* CK_ULONG_PTR;
typedef void* CK_VOID_PTR;

// PKCS#11 Return Values
#define CKR_OK                                ((CK_ULONG)0x00000000)
#define CKR_CANCEL                            ((CK_ULONG)0x00000001)
#define CKR_HOST_MEMORY                       ((CK_ULONG)0x00000002)
#define CKR_SLOT_ID_INVALID                   ((CK_ULONG)0x00000003)
#define CKR_GENERAL_ERROR                     ((CK_ULONG)0x00000005)
#define CKR_FUNCTION_FAILED                   ((CK_ULONG)0x00000006)
#define CKR_ARGUMENTS_BAD                     ((CK_ULONG)0x00000007)
#define CKR_BUFFER_TOO_SMALL                  ((CK_ULONG)0x00000150)
#define CKR_CRYPTOKI_ALREADY_INITIALIZED      ((CK_ULONG)0x00000191)
#define CKR_PIN_INCORRECT                     ((CK_ULONG)0x000000A0)
#define CKR_PIN_LOCKED                        ((CK_ULONG)0x000000A4)
#define CKR_SESSION_CLOSED                    ((CK_ULONG)0x000000B0)
#define CKR_SESSION_COUNT                     ((CK_ULONG)0x000000B1)
#define CKR_SESSION_HANDLE_INVALID            ((CK_ULONG)0x000000B3)
#define CKR_USER_NOT_LOGGED_IN                ((CK_ULONG)0x00000101)
#define CKR_TOKEN_NOT_PRESENT                 ((CK_ULONG)0x000000E0)
#define CKR_TOKEN_NOT_RECOGNIZED              ((CK_ULONG)0x000000E1)
#define CKR_DEVICE_ERROR                      ((CK_ULONG)0x00000030)
#define CKR_DEVICE_MEMORY                     ((CK_ULONG)0x00000031)
#define CKR_DEVICE_REMOVED                    ((CK_ULONG)0x00000032)

// Boolean values
#define CK_TRUE                               ((CK_BYTE)1)
#define CK_FALSE                              ((CK_BYTE)0)

// Session flags
#define CKF_SERIAL_SESSION                    ((CK_ULONG)0x00000004)
#define CKF_RW_SESSION                        ((CK_ULONG)0x00000002)

// User types
#define CKU_SO                                ((CK_ULONG)0)
#define CKU_USER                              ((CK_ULONG)1)

// Object classes
#define CKO_CERTIFICATE                       ((CK_ULONG)0x00000001)
#define CKO_PRIVATE_KEY                       ((CK_ULONG)0x00000003)

// Certificate types
#define CKC_X_509                             ((CK_ULONG)0x00000000)

// Key types
#define CKK_RSA                               ((CK_ULONG)0x00000000)
#define CKK_EC                                ((CK_ULONG)0x00000003)

// Attribute types
#define CKA_CLASS                             ((CK_ULONG)0x00000000)
#define CKA_TOKEN                             ((CK_ULONG)0x00000001)
#define CKA_PRIVATE                           ((CK_ULONG)0x00000002)
#define CKA_LABEL                             ((CK_ULONG)0x00000003)
#define CKA_VALUE                             ((CK_ULONG)0x00000011)
#define CKA_CERTIFICATE_TYPE                  ((CK_ULONG)0x00000080)
#define CKA_SUBJECT                           ((CK_ULONG)0x00000081)
#define CKA_ID                                ((CK_ULONG)0x00000102)
#define CKA_ISSUER                            ((CK_ULONG)0x00000083)
#define CKA_SERIAL_NUMBER                     ((CK_ULONG)0x00000084)
#define CKA_KEY_TYPE                          ((CK_ULONG)0x00000100)
#define CKA_MODULUS_BITS                      ((CK_ULONG)0x00000121)
#define CKA_EC_PARAMS                         ((CK_ULONG)0x00000180)

// Mechanisms
#define CKM_RSA_PKCS                          ((CK_ULONG)0x00000001)
#define CKM_SHA256_RSA_PKCS                   ((CK_ULONG)0x00000040)
#define CKM_ECDSA                             ((CK_ULONG)0x00001041)
#define CKM_ECDSA_SHA256                      ((CK_ULONG)0x00001044)

// Structures
typedef struct CK_VERSION {
    CK_BYTE major;
    CK_BYTE minor;
} CK_VERSION;

typedef struct CK_INFO {
    CK_VERSION cryptokiVersion;
    CK_BYTE manufacturerID[32];
    CK_ULONG flags;
    CK_BYTE libraryDescription[32];
    CK_VERSION libraryVersion;
} CK_INFO;

typedef struct CK_SLOT_INFO {
    CK_BYTE slotDescription[64];
    CK_BYTE manufacturerID[32];
    CK_ULONG flags;
    CK_VERSION hardwareVersion;
    CK_VERSION firmwareVersion;
} CK_SLOT_INFO;

typedef struct CK_TOKEN_INFO {
    CK_BYTE label[32];
    CK_BYTE manufacturerID[32];
    CK_BYTE model[16];
    CK_BYTE serialNumber[16];
    CK_ULONG flags;
    CK_ULONG ulMaxSessionCount;
    CK_ULONG ulSessionCount;
    CK_ULONG ulMaxRwSessionCount;
    CK_ULONG ulRwSessionCount;
    CK_ULONG ulMaxPinLen;
    CK_ULONG ulMinPinLen;
    CK_ULONG ulTotalPublicMemory;
    CK_ULONG ulFreePublicMemory;
    CK_ULONG ulTotalPrivateMemory;
    CK_ULONG ulFreePrivateMemory;
    CK_VERSION hardwareVersion;
    CK_VERSION firmwareVersion;
    CK_BYTE utcTime[16];
} CK_TOKEN_INFO;

typedef struct CK_SESSION_INFO {
    CK_SLOT_ID slotID;
    CK_ULONG state;
    CK_ULONG flags;
    CK_ULONG ulDeviceError;
} CK_SESSION_INFO;

typedef struct CK_ATTRIBUTE {
    CK_ULONG type;
    CK_VOID_PTR pValue;
    CK_ULONG ulValueLen;
} CK_ATTRIBUTE;

typedef struct CK_MECHANISM {
    CK_ULONG mechanism;
    CK_VOID_PTR pParameter;
    CK_ULONG ulParameterLen;
} CK_MECHANISM;

// Function list structure (PKCS#11 standard)
typedef struct CK_FUNCTION_LIST CK_FUNCTION_LIST;
typedef CK_FUNCTION_LIST* CK_FUNCTION_LIST_PTR;
typedef CK_FUNCTION_LIST_PTR* CK_FUNCTION_LIST_PTR_PTR;

// Function declarations
#ifdef __cplusplus
extern "C" {
#endif

// Get function list (PKCS#11 standard way)
CK_RV C_GetFunctionList(CK_FUNCTION_LIST_PTR_PTR ppFunctionList);

// Initialize/Finalize
CK_RV C_Initialize(CK_VOID_PTR pInitArgs);
CK_RV C_Finalize(CK_VOID_PTR pReserved);
CK_RV C_GetInfo(CK_INFO* pInfo);

// Slot and token management
CK_RV C_GetSlotList(CK_BYTE tokenPresent, CK_SLOT_ID* pSlotList, CK_ULONG* pulCount);
CK_RV C_GetSlotInfo(CK_SLOT_ID slotID, CK_SLOT_INFO* pInfo);
CK_RV C_GetTokenInfo(CK_SLOT_ID slotID, CK_TOKEN_INFO* pInfo);

// Session management
CK_RV C_OpenSession(CK_SLOT_ID slotID, CK_ULONG flags, CK_VOID_PTR pApplication, 
                    void* Notify, CK_SESSION_HANDLE* phSession);
CK_RV C_CloseSession(CK_SESSION_HANDLE hSession);
CK_RV C_CloseAllSessions(CK_SLOT_ID slotID);
CK_RV C_GetSessionInfo(CK_SESSION_HANDLE hSession, CK_SESSION_INFO* pInfo);

// Authentication
CK_RV C_Login(CK_SESSION_HANDLE hSession, CK_ULONG userType, 
              CK_BYTE* pPin, CK_ULONG ulPinLen);
CK_RV C_Logout(CK_SESSION_HANDLE hSession);

// Object management
CK_RV C_FindObjectsInit(CK_SESSION_HANDLE hSession, CK_ATTRIBUTE* pTemplate, 
                        CK_ULONG ulCount);
CK_RV C_FindObjects(CK_SESSION_HANDLE hSession, CK_OBJECT_HANDLE* phObject, 
                    CK_ULONG ulMaxObjectCount, CK_ULONG* pulObjectCount);
CK_RV C_FindObjectsFinal(CK_SESSION_HANDLE hSession);
CK_RV C_GetAttributeValue(CK_SESSION_HANDLE hSession, CK_OBJECT_HANDLE hObject, 
                          CK_ATTRIBUTE* pTemplate, CK_ULONG ulCount);

// Cryptographic operations
CK_RV C_SignInit(CK_SESSION_HANDLE hSession, CK_MECHANISM* pMechanism, 
                 CK_OBJECT_HANDLE hKey);
CK_RV C_Sign(CK_SESSION_HANDLE hSession, CK_BYTE* pData, CK_ULONG ulDataLen, 
             CK_BYTE* pSignature, CK_ULONG* pulSignatureLen);

CK_RV C_DecryptInit(CK_SESSION_HANDLE hSession, CK_MECHANISM* pMechanism, 
                    CK_OBJECT_HANDLE hKey);
CK_RV C_Decrypt(CK_SESSION_HANDLE hSession, CK_BYTE* pEncryptedData, 
                CK_ULONG ulEncryptedDataLen, CK_BYTE* pData, CK_ULONG* pulDataLen);

#ifdef __cplusplus
}
#endif

#endif /* PKCS11Native_h */
