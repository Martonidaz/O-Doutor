#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/PlayerController.h"

#include "Comando.generated.h"

class ADoutor;
class AVila;
class STelaDoJogo;
struct FInputKeyEventArgs;

// Lê o teclado e o mouse, passa o tempo para as regras e leva à tela o que elas respondem.
UCLASS()
class AComando : public APlayerController
{
	GENERATED_BODY()

public:
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type Motivo) override;
	virtual void PlayerTick(float Segundos) override;
	virtual bool InputKey(const FInputKeyEventArgs& Tecla) override;

private:
	void SoltarOMouse(bool bSolta);

	TSharedPtr<STelaDoJogo> Tela;
	bool bAberto = false;
	bool bPronto = false;
	uint64 DiaVisto = 0;
	UPROPERTY()
	TObjectPtr<AVila> Vila;
	FString Ouvinte;  // quem estava prestando atenção no quadro anterior
};

// O ponto de partida: diz ao Unreal quais são as duas classes de cima.
UCLASS()
class AODoutorGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AODoutorGameMode();
};
