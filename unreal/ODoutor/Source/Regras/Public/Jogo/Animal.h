// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/animal.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Animal : No {
	static Var ALTO;
	static Var PERTO_DO_DONO;
	static Var SUSTO;
	static Var JEITOS;
	static Var PASSOS;
	Fixo nome = ""_t;
	Fixo tipo = ""_t;
	Fixo centro = Vector3::ZERO_;
	Fixo cercado = 0.0;
	Fixo onde = Vector3::ZERO_;
	Fixo rumo = 0.0;
	Fixo estado = "parado"_t;
	Fixo destino = Vector3::ZERO_;
	Fixo falta = 0.0;
	Fixo velocidade = 0.0;
	Fixo fase = 0.0;
	Fixo tempo = 0.0;
	Fixo contente = 0.0;
	Fixo voo = 0.0;
	Var dado;

	Animal();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void passar(Flu segundos, Var doutor, Flu pressa);
	Bol amigo();
	Var na_rua(Var ponto);
	void decidir(Var doutor, Flu pressa);
	void fugir(Flu segundos, Var de_quem, Flu metros);
	void receber_carinho();
	void mover(Flu segundos, Var doutor);
	void planar();
	Bol de_asa_aberta();
	Var pose();
};

}  // namespace doutor
