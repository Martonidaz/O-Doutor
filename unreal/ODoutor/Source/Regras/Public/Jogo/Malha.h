// Escrito por ferramentas/gd_para_cpp.py a partir de vila/malha.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Malha : Objeto {
	static Var detalhe;
	Fixo pontos = Var::lista({});
	Fixo normais = Var::lista({});
	Fixo cores = Var::lista({});
	Fixo indices = Var::lista_de(0);

	Malha();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	Var fechar();
	void ponto(Var lugar, Var normal, Var cor);
	void bola(Var centro, Var raios, Var cor, Int lados = 10, Int aneis = 6, Var giro = Basis::IDENTITY_);
	void costurar(Int base, Int linhas, Int colunas);
	void torno(Var aneis, Var tinta, Int lados = 14, Flu de = 0.0, Var ate = TAU_, Var centro = Vector3::ZERO_);
	static Var alisar(Var aneis, Int vezes);
	void cano(Var de, Var ate, Flu raio_de, Flu raio_ate, Var cor, Int lados = 6);
	void meia_lua(Flu raio_embaixo, Flu raio_em_cima, Flu altura, Var cor);
	void caixa(Var centro, Var tamanho, Var cor, Var giro = Basis::IDENTITY_);
};

}  // namespace doutor
