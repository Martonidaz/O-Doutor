#include "Tela.h"

#include "Motor/Jogo.h"
#include "ODoutor.h"
#include "Styling/CoreStyle.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Input/SButton.h"
#include "Widgets/Input/SEditableTextBox.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/Layout/SScrollBox.h"
#include "Widgets/Notifications/SProgressBar.h"
#include "Widgets/SBoxPanel.h"
#include "Widgets/SOverlay.h"
#include "Widgets/Text/STextBlock.h"

static const FLinearColor PAPEL(0.016f, 0.010f, 0.007f, 0.94f);  // o fundo do painel
static const FLinearColor TINTA_CLARA(0.90f, 0.80f, 0.62f);
static const FLinearColor TINTA_FRACA(0.55f, 0.47f, 0.36f);
static const FLinearColor OURO(1.0f, 0.68f, 0.14f);

static TSharedRef<STextBlock> Escrito(int32 Tamanho, const FLinearColor& Cor, const TCHAR* Jeito = TEXT("Regular"))
{
	return SNew(STextBlock)
		.Font(FCoreStyle::GetDefaultFontStyle(Jeito, Tamanho))
		.ColorAndOpacity(Cor)
		.ShadowOffset(FVector2D(1, 1))
		.ShadowColorAndOpacity(FLinearColor(0, 0, 0, 0.8f))
		.AutoWrapText(true);
}

void STelaDoJogo::Construct(const FArguments& Argumentos)
{
	ChildSlot
	[
		SNew(SOverlay)
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(28)
		[
			SNew(SBox).WidthOverride(620)
			[
				// O fundo escuro e transparente deixa ler as letras claras contra o céu claro.
				SNew(SBorder).BorderImage(FCoreStyle::Get().GetBrush("WhiteBrush")).BorderBackgroundColor(FLinearColor(0.02f, 0.012f, 0.006f, 0.55f)).Padding(14)
				[
				SNew(SVerticalBox)
				+ SVerticalBox::Slot().AutoHeight() [ SAssignNew(Contas, STextBlock).Font(FCoreStyle::GetDefaultFontStyle("Bold", 18)).ColorAndOpacity(OURO) ]
				+ SVerticalBox::Slot().AutoHeight().Padding(0, 6) [ SAssignNew(Objetivo, STextBlock).Font(FCoreStyle::GetDefaultFontStyle("Bold", 17)).ColorAndOpacity(TINTA_CLARA).AutoWrapText(true).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(FLinearColor(0, 0, 0, 0.8f)) ]
				+ SVerticalBox::Slot().AutoHeight().Padding(0, 6) [ SAssignNew(Noticias, STextBlock).Font(FCoreStyle::GetDefaultFontStyle("Regular", 16)).ColorAndOpacity(TINTA_CLARA).AutoWrapText(true).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(FLinearColor(0, 0, 0, 0.8f)) ]
				]
			]
		]
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Bottom).Padding(0, 0, 0, 70)
		[
			SNew(SBox).WidthOverride(900)
			[
				SNew(SVerticalBox)
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ SAssignNew(Legenda, STextBlock).Font(FCoreStyle::GetDefaultFontStyle("Italic", 17)).WrapTextAt(900.f).Justification(ETextJustify::Center).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(FLinearColor(0, 0, 0, 0.8f)) ]
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 14) [ SAssignNew(Dica, STextBlock).Font(FCoreStyle::GetDefaultFontStyle("Bold", 16)).ColorAndOpacity(OURO).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(FLinearColor(0, 0, 0, 0.8f)) ]
			]
		]
		// O painel cobre a direita da tela, como no Godot: a pessoa com quem se fala fica à esquerda.
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Fill)
		[
			SAssignNew(Painel, SBorder)
			.BorderImage(FCoreStyle::Get().GetBrush("WhiteBrush"))
			.BorderBackgroundColor(PAPEL)
			.Padding(FMargin(32, 28))
			.Visibility(EVisibility::Collapsed)
			[
				SNew(SBox).WidthOverride(820)
				[
					SNew(SScrollBox)
					+ SScrollBox::Slot() [ SAssignNew(Coluna, SVerticalBox) ]
				]
			]
		]
	];
}

