// Escrito por ferramentas/gd_para_cpp.py a partir de telas/consulta.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

#include "Jogo/Diario.h"
namespace doutor {

struct REGRAS_API Consulta : No {
	Sinal terminou;
	static Var ARQUIVO_DE_TEXTOS;
	static Var ARQUIVO_DOS_CASOS;
	static Var CENAS;
	Fixo na_vila = false;
	Var encenar;
	Var gesto;
	Fixo caminho_do_diario = Diario::caminho_padrao();
	Fixo dado = novo<Dado>();
	Var textos = Var::dicio({});
	Var asseio = JSON::parse_string(FileAccess::get_file_as_string("res://textos/asseio.json"_t));
	Var maleta = JSON::parse_string(FileAccess::get_file_as_string("res://textos/maleta.json"_t));
	Var casos = Var::dicio({});
	Var vez = Var::dicio({});
	Fixo tipo = "doente"_t;
	Fixo lembra = ""_t;
	Var passos = Var::lista({});
	Fixo trato = Var::dicio({});
	Var ficha = Var::dicio({});
	Var paciente = Var::dicio({});
	Fixo respostas = Var::dicio({});
	Fixo perguntas_feitas = 0;
	Fixo examinou = false;
	Fixo jeito = "simples"_t;
	Var titulo;
	Var lugar;
	Var historia;
	Var caderno;
	Var perguntas;
	Var opcoes;
	Var remedios;
	Var resultado;
	Var aviso;
	Var recomecar;

	Consulta();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void _ready();
	void comecar();
	void narrar_chegada();
	Tex texto_do_prontuario();
	Var receitas();
	void prender(Var novo_, Bol precisa);
	void botao_de_buscar(Var onde);
	void mostrar_opcoes();
	void ver_de_longe();
	void descobrir(Tex sinal);
	void mostrar_remedios();
	void vender();
	void mostrar_receitas(Tex acao);
	void botao_do_jeito();
	void abrir_remedios();
	void mostrar_ferida();
	void cuidar(Tex passo);
	void fechar_ferida();
	Var pedido();
	void mostrar_pedido();
	Bol pode(Var resposta);
	void responder(Tex qual, Var resposta);
	Bol regatear(Var depois);
	Var botao(Var onde, Tex texto, Var acao);
	void esvaziar(Var onde);
	void escolher(Tex acao, Tex remedio = ""_t, Var receita = Var::dicio({}));
	Var extra();
	void concluir(Var efeito);
	void registrar(Tex acao, Var efeito, Tex doenca, Tex remedio);
	Int minutos();
	Tex texto_do_caderno();
};

}  // namespace doutor
