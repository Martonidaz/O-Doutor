#include "Doutor.h"

#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Engine/World.h"
#include "Formas.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "ODoutor.h"
#include "Pessoa.h"

// As medidas são as de vila/jogador.gd, em centímetros.
constexpr double MEIA_ALTURA = 88.0;
constexpr double CAMERA_BAIXO = -0.9, CAMERA_CIMA = 0.25;  // limites para a câmera não dar cambalhota

ADoutor::ADoutor()
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(28.f, MEIA_ALTURA);
	bUseControllerRotationYaw = false;
	UCharacterMovementComponent* Corpo = GetCharacterMovement();
	Corpo->MaxAcceleration = 2000.f;
	Corpo->BrakingDecelerationWalking = 2000.f;
	Corpo->GroundFriction = 8.f;
	Corpo->MaxStepHeight = 20.f;
	Corpo->bOrientRotationToMovement = false;
	Braco = CreateDefaultSubobject<USpringArmComponent>(TEXT("BracoDaCamera"));
	Braco->SetupAttachment(RootComponent);
	Braco->SetRelativeLocation(FVector(0, 0, 155.0 - MEIA_ALTURA));
	Braco->TargetArmLength = 420.f;
	Braco->ProbeSize = 15.f;
	Braco->SetUsingAbsoluteRotation(true);
	Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
	Camera->SetupAttachment(Braco);
	// O Godot mede a abertura da câmera de cima a baixo (65 graus). O Unreal, de lado a lado: numa tela 16 por 9, dá 97.
	Camera->SetFieldOfView(97.f);
}

void ADoutor::Vestir(UFormas* Formas)
{
	const auto Corpo = Formas->Mundo.pessoas.find("Doutor");
	if (Corpo == Formas->Mundo.pessoas.end())
	{
		UE_LOG(LogODoutor, Error, TEXT("mundo.json não tem o corpo do Doutor"));
		return;
	}
	Boneco = GetWorld()->SpawnActor<APessoa>();
	Boneco->Vestir(Formas, Corpo->second, true);
	Boneco->AttachToActor(this, FAttachmentTransformRules::KeepRelativeTransform);
	Boneco->SetActorRelativeLocation(FVector(0, 0, -MEIA_ALTURA));
}

void ADoutor::GirarCamera(double Lados, double Altura)
{
	GiroDaCamera += Lados;
	AlturaDaCamera = FMath::Clamp(AlturaDaCamera + Altura, CAMERA_BAIXO, CAMERA_CIMA);
}

void ADoutor::Andar(const FVector2D& Entrada, double MetrosPorSegundo)
{
	if (Entrada.IsNearlyZero() || MetrosPorSegundo <= 0)
	{
		return;
	}
	GetCharacterMovement()->MaxWalkSpeed = MetrosPorSegundo * 100.0;
	// "Frente" é para onde a câmera olha, deitado no chão.
	const FRotator Chao(0, FMath::RadiansToDegrees(-GiroDaCamera), 0);
	AddMovementInput(Chao.RotateVector(FVector(Entrada.Y, Entrada.X, 0)).GetClampedToMaxSize(1.0));
}

void ADoutor::Afastar(bool bPainel)
{
	Braco->SocketOffset.Y = FMath::FInterpTo(Braco->SocketOffset.Y, bPainel ? 190.0 : 0.0, GetWorld()->GetDeltaSeconds(), 6.f);
}

void ADoutor::IrPara(const FVector& Pes, double Giro)
{
	TeleportTo(Pes + FVector(0, 0, MEIA_ALTURA + 2.0), FRotator::ZeroRotator, false, true);
	GetCharacterMovement()->StopMovementImmediately();
	GiroDaCamera = Giro;
	if (Boneco)
	{
		Boneco->SetActorRotation(FRotator(0, FMath::RadiansToDegrees(-Giro) + 180.0, 0));
	}
}

void ADoutor::Tick(float Segundos)
{
	Super::Tick(Segundos);
	Braco->SetWorldRotation(FRotator(FMath::RadiansToDegrees(AlturaDaCamera), FMath::RadiansToDegrees(-GiroDaCamera), 0));
	if (!Boneco)
	{
		return;
	}
	const FVector Anda = GetVelocity() * FVector(1, 1, 0);
	Boneco->MetrosPorSegundo = Anda.Size() / 100.0;
	if (Boneco->MetrosPorSegundo > 0.1)
	{
		Boneco->OlharPara(Boneco->GetActorLocation() + Anda, Segundos);
	}
}
