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
	void Vestir(UFormas* Formas, const doutor::Manequim& Corpo, bool bDoutor);
	void Mudar(UFormas* Formas, const doutor::Manequim& Corpo);  // a mesma pessoa com outra cara: adoeceu, piorou ou melhorou
	void OlharPara(const FVector& Ponto, float Segundos);

	double MetrosPorSegundo = 0;
	double RumoDeCasa = 0;  // para onde olha quando ninguém fala com ela, em graus
	bool bAtenta = false;
	uint32 Doenca = 0;  // qual cara ela tem agora: doutor::Gente

private:
	void Girar(const TCHAR* Nome, double X, double Y, double Z, double Altura = -1);

	TMap<FString, int32> Numero;  // onde está cada junta com nome
	std::vector<doutor::Junta> Juntas;
	TUniquePtr<doutor::Andar> Passada;
	double Sorte = 0;  // para ninguém balançar igual ao vizinho
	float Tom = 1.f;  // o da tosse e do gemido
	UPROPERTY()
	TObjectPtr<USceneComponent> Raiz;
	UPROPERTY()
	TObjectPtr<USceneComponent> Tamanho;
	UPROPERTY()
	TArray<TObjectPtr<USceneComponent>> Pecas;
};
