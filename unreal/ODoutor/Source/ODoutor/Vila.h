#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"

#include "Vila.generated.h"

class ABicho;
class APessoa;
class UDirectionalLightComponent;
class UFormas;
class UInstancedStaticMeshComponent;
class UMaterialInstanceDynamic;
class UMaterialInterface;
class UPostProcessComponent;
class UTextRenderComponent;
class UTextureCube;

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
	void MoverARua();  // a cada quadro
	APessoa* Quem(const FString& Nome) const;

	UPROPERTY()
	TObjectPtr<UFormas> Formas;

private:
	void PorParedes();
	void Verdejar(double Quanto);
	void Chover(float Segundos);

	double Verde = -1;  // ainda não pintei a vila
	float Chuva = 0, Poeira = 0, Clarao = 0;  // de 0 a 1
	float AteORaio = 6, AteOTrovao = -1;  // em segundos. Negativo: não há trovão a caminho
	UPROPERTY()
	TArray<TObjectPtr<UInstancedStaticMeshComponent>> Copas;  // as que perdem a folha na seca
	UPROPERTY()
	TObjectPtr<UInstancedStaticMeshComponent> Acude;
	FTransform AcudeCheio;

	// Vêm com o motor. Pedidas no construtor, entram no jogo empacotado; pelo nome, o empacotador não as veria.
	UPROPERTY()
	TObjectPtr<UTextureCube> LuzDeTodoLado;
	UPROPERTY()
	TObjectPtr<UMaterialInterface> LetraSemLuz;

	UPROPERTY()
	TObjectPtr<UDirectionalLightComponent> Sol;
	UPROPERTY()
	TObjectPtr<UPostProcessComponent> Olho;  // a claridade da sombra, e a última demão na imagem
	UPROPERTY()
	TObjectPtr<UMaterialInstanceDynamic> Demao;  // pinta o céu e a névoa, com o material M_Olho
	UPROPERTY()
	TArray<TObjectPtr<UTextRenderComponent>> QueViram;  // as placas que olham sempre para a câmera
	UPROPERTY()
	TMap<FString, TObjectPtr<APessoa>> Gente;
	UPROPERTY()
	TMap<FString, TObjectPtr<APessoa>> Andantes;
	UPROPERTY()
	TMap<FString, TObjectPtr<ABicho>> Bichos;
};
