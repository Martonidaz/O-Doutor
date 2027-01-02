#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"

#include "Doutor.generated.h"

class APessoa;
class UCameraComponent;
class UFormas;
class USpringArmComponent;

// O médico e a câmera atrás dele. Quem lê o teclado é Comando.cpp.
UCLASS()
class ADoutor : public ACharacter
{
	GENERATED_BODY()

public:
	ADoutor();
	virtual void Tick(float Segundos) override;
	void Vestir(UFormas* Formas);
	void Andar(const FVector2D& Entrada, double MetrosPorSegundo);  // x: direita, y: frente
	void GirarCamera(double Lados, double Altura);  // em radianos
	void Afastar(bool bPainel);  // com o painel aberto à direita, a câmera chega o doutor para a esquerda
	void IrPara(const FVector& Pes, double Giro);

	double GiroDaCamera = 0, AlturaDaCamera = -0.21;  // em radianos, como no Godot

private:
	UPROPERTY()
	TObjectPtr<USpringArmComponent> Braco;
	UPROPERTY()
	TObjectPtr<UCameraComponent> Camera;
	UPROPERTY()
	TObjectPtr<APessoa> Boneco;
};
