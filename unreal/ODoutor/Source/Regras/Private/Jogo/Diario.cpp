// Escrito por ferramentas/gd_para_cpp.py a partir de registro/diario.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Diario.h"


namespace doutor {

// Grava cada decisão como uma linha JSON (formato JSONL), a camada bronze dos dados.

// Para quem joga sem o repositório. "user://" é a pasta de dados que o Godot dá ao jogo.
Var Diario::DIARIO_DO_JOGADOR;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Diario::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	DIARIO_DO_JOGADOR = "user://consultas.jsonl"_t;
}

Var Diario::criar_evento(Int dia, Tex paciente, Tex acao, Var resultado, Var doenca, Tex remedio) {
	return Var::dicio({{"id_evento", Crypto::new_().chama("generate_random_bytes", {16}).hex_encode()}, {"dia", dia}, {"paciente", paciente}, {"acao", acao}, {"acertou", resultado.at("acertou")}, {"dinheiro", resultado.at("dinheiro")}, {"honra", resultado.at("honra")}, {"doenca", doenca}, {"remedio", (remedio != ""_t ? Var(remedio) : Var(Var()))}});
}

// 16 bytes aleatórios viram 32 letras e números: na prática, nunca se repete.
// Acrescenta o evento no fim do arquivo. Devolve OK ou o código do erro.
Var Diario::gravar(Var evento, Tex caminho) {
	Fixo erro = DirAccess::make_dir_recursive_absolute(caminho.get_base_dir());
	if (erro != 0) {
		return erro;
	}
	// READ_WRITE preserva o que já existe, mas não cria arquivo; WRITE cria.
	Fixo existe = FileAccess::file_exists(caminho);
	Fixo arquivo = FileAccess::open(caminho, (existe ? Var(FileAccess::READ_WRITE_) : Var(FileAccess::WRITE_)));
	if (arquivo == Var()) {
		return FileAccess::get_open_error();
	}
	Fixo tamanho = arquivo.chama("get_length", {});
	if (tamanho > 0) {
		// Se a última linha não terminou em quebra de linha, termina agora.
		arquivo.chama("seek", {tamanho - 1});
		Fixo falta_quebra = arquivo.chama("get_8", {}) != 10;  // 10 é o código de "\n"
		arquivo.chama("seek_end", {});
		if (falta_quebra) {
			arquivo.chama("store_string", {"\n"_t});
		}
	}
	// "" = sem recuo (uma linha só); false = não reordenar os campos.
	arquivo.chama("store_string", {JSON::stringify(evento, ""_t, false) + "\n"_t});
	arquivo.chama("flush", {});
	return arquivo.chama("get_error", {});
}

// Dentro do repositório, grava onde o dbt lê; fora dele, na pasta do jogador.
Tex Diario::caminho_padrao() {
	return caminho_a_partir_de(ProjectSettings::globalize_path("res://"_t));
}

// Sobe de pasta em pasta até achar a que tem .git, a raiz do repositório.
Tex Diario::caminho_a_partir_de(Tex inicio) {
	Fixo pasta = inicio.trim_suffix("/"_t);
	while (pasta != ""_t && pasta != pasta.get_base_dir()) {
		Fixo git = pasta.path_join(".git"_t);
		if (DirAccess::dir_exists_absolute(git) || FileAccess::file_exists(git)) {
			return pasta.path_join("dados/bronze/consultas.jsonl"_t);
		}
		pasta = pasta.get_base_dir();
	}
	return DIARIO_DO_JOGADOR;
}

static const Classe::Registro registro_Diario("diario", {
	{"criar_evento", [](const Args& a) -> Var { return a.size() <= 4 ? Var(Diario::criar_evento(a[0], a[1], a[2], a[3])) : a.size() <= 5 ? Var(Diario::criar_evento(a[0], a[1], a[2], a[3], a[4])) : Var(Diario::criar_evento(a[0], a[1], a[2], a[3], a[4], a[5])); }},
	{"gravar", [](const Args& a) -> Var { return Var(Diario::gravar(a[0], a[1])); }},
	{"caminho_padrao", [](const Args& a) -> Var { return Var(Diario::caminho_padrao()); }},
	{"caminho_a_partir_de", [](const Args& a) -> Var { return Var(Diario::caminho_a_partir_de(a[0])); }},
}, &Diario::preparar);

}  // namespace doutor
