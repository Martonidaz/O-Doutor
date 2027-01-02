#pragma once

#include "CoreMinimal.h"
#include "Motor/Mundo.h"
#include "UObject/Object.h"

#include "Formas.generated.h"

class UMaterialInstanceDynamic;
class UMaterialInterface;
class UStaticMesh;
class UTexture2D;

// Faz, na memória, as formas, as tintas e as texturas da vila. Cada uma é feita uma vez, quando alguém a pede.
UCLASS()
class UFormas : public UObject
{
	GENERATED_BODY()

public:
	bool Ler();
	UStaticMesh* Forma(int32 Qual);
	UStaticMesh* Fazer(const doutor::Forma& F);  // uma forma que não está no mundo, como o corpo de quem adoeceu
	UMaterialInterface* Tinta(int32 Qual);
	static FTransform Lugar(const doutor::Eixos& E);

	doutor::Mundo Mundo;

private:
	UTexture2D* Textura(const std::string& Nome, bool bRelevo = false);

	UPROPERTY()
	TMap<int32, TObjectPtr<UStaticMesh>> Feitas;
	UPROPERTY()
	TMap<int32, TObjectPtr<UMaterialInterface>> Tintas;
	UPROPERTY()
	TMap<FString, TObjectPtr<UTexture2D>> Texturas;
};
