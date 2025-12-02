
#ifndef ___CRYPTOKI_H_INC___
#define ___CRYPTOKI_H_INC___

/* Specifies that the function is a DLL entry point. */

#if defined(WIN32) || defined(_WIN32)
#define CK_IMPORT_SPEC __declspec(dllimport)
#pragma pack(push, cryptoki, 1)
#else
#define CK_IMPORT_SPEC
#endif

/* Define TRUSTOKENP11LIB_EXPORTS during the build of cryptoki libraries. Do
 * not define it in applications.
 */
#ifdef TRUSTOKENP11LIB_EXPORTS
 /* Specified that the function is an exported DLL entry point. */
#define CK_EXPORT_SPEC __declspec(dllexport)
#else
#define CK_EXPORT_SPEC CK_IMPORT_SPEC
#endif

 /* Ensures the calling convention for Win32 builds */
#if defined(WIN32) || defined(_WIN32)
#define CK_CALL_SPEC __cdecl
#else
#define CK_CALL_SPEC
#endif

#define CK_PTR *

#if defined(WIN32) || defined(_WIN32)
#define CK_DEFINE_FUNCTION(returnType, name) \
  returnType CK_EXPORT_SPEC CK_CALL_SPEC name

#define CK_DECLARE_FUNCTION(returnType, name) \
  returnType CK_EXPORT_SPEC CK_CALL_SPEC name

#define CK_DECLARE_FUNCTION_POINTER(returnType, name) \
  returnType CK_IMPORT_SPEC (CK_CALL_SPEC CK_PTR name)

#define CK_CALLBACK_FUNCTION(returnType, name) \
  returnType (CK_CALL_SPEC CK_PTR name)
#else
#define CK_DEFINE_FUNCTION(returnType, name) \
  returnType name

#define CK_DECLARE_FUNCTION(returnType, name) \
  returnType name

#define CK_DECLARE_FUNCTION_POINTER(returnType, name) \
  returnType (* name)

#define CK_CALLBACK_FUNCTION(returnType, name) \
  returnType ( * name)
#endif

#ifndef NULL_PTR
#define NULL_PTR 0
#endif

#include "cdac_pkcs11.h"

#if defined(WIN32) || defined(_WIN32)
#pragma pack(pop, cryptoki)
#endif

#endif /* ___CRYPTOKI_H_INC___ */