// Não é o Tick do próprio Slate: aquele roda no meio do desenho, e trocar os botões ali embaralha o painel.
void STelaDoJogo::Atualizar(float Segundos)
{
	ProximaDica -= Segundos;
	const uint64 Nova = doutor::Jogo::versao();
	if (Nova != Vista)
	{
		Vista = Nova;
		RefazerPainel();
	}
	else if (ProximaDica <= 0)  // o que há por perto muda com os passos, e não com a versão. Cinco vezes por segundo basta
	{
		ProximaDica = 0.2;
		const doutor::NaTela Q = doutor::Jogo::quadro();
		Dica->SetText(FText::FromString(Texto(Q.dica)));
		if (Paciencia && Q.paciencia >= 0)
		{
			Paciencia->SetPercent(static_cast<float>(Q.paciencia));
		}
	}
}

void STelaDoJogo::RefazerPainel()
{
	const doutor::NaTela Q = doutor::Jogo::quadro();
	const auto Por = [](const TSharedPtr<STextBlock>& Onde, const std::string& Oque) { Onde->SetText(FText::FromString(Texto(Oque))); };
	Por(Contas, Q.contas);
	Por(Objetivo, Q.objetivo);
	Por(Noticias, Q.noticias);
	Por(Dica, Q.dica);
	Por(Legenda, Q.legenda);
	Objetivo->SetVisibility(Q.aberto ? EVisibility::Collapsed : EVisibility::Visible);  // por cima da cena da conversa, só as moedas
	Noticias->SetVisibility(Objetivo->GetVisibility());
	Painel->SetVisibility(Q.aberto ? EVisibility::Visible : EVisibility::Collapsed);
	Coluna->ClearChildren();
	Paciencia.Reset();
	if (!Q.aberto)
	{
		return;
	}
	const auto Linha = [this](const std::string& Oque, int32 Tamanho, const FLinearColor& Cor, const TCHAR* Jeito = TEXT("Regular"))
	{
		if (!Oque.empty())
		{
			const TSharedRef<STextBlock> Novo = Escrito(Tamanho, Cor, Jeito);
			Novo->SetText(FText::FromString(Texto(Oque)));
			Coluna->AddSlot().AutoHeight().Padding(0, 0, 0, 14) [ Novo ];
		}
	};
	Linha(Q.titulo, 24, OURO, TEXT("Bold"));
	Linha(Q.lugar, 12, TINTA_FRACA);
	Linha(Q.texto, 16, TINTA_CLARA);
	Linha(Q.caderno, 13, TINTA_FRACA);
	if (Q.paciencia >= 0)
	{
		Coluna->AddSlot().AutoHeight().Padding(0, 0, 0, 12)
		[
			SNew(SBox).HeightOverride(6) [ SAssignNew(Paciencia, SProgressBar).Percent(static_cast<float>(Q.paciencia)).FillColorAndOpacity(OURO) ]
		];
	}
	if (Q.pede_nome)
	{
		Coluna->AddSlot().AutoHeight().Padding(0, 0, 0, 12)
		[
			SNew(SEditableTextBox)
			.Text(FText::FromString(Texto(Q.nome_escrito)))
			.Font(FCoreStyle::GetDefaultFontStyle("Regular", 18))
			.OnTextChanged_Lambda([this](const FText& Escrita)
			{
				doutor::Jogo::escrever(ParaRegras(Escrita.ToString()));
				Vista = doutor::Jogo::versao();  // só o campo mudou: refazer o painel agora apagaria o cursor
			})
			.OnTextCommitted_Lambda([](const FText&, ETextCommit::Type Como)
			{
				if (Como == ETextCommit::OnEnter)
				{
					doutor::Jogo::confirmar();
				}
			})
		];
	}
	for (int32 I = 0; I < static_cast<int32>(Q.botoes.size()); ++I)
	{
		const FString Numero = I < 9 ? FString::Printf(TEXT("%d   "), I + 1) : FString(TEXT("     "));
		Coluna->AddSlot().AutoHeight().Padding(0, 0, 0, 6)
		[
			SNew(SButton)
			.IsEnabled(Q.botoes[I].ativo)
			.IsFocusable(false)  // com o teclado preso num botão, as teclas 1 a 9 não chegariam a Comando.cpp
			.ContentPadding(FMargin(14, 9))
			.OnClicked_Lambda([I]()
			{
				doutor::Jogo::apertar(I);
				return FReply::Handled();
			})
			[
				SNew(STextBlock)
				.Text(FText::FromString(Numero + Texto(Q.botoes[I].texto)))
				.Font(FCoreStyle::GetDefaultFontStyle("Regular", 15))
				.AutoWrapText(true)
			]
		];
	}
	Linha(Q.ajuda, 11, TINTA_FRACA);
}
