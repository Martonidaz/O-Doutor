// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/aldeia.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

#include "Jogo/Rua.h"
#include "Jogo/Portas.h"
#include "Jogo/Lida.h"
#include "Jogo/Joao.h"
#include "Jogo/Conversa.h"
#include "Jogo/Calado.h"
#include "Jogo/Caderno.h"
namespace doutor {

struct REGRAS_API Aldeia : No {
	Sinal abriu_consulta;
	Sinal amanheceu;
	Sinal mudou_a_rua;
	static Var ALCANCE;
	Fixo conversando = false;
	Fixo noticias = novo<No>();
	Fixo legenda = novo<No>();
	Fixo objetivo = ""_t;
	Fixo periodo = ""_t;
	Fixo avisou = false;
	Var leva_para = Var::lista({});
	Var interlocutor;
	Fixo quadros = Var::dicio({});
	Var lugares = Var::dicio({});
	Var painel;
	Fixo doutor = Vector3::ZERO_;
	Var textos = Var::dicio({});
	Var textos_da_consulta = Var::dicio({});
	Var textos_dos_casos = Var::dicio({});
	Var conversas = Var::dicio({});
	Var perigos = Var::dicio({});
	Var visitas = Var::lista({});
	Fixo moradas = novo<Portas>();
	Fixo prosa = novo<Conversa>();
	Fixo caderno = novo<Caderno>();
	Fixo joao = novo<Joao>();
	Fixo rua = novo<Rua>();
	Var donos = Var::dicio({});
	Fixo vida = novo<Lida>();
	Fixo sentimentos = Var::dicio({{"textos", Var::dicio({})}});
	Fixo asseio = Var::dicio({{"textos", Var::dicio({})}});
	Fixo falta = novo<Calado>();
	Fixo gestos = falta;
	Fixo perigo = falta;
	Fixo folclore = falta;
	Fixo propriedade = falta;
	Fixo politica = falta;
	Fixo caminhos = falta;
	Fixo borboleta = Var::dicio({{"socorro", falta}});

	Aldeia();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void comecar(Var onde, Var tela);
	Var ler(Tex nome);
	void amanhecer();
	void passar(Flu segundos);
	void arrumar_a_rua();
	void anoitecer();
	void virar_a_noite();
	void dizer_o_objetivo();
	Var ponto(Var medidas);
	void avisar(Tex texto);
	void legendar(Var _pessoa, Tex quem, Tex texto);
	Var alvos();
	Var alvo_do_morador(Tex quem, Var onde);
	void prosear_solto(Tex quem);
	Var alvo_perto();
	void agir();
	void abrir_consulta();
	void acabou_a_consulta();
	void ver_os_doentes();
	void anotar(Tex nome, Var quadro);
	void encenar(Tex acao, Var quem);
	void abrir_painel();
	void fechar_painel(Bol cala = true);
	void bater(Tex id);
	void visitar(Var visita);
	void afagar(Var bicho);
	void comentar(Flu segundos);
	void colher(Tex erva);
	void entrar();
	void sair();
	void preparar(Tex receita);
	void abrir_loja();
	void comprar(Tex item);
	void misturar_na_mesa(Bol _com_erva);
	void arrumar_prateleira();
	Var corpo_de(Var alguem);
	void dormir();
	Var ficha_de(Tex id);
	Tex contar(Var caso);
	static Tex faixa(Int valor, Int limite_baixo, Int limite_alto);
	Bol tem_conversa(Tex quem);
	void conversar(Tex quem, Var alguem = Var());
	Tex chamado(Tex quem);
	void propor(Tex quem);
	Tex argumento(Tex quem);
	void aceitar(Tex quem);
	void dizer(Tex quem, Tex texto);
	void abrir_bancada();
	void abrir_venenos();
	void explicar_milagre(Var quem);
	Flu hora_de_agora();
	void despedir_falando(Var pessoa, Tex quem, Tex texto);
	void festejar();
	Var quadro_da_vez(Var vez, Tex id);
	Var quadro_na_rua(Tex id);
};

}  // namespace doutor
