#include "Voz.h"

#include "Async/Async.h"
#include "Components/AudioComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Misc/Paths.h"
#include "Motor/Jogo.h"
#include "ODoutor.h"
#include "Sound/SoundWaveProcedural.h"

#include <algorithm>

static UVoz* AVoz = nullptr;  // as regras chamam funções soltas, que precisam achar este objeto

void UVoz::Initialize(FSubsystemCollectionBase& Collection)
{
	Super::Initialize(Collection);
	AVoz = this;
	doutor::Jogo::ligar_som(
		[](const std::vector<std::string>& Arquivos, const doutor::Voz& Voz) { return AVoz ? AVoz->Falar(Arquivos, Voz) : 0.0; },
		[]() { if (AVoz) { AVoz->Calar(); } },
		[](const std::string& Arquivo) { if (AVoz) { AVoz->Tocar(Arquivo); } });
}

void UVoz::Deinitialize()
{
	doutor::Jogo::ligar_som(nullptr, nullptr, nullptr);
	AVoz = nullptr;
	Super::Deinitialize();
}

UAudioComponent* UVoz::Soltar(const std::vector<std::string>& Arquivos, const doutor::Voz& Voz, float Volume, double& Segundos)
{
	Segundos = 0;
	USoundWaveProcedural* Onda = nullptr;
	int32 Canais = 0, PorSegundo = 0;
	for (const std::string& Arquivo : Arquivos)
	{
		doutor::Gravacao G = doutor::ler_ogg(Arquivo);
		doutor::estragar(G, Voz);
		if (G.canais == 0)
		{
			continue;  // fala ainda sem gravação: fica só o texto
		}
		if (!Onda)
		{
			Canais = G.canais;
			PorSegundo = G.por_segundo;
			Onda = NewObject<USoundWaveProcedural>(this);
			Onda->NumChannels = Canais;
			Onda->SetSampleRate(PorSegundo);
			Onda->bLooping = false;
			Onda->SoundGroup = SOUNDGROUP_Voice;
		}
		if (G.canais != Canais || G.por_segundo != PorSegundo)
		{
			UE_LOG(LogODoutor, Warning, TEXT("%s foi gravado de outro jeito e ficou de fora"), *Texto(Arquivo));
			continue;
		}
		Onda->QueueAudio(reinterpret_cast<const uint8*>(G.ondas.data()), static_cast<int32>(G.ondas.size() * sizeof(int16_t)));
		Segundos += static_cast<double>(G.ondas.size()) / Canais / PorSegundo;
	}
	if (!Onda)
	{
		return nullptr;
	}
	Onda->Duration = Segundos;
	UAudioComponent* Tocador = UGameplayStatics::SpawnSound2D(GetGameInstance()->GetWorld(), Onda, Volume);
	if (Tocador)
	{
		// Um som feito na hora não sabe onde acaba: meio segundo depois do fim, alguém o desliga.
		Tocador->StopDelayed(Segundos + 0.5);
	}
	return Tocador;
}

double UVoz::Falar(const std::vector<std::string>& Arquivos, const doutor::Voz& Voz)
{
	Calar();
	double Segundos = 0;
	Boca = Soltar(Arquivos, Voz, 1.f, Segundos);
	return Segundos;
}

void UVoz::Calar()
{
	if (Boca)
	{
		Boca->Stop();
		Boca = nullptr;
	}
}

void UVoz::Tocar(const std::string& Arquivo, float Volume, float Tom)
{
	double Segundos = 0;
	doutor::Voz Voz;
	Voz.tom = Tom;
	Soltar({Arquivo}, Voz, Volume, Segundos);
}

// --- Música e som de fundo ------------------------------------------------------------

constexpr float ALTURA_DA_MUSICA = 0.45f, ALTURA_DO_FUNDO = 0.7f;  // como em som/som.gd, um pouco abaixo da voz
constexpr float TROCA = 1.2f;  // segundos que uma leva para descer enquanto a outra sobe

USoundWaveProcedural* UVoz::Onda(const doutor::Gravacao& G)
{
	USoundWaveProcedural* Nova = NewObject<USoundWaveProcedural>(this);
	Nova->NumChannels = G.canais;
	Nova->SetSampleRate(G.por_segundo);
	Nova->bLooping = false;
	Nova->SoundGroup = SOUNDGROUP_Music;
	Nova->Duration = static_cast<float>(G.ondas.size()) / G.canais / G.por_segundo;
	Nova->QueueAudio(reinterpret_cast<const uint8*>(G.ondas.data()), static_cast<int32>(G.ondas.size() * sizeof(int16_t)));
	return Nova;
}

