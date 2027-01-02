// REGRAS_API marca o que o resto do programa pode usar desta biblioteca. Quem a define é o Unreal, com palavras
// que só existem nos arquivos dele. Como as regras não incluem nada do Unreal, essas palavras são ditas aqui.
#pragma once

#ifndef REGRAS_API
#define REGRAS_API  // fora do Unreal, não há biblioteca para exportar
#endif

#ifndef DLLEXPORT
#ifdef _WIN32
#define DLLEXPORT __declspec(dllexport)
#define DLLIMPORT __declspec(dllimport)
#else
#define DLLEXPORT __attribute__((visibility("default")))
#define DLLIMPORT __attribute__((visibility("default")))
#endif
#endif
