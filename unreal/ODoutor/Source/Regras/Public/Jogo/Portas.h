// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/portas.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Portas : No {
	static Var FLAGRANTE;
	static Var CASA_DO_BENTO;
	Var vila;
	Var textos = Var::dicio({});
	Var tudo = Var::dicio({});
	Fixo fichas = Var::dicio({});
	Fixo portas = Var::dicio({});
	Fixo dentro = ""_t;
	Var dono;
	Var companheiro;
	Fixo id_do_companheiro = ""_t;
	Fixo bem_vindo = false;
	Fixo objeto = Var::dicio({});

	Portas();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void comecar(Var dona);
	void morar(Tex id, Var ficha);
	void por_na_casa(Tex id, Var ficha, Int casa);
	Bol em_casa(Tex id);
	Var na_rua(Tex id);
	void chegar_perto(Var _pessoa);
	void chamar(Tex id);
	void ninguem_responde(Tex id, Tex como);
	void despedir(Tex _id);
	void forcar(Tex id);
	void entrar(Tex id, Tex como);
	void voltar_a_sala();
	Tex sem_tecla(Tex texto);
	void viver(Var cena);
	void depois_da_escolha(Var resultado);
	void mexer();
	void roubar_gaveta();
	void flagrar();
	void expulsar();
	void tomar_cafe();
	void sair();
	Bol entregar_aqui(Tex id);
	void instalar(Tex id, Var ficha, Var casa);
	Tex quem_mora_junto(Tex id);
	Tex quem_atende(Tex id);
	Tex quando();
	Var opcao(Tex texto, Var acao, Bol ativa = true);
	Tex escrever(Tex texto, Tex id);
	void contar(Tex texto, Tex id);
	void perguntar(Tex id, Tex fala, Var respostas, Var depois, Bol de_todos = false);
	void resolver(Tex id, Var resposta, Var depois, Bol de_todos = false);
	void mudar(Tex id, Var efeito);
	void uma_vez_por_dia(Tex chave, Tex id, Var efeito);
	Int acolhida(Tex id);
	void receber(Tex id);
	Tex como_vai(Tex id);
	void dizer_na_porta(Tex id, Tex texto, Var quem = Var());
	void pedir_para_entrar(Tex id);
	Var engrossar(Tex id);
	void errar_de_casa(Tex id);
	void falar();
	void responder(Tex texto, Var id = Var());
	void mostrar(Tex texto, Var id = Var());
	Var favor_na_mao();
	Var favor_daqui(Var id = Var());
	void oferecer_ajuda();
	void pedir(Var favor);
	Var para_quem_recebe(Var resposta);
	Int posicao_na_fila(Tex id);
};

}  // namespace doutor
