#pragma once

#include "CoreMinimal.h"
#include "Subsystems/GameInstanceSubsystem.h"

#include <string>
#include <vector>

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
	double Falar(const std::vector<std::string>& Arquivos);  // uma depois da outra. Devolve os segundos
	void Calar();
	void Tocar(const std::string& Arquivo);

private:
	UAudioComponent* Soltar(const std::vector<std::string>& Arquivos, double& Segundos);

	UPROPERTY()
	TObjectPtr<UAudioComponent> Boca;
};
