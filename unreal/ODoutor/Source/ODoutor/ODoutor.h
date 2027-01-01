#pragma once

#include "CoreMinimal.h"

#include <string>

DECLARE_LOG_CATEGORY_EXTERN(LogODoutor, Log, All);

// As regras falam em std::string, com acentos em UTF-8. O Unreal fala em FString.
inline FString Texto(const std::string& t) { return FString(UTF8_TO_TCHAR(t.c_str())); }
inline std::string ParaRegras(const FString& t) { return std::string(TCHAR_TO_UTF8(*t)); }

// A pasta com a vila exportada, as frases e as gravações: Content/Dados.
std::string PastaDosDados();
