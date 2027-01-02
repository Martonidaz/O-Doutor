#include "Pessoa.h"

#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/CollisionProfile.h"
#include "Formas.h"

APessoa::APessoa()
{
	PrimaryActorTick.bCanEverTick = true;
	Raiz = CreateDefaultSubobject<USceneComponent>(TEXT("Raiz"));
	RootComponent = Raiz;
	Tamanho = CreateDefaultSubobject<USceneComponent>(TEXT("Tamanho"));
	Tamanho->SetupAttachment(Raiz);
}

void APessoa::Vestir(UFormas* Formas, const doutor::Corpo& Corpo, bool bDoutor)
{
	Juntas = Corpo.juntas;
	Tamanho->SetRelativeScale3D(FVector(Corpo.tamanho));
	Passada = MakeUnique<doutor::Andar>(Corpo, FMath::FRandRange(0.0, 2.0 * UE_DOUBLE_PI));
	for (int32 I = 0; I < static_cast<int32>(Juntas.size()); ++I)
	{
		doutor::Junta& J = Juntas[I];
		USceneComponent* Peca;
		if (J.forma >= 0)
		{
			UStaticMeshComponent* Solida = NewObject<UStaticMeshComponent>(this);
			Solida->SetStaticMesh(Formas->Forma(J.forma));
			Solida->SetCollisionEnabled(ECollisionEnabled::NoCollision);
			for (int32 P = 0; J.tinta >= 0 && P < static_cast<int32>(Formas->Mundo.formas[J.forma].partes.size()); ++P)
			{
				Solida->SetMaterial(P, Formas->Tinta(J.tinta));
			}
			Peca = Solida;
		}
		else
		{
			Peca = NewObject<USceneComponent>(this);
		}
		Peca->SetMobility(EComponentMobility::Movable);
		Peca->SetupAttachment(J.pai >= 0 ? Pecas[J.pai].Get() : Tamanho.Get());
		Peca->SetRelativeTransform(UFormas::Lugar(doutor::para_o_unreal(J.base)));
		Peca->RegisterComponent();
		Pecas.Add(Peca);
		Numero.FindOrAdd(FString(UTF8_TO_TCHAR(J.nome.c_str())), I);
	}
	if (!bDoutor)  // o doutor já tem a cápsula de quem anda
	{
		UCapsuleComponent* Firme = NewObject<UCapsuleComponent>(this);
		Firme->SetCapsuleSize(25.f, 85.f * Corpo.tamanho);
		Firme->SetCollisionProfileName(UCollisionProfile::BlockAll_ProfileName);
		Firme->SetCollisionResponseToChannel(ECC_Camera, ECR_Ignore);  // a câmera passa por dentro de gente
		Firme->SetupAttachment(Raiz);
		Firme->SetRelativeLocation(FVector(0, 0, 85.0 * Corpo.tamanho));
		Firme->RegisterComponent();
	}
}

void APessoa::Girar(const TCHAR* Nome, double X, double Y, double Z, double Altura)
{
	const int32* Qual = Numero.Find(Nome);
	if (!Qual)
	{
		return;
	}
	doutor::Medidas Agora = doutor::com_giros(Juntas[*Qual].base, X, Y, Z);
	if (Altura >= 0)
	{
		Agora[10] = Altura;
	}
	Pecas[*Qual]->SetRelativeTransform(UFormas::Lugar(doutor::para_o_unreal(Agora)));
}

void APessoa::Tick(float Segundos)
{
	Super::Tick(Segundos);
	// Quem está fora da vista há meio segundo não precisa se mexer.
	if (!Passada || !WasRecentlyRendered(0.5f))
	{
		return;
	}
	const doutor::Pose P = Passada->passar(Segundos, MetrosPorSegundo);
	Girar(TEXT("Tronco"), P.tronco_x, P.tronco_giro, P.tronco_z, P.tronco_y);
	Girar(TEXT("PernaE"), P.perna_e[0], P.perna_e[1], P.perna_e[2], P.quadril);
	Girar(TEXT("PernaD"), P.perna_d[0], P.perna_d[1], P.perna_d[2], P.quadril);
	Girar(TEXT("BracoE"), P.braco_e[0], P.braco_e[1], P.braco_e[2]);
	Girar(TEXT("BracoD"), P.braco_d[0], P.braco_d[1], P.braco_d[2]);
	Girar(TEXT("CotoveloE"), P.cotovelo_e, 0, 0);
	Girar(TEXT("CotoveloD"), P.cotovelo_d, 0, 0);
	Girar(TEXT("Pescoco"), P.pescoco[0], P.pescoco[1], P.pescoco[2]);
	if (!bAtenta && MetrosPorSegundo == 0 && !GetAttachParentActor())
	{
		const double Agora = GetActorRotation().Yaw;
		SetActorRotation(FRotator(0, Agora + FMath::FindDeltaAngleDegrees(Agora, RumoDeCasa) * FMath::Min(1.0, Segundos * 3.0), 0));
	}
}

// O rosto do boneco fica do lado +z do Godot, que aqui é -x: por isso a meia-volta.
void APessoa::OlharPara(const FVector& Ponto, float Segundos)
{
	const double Rumo = (Ponto - GetActorLocation()).Rotation().Yaw + 180.0;
	const double Agora = GetActorRotation().Yaw;
	SetActorRotation(FRotator(0, Agora + FMath::FindDeltaAngleDegrees(Agora, Rumo) * FMath::Min(1.0, Segundos * 8.0), 0));
}