// Ler uma música inteira leva tempo: outro núcleo lê, e o jogo não espera.
void UVoz::Entrar(FLongo& Longo, TObjectPtr<UAudioComponent> UVoz::* Tocador, const std::string& Arquivo, float Volume, float DescansoDe, float DescansoAte)
{
	const int32 Pedido = ++Longo.Pedido;
	Longo.Falta = MAX_flt;
	FLongo* Dele = &Longo;
	Async(EAsyncExecution::ThreadPool, [Eu = TWeakObjectPtr<UVoz>(this), Dele, Tocador, Arquivo, Volume, DescansoDe, DescansoAte, Pedido]()
	{
		TSharedPtr<doutor::Gravacao> G = MakeShared<doutor::Gravacao>(doutor::ler_ogg(Arquivo));
		AsyncTask(ENamedThreads::GameThread, [Eu, Dele, Tocador, Arquivo, Volume, DescansoDe, DescansoAte, Pedido, G]()
		{
			UVoz* Aqui = Eu.Get();
			if (!Aqui || Dele->Pedido != Pedido || G->canais == 0)
			{
				return;
			}
			USoundWaveProcedural* Nova = Aqui->Onda(*G);
			Dele->Falta = Nova->Duration + FMath::FRandRange(DescansoDe, DescansoAte);
			UE_LOG(LogODoutor, Display, TEXT("Começa %s, %.0f segundos"), *FPaths::GetBaseFilename(Texto(Arquivo)), Nova->Duration);
			TObjectPtr<UAudioComponent>& Quem = Aqui->*Tocador;
			if (IsValid(Quem))
			{
				Quem->FadeOut(TROCA, 0.f);
			}
			Quem = UGameplayStatics::CreateSound2D(Aqui->GetGameInstance()->GetWorld(), Nova);
			if (Quem)
			{
				Quem->FadeIn(TROCA, Volume);
			}
		});
	});
}

void UVoz::Sair(FLongo& Longo, TObjectPtr<UAudioComponent>& Tocador)
{
	++Longo.Pedido;
	Longo.Falta = MAX_flt;
	if (IsValid(Tocador))
	{
		Tocador->FadeOut(TROCA, 0.f);
	}
	Tocador = nullptr;
}

void UVoz::Passar(float Segundos)
{
	const std::string Momento = doutor::Jogo::musica();
	if (Momento != Musica.Qual)
	{
		Musica.Qual = Momento;
		Musica.Falta = 0;
	}
	Musica.Falta -= Segundos;
	if (Musica.Falta <= 0)
	{
		std::vector<std::string> Lista = doutor::Jogo::musicas_de(Momento);
		const bool bUmaSo = Lista.size() == 1;
		if (Lista.size() > 1)
		{
			Lista.erase(std::remove(Lista.begin(), Lista.end(), Musica.Ultima), Lista.end());
		}
		if (Lista.empty())
		{
			Sair(Musica, Musico);
		}
		else
		{
			Musica.Ultima = Lista[FMath::RandRange(0, static_cast<int32>(Lista.size()) - 1)];
			// Quem tem uma música só a repete. Quem tem várias alterna, com um silêncio no meio: só o vento e os bichos.
			Entrar(Musica, &UVoz::Musico, Musica.Ultima, ALTURA_DA_MUSICA, bUmaSo ? 0.f : 6.f, bUmaSo ? 0.f : 14.f);
			bBaixa = false;
		}
	}
	const std::string Som = doutor::Jogo::ambiente();
	Fundo.Falta -= Segundos;
	if (Som != Fundo.Qual || Fundo.Falta <= 0)
	{
		Fundo.Qual = Som;
		Entrar(Fundo, &UVoz::Vento, Som, ALTURA_DO_FUNDO, -TROCA, -TROCA);  // recomeça antes de acabar, para não haver emenda
	}
	// Quando alguém fala, a música abaixa sozinha.
	const bool bFalam = IsValid(Boca) && Boca->IsPlaying();
	if (bFalam != bBaixa && IsValid(Musico))
	{
		bBaixa = bFalam;
		Musico->AdjustVolume(bFalam ? 0.25f : 0.8f, ALTURA_DA_MUSICA * (bFalam ? 0.4f : 1.f));
	}
}
