// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/passante.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Passante : No {
	static Var ANDAR;
	static Var PERTO;
	Fixo nome = ""_t;
	Fixo voz = ""_t;
	Fixo onde = Vector3::ZERO_;
	Fixo rumo = 0.0;
	Fixo velocidade = Vector3::ZERO_;
	Var caminhos = Var::lista({});
	Fixo destino = Vector3::INF_;
	Fixo falta = 0.0;
	Fixo calado = 0.0;
	Var dado;
	Fixo parede = Vector3::ZERO_;
	Fixo bateu = false;
	Fixo lado = 0.0;
	Fixo solto = 99.0;
	Fixo travado = 0.0;

	Passante();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void passar(Flu segundos);
	Bol passear();
	Var proximo_ponto();
	Var desviar(Var direcao, Flu segundos);
	Var ao_longo();
	void ficou_em(Var ponto, Var encostou);
};

}  // namespace doutor
