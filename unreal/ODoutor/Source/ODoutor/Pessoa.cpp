#include "Pessoa.h"

#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/CollisionProfile.h"
#include "Engine/GameInstance.h"
#include "Camera/PlayerCameraManager.h"
#include "Formas.h"
#include "Kismet/GameplayStatics.h"
#include "ODoutor.h"
#include "Voz.h"

APessoa::APessoa()
{
	PrimaryActorTick.bCanEverTick = true;
	Raiz = CreateDefaultSubobject<USceneComponent>(TEXT("Raiz"));
	RootComponent = Raiz;
	Tamanho = CreateDefaultSubobject<USceneComponent>(TEXT("Tamanho"));
	Tamanho->SetupAttachment(Raiz);
}

void APessoa::Vestir(UFormas* Formas, const doutor::Manequim& Corpo, bool bDoutor)
{
	Juntas = Corpo.juntas;
	Tamanho->SetRelativeScale3D(FVector(Corpo.tamanho));
	Sorte = FMath::FRandRange(0.0, 2.0 * UE_DOUBLE_PI);
	Passada = MakeUnique<doutor::Andar>(Corpo, Sorte);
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

// As juntas são as mesmas, na mesma ordem. Mudam as formas presas a elas, o lugar dos ombros e o jeito de ficar.
void APessoa::Mudar(UFormas* Formas, const doutor::Manequim& Corpo)
{
	TMap<int32, UStaticMesh*> Novas;  // as duas mangas dividem a mesma forma
	for (int32 I = 0; I < static_cast<int32>(Corpo.juntas.size()); ++I)
	{
		const doutor::Junta& J = Corpo.juntas[I];
		if (UStaticMeshComponent* Solida = Cast<UStaticMeshComponent>(Pecas[I]))
		{
			UStaticMesh* Forma = nullptr;
			if (J.nova < 0)
			{
				Forma = Formas->Forma(J.forma);
			}
			else if (UStaticMesh*& Feita = Novas.FindOrAdd(J.nova); true)
			{
				Feita = Feita ? Feita : Formas->Fazer(Corpo.novas[J.nova]);
				Forma = Feita;
			}
			Solida->SetStaticMesh(Forma);
		}
	}
	Juntas = Corpo.juntas;
	Tom = static_cast<float>(Corpo.tom);
	Passada = MakeUnique<doutor::Andar>(Corpo, Sorte);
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
	// Quem está fora da vista há meio segundo não precisa se mexer. Num computador lento, meio segundo pode ser um quadro só.
	if (!Passada || !WasRecentlyRendered(FMath::Max(0.5f, Segundos * 3.f)))
	{
		return;
	}
	const doutor::Pose P = Passada->passar(Segundos, MetrosPorSegundo);
	if (const std::string Barulho = Passada->tirar_barulho(); !Barulho.empty())
	{
		// Só quem está perto se ouve, e cada vez mais baixo até 12 metros.
		const APlayerCameraManager* Camera = UGameplayStatics::GetPlayerCameraManager(this, 0);
		const float Metros = Camera ? FVector::Dist(Camera->GetCameraLocation(), GetActorLocation()) / 100.f : 99.f;
		if (UVoz* Voz = GetGameInstance()->GetSubsystem<UVoz>(); Voz && Metros < 12.f)
		{
			Voz->Tocar(PastaDosDados() + "/som/arquivos/" + Barulho + ".ogg", 0.5f * (1.f - Metros / 12.f), Tom * FMath::FRandRange(0.93f, 1.07f));
		}
	}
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
