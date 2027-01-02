#pragma once

#include "CoreMinimal.h"
#include "Subsystems/GameInstanceSubsystem.h"

#include <string>
#include <vector>

#include "Motor/Jogo.h"

#include "Voz.generated.h"

class UAudioComponent;
class USoundWaveProcedural;

// As falas e os sons. Os .ogg são os mesmos do Godot, lidos do disco na hora em que alguém fala.
UCLASS()
class UVoz : public UGameInstanceSubsystem
{
	GENERATED_BODY()

public:
	virtual void Initialize(FSubsystemCollectionBase& Collection) override;
	virtual void Deinitialize() override;
	double Falar(const std::vector<std::string>& Arquivos, const doutor::Voz& Voz);  // uma depois da outra. Devolve os segundos
	void Calar();
	void Tocar(const std::string& Arquivo, float Volume = 1.f, float Tom = 1.f);
	void Passar(float Segundos);  // a cada quadro: cuida da música e do som de fundo

private:
	UAudioComponent* Soltar(const std::vector<std::string>& Arquivos, const doutor::Voz& Voz, float Volume, double& Segundos);

	// Um som comprido: a música ou o som de fundo. Troca sem corte: um desce enquanto o outro sobe.
	struct FLongo
	{
		std::string Qual;  // o momento da música, ou o arquivo do fundo
		std::string Ultima;  // para a mesma música não vir duas vezes seguidas
		float Falta = 0;  // segundos até a próxima
		int32 Pedido = 0;  // se o lugar mudou enquanto o arquivo era lido, o que chegou não serve mais
	};
	USoundWaveProcedural* Onda(const doutor::Gravacao& G);
	void Entrar(FLongo& Longo, TObjectPtr<UAudioComponent> UVoz::* Tocador, const std::string& Arquivo, float Volume, float DescansoDe, float DescansoAte);
	void Sair(FLongo& Longo, TObjectPtr<UAudioComponent>& Tocador);

	FLongo Musica, Fundo;
	bool bBaixa = false;  // a música está mais baixa porque alguém fala

	UPROPERTY()
	TObjectPtr<UAudioComponent> Boca;
	UPROPERTY()
	TObjectPtr<UAudioComponent> Musico;
	UPROPERTY()
	TObjectPtr<UAudioComponent> Vento;
};
