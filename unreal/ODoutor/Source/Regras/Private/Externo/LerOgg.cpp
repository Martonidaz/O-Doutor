// Lê as falas e os sons, que são .ogg. Quem faz a conta é stb_vorbis, de Sean Barrett e outros (MIT ou domínio público).
// A licença está no fim de stb_vorbis.inl, que é o stb_vorbis.c de github.com/nothings/stb, sem mudança.
#include "Motor/Jogo.h"
#include "Motor/Var.h"

#if defined(__clang__)
#pragma clang diagnostic ignored "-Weverything"
#elif defined(_MSC_VER)
#pragma warning(push, 0)
#pragma warning(disable : 4244 4245 4456 4457 4701 4706 6001 6011 6262 6385 6386)
#endif
#define STB_VORBIS_NO_STDIO
#define STB_VORBIS_NO_PUSHDATA_API
#include "stb_vorbis.inl"
#undef L
#undef C
#undef R
#if defined(_MSC_VER) && !defined(__clang__)
#pragma warning(pop)
#endif

namespace doutor {

Gravacao ler_ogg(const std::string& arquivo) {
	Gravacao g;
	std::string dados;
	if (!Pastas::ler_arquivo(arquivo, dados)) {
		return g;
	}
	short* ondas = nullptr;
	const int pontos = stb_vorbis_decode_memory(reinterpret_cast<const unsigned char*>(dados.data()), static_cast<int>(dados.size()), &g.canais, &g.por_segundo, &ondas);
	if (pontos <= 0) {
		return Gravacao();
	}
	g.ondas.assign(ondas, ondas + static_cast<size_t>(pontos) * static_cast<size_t>(g.canais));
	std::free(ondas);
	return g;
}

}  // namespace doutor
