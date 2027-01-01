#pragma once

#include "CoreMinimal.h"
#include "Widgets/SCompoundWidget.h"

class SBorder;
class SProgressBar;
class STextBlock;
class SVerticalBox;

// Tudo o que se lê: o objetivo, as notícias, a dica, a legenda e o painel com os botões.
// Ela não sabe nada do jogo: pergunta doutor::Jogo::quadro() e mostra a resposta.
class STelaDoJogo : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(STelaDoJogo) {}
	SLATE_END_ARGS()

	void Construct(const FArguments& Argumentos);
	virtual void Tick(const FGeometry& Geometria, const double Agora, const float Segundos) override;

private:
	void RefazerPainel();

	TSharedPtr<STextBlock> Objetivo, Noticias, Contas, Dica, Legenda;
	TSharedPtr<SBorder> Painel;
	TSharedPtr<SVerticalBox> Coluna;
	TSharedPtr<SProgressBar> Paciencia;
	uint64 Vista = MAX_uint64;  // a versão da tela que está desenhada
	double ProximaDica = 0;
};
