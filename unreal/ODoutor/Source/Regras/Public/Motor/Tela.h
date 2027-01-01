// Nós de cena sem desenho: textos, botões e listas que as telas do jogo usam.
// As telas traduzidas mexem nestes nós. O Unreal lê os nós a cada quadro e desenha os seus próprios textos e botões.
#pragma once

#include <map>

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API No : Objeto {
	std::string nome;
	std::map<std::string, Var> valores;  // text, visible, disabled... Os que faltam valem o padrão do Godot
	std::map<std::string, Sinal> sinais;  // pressed e text_submitted
	std::map<std::string, Var> marcas;  // set_meta
	std::vector<std::shared_ptr<No>> filhos;
	No* pai = nullptr;
	bool em_cena = false;

	Var le(const Var& qual) const override;
	void por(const Var& qual, const Var& valor) override;
	Var chama(const std::string& metodo, const Args& a) override;
	bool tem(const std::string& qual) const override;

	std::shared_ptr<No> achar(const std::string& caminho, bool criar = true);
	std::shared_ptr<No> meu();
	void juntar(const std::shared_ptr<No>& filho);
	void soltar(const No* filho);
	std::string texto() const;
	bool liga(const char* qual) const;  // o valor de visible, disabled...
};

// Muda a cada troca de texto, botão ou visibilidade. Se o número é o mesmo do quadro anterior, nada a redesenhar.
REGRAS_API uint64_t& mudancas();

// Partida, Som, Preferencias, Toque: os que existem uma vez só.
REGRAS_API Var do_jogo(const std::string& nome);
REGRAS_API void largar_o_jogo();  // esquece todos, para começar de novo

inline Var is_instance_valid_(const Var& v) { return v.tipo() == Tipo::OBJETO; }

// O que só o motor sabe fazer. Sem motor, ninguém ouve nada, e a conversa segue igual.
struct REGRAS_API Motor {
	static double (*falar)(const std::vector<std::string>& gravacoes, const std::string& quem, const std::string& texto);  // devolve os segundos
	static void (*calar)();
	static void (*tocar)(const std::string& som);
};

// Os pedaços gravados de uma frase, e o nome do arquivo de cada um. É a conta de som/som.gd.
REGRAS_API std::string arquivo_da_fala(const std::string& quem, const std::string& texto);

}  // namespace doutor
