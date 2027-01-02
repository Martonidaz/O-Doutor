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

private:
	UAudioComponent* Soltar(const std::vector<std::string>& Arquivos, const doutor::Voz& Voz, float Volume, double& Segundos);

	UPROPERTY()
	TObjectPtr<UAudioComponent> Boca;
};
