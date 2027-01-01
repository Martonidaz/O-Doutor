#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Motor/Mundo.h"

#include "Pessoa.generated.h"

class UFormas;
class UStaticMeshComponent;

// Um corpo com dobras: a mão presa ao braço, o braço preso ao tronco. Não há esqueleto: cada parte é uma peça que gira.
UCLASS()
class APessoa : public AActor
{
	GENERATED_BODY()

public:
	APessoa();
	virtual void Tick(float Segundos) override;
	void Vestir(UFormas* Formas, const doutor::Corpo& Corpo, bool bComum);
	void OlharPara(const FVector& Ponto, float Segundos);

	double MetrosPorSegundo = 0;
	double RumoDeCasa = 0;  // para onde olha quando ninguém fala com ela, em graus
	bool bAtenta = false;

private:
	void Girar(const TCHAR* Nome, double X, double Y, double Z, double Altura = -1);
	double GiroDeBase(const TCHAR* Nome, int32 Eixo) const;

	TMap<FString, int32> Numero;  // onde está cada junta com nome
	std::vector<doutor::Junta> Juntas;
	TUniquePtr<doutor::Andar> Passada;
	UPROPERTY()
	TObjectPtr<USceneComponent> Raiz;
	UPROPERTY()
	TObjectPtr<USceneComponent> Tamanho;
	UPROPERTY()
	TArray<TObjectPtr<USceneComponent>> Pecas;
};
