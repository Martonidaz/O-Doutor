#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"

#include "Vila.generated.h"

class APessoa;
class UDirectionalLightComponent;
class UExponentialHeightFogComponent;
class UFormas;
class USkyAtmosphereComponent;
class USkyLightComponent;
class UTextRenderComponent;

// A vila inteira: as casas, as plantas, as paredes invisíveis, os letreiros, o céu e quem está na rua hoje.
UCLASS()
class AVila : public AActor
{
	GENERATED_BODY()

public:
	AVila();
	virtual void Tick(float Segundos) override;
	void Montar(UFormas* Dono);
	void Povoar();  // põe na rua quem está nela agora, e tira quem saiu
	void AcertarOCeu();
	APessoa* Quem(const FString& Nome) const;

	UPROPERTY()
	TObjectPtr<UFormas> Formas;

private:
	void PorParedes();

	UPROPERTY()
	TObjectPtr<UDirectionalLightComponent> Sol;
	UPROPERTY()
	TObjectPtr<USkyAtmosphereComponent> Ar;
	UPROPERTY()
	TObjectPtr<USkyLightComponent> Claridade;
	UPROPERTY()
	TObjectPtr<UExponentialHeightFogComponent> Nevoa;
	UPROPERTY()
	TArray<TObjectPtr<UTextRenderComponent>> QueViram;  // as placas que olham sempre para a câmera
	UPROPERTY()
	TMap<FString, TObjectPtr<APessoa>> Gente;
};
