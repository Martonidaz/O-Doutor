#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Motor/Mundo.h"

#include "Bicho.generated.h"

class UFormas;

// Um bicho: as peças presas umas às outras, como em APessoa. Quem decide para onde ele vai são as regras.
UCLASS()
class ABicho : public AActor
{
	GENERATED_BODY()

public:
	ABicho();
	void Vestir(UFormas* Formas, const std::vector<doutor::Junta>& Corpo);
	void Mostrar(const doutor::Bicho& Agora);

	uint64 Visto = 0;  // o último quadro em que ele estava perto

private:
	TMap<FString, int32> Numero;
	std::vector<doutor::Junta> Juntas;
	UPROPERTY()
	TArray<TObjectPtr<USceneComponent>> Pecas;
};
