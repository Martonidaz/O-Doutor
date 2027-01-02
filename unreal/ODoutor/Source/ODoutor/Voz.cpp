#include "Voz.h"

#include "Components/AudioComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Motor/Jogo.h"
#include "ODoutor.h"
#include "Sound/SoundWaveProcedural.h"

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
