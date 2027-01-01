// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/painel.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Painel : No {
	Var saida;
	Fixo espera = 0.0;
	Fixo espera_toda = 0.0;
	Var ao_cansar;

	Painel();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void passar(Flu delta);
	void esperar(Flu segundos, Var acao);
	void ajudar(Tex texto);
	void mostrar(Tex titulo, Tex texto, Var opcoes, Int colunas = 1, Int foco = 0);
	void pedir_nome(Tex sugestao, Int limite, Var confirmar);
	Tex nome_escrito();
};

}  // namespace doutor
