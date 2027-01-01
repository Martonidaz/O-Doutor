#include "Vila.h"

#include "Components/BoxComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/SphereComponent.h"
#include "Components/TextRenderComponent.h"
#include "Engine/CollisionProfile.h"
#include "Engine/World.h"
#include "Formas.h"
#include "Camera/PlayerCameraManager.h"
#include "Kismet/GameplayStatics.h"
#include "ODoutor.h"
#include "Pessoa.h"

AVila::AVila()
{
	PrimaryActorTick.bCanEverTick = true;
	RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Raiz"));
	Sol = CreateDefaultSubobject<UDirectionalLightComponent>(TEXT("Sol"));
	Sol->SetupAttachment(RootComponent);
	Sol->SetMobility(EComponentMobility::Movable);
	Sol->bAtmosphereSunLight = true;
	Ar = CreateDefaultSubobject<USkyAtmosphereComponent>(TEXT("Ar"));
	Ar->SetupAttachment(RootComponent);
	Claridade = CreateDefaultSubobject<USkyLightComponent>(TEXT("Claridade"));
	Claridade->SetupAttachment(RootComponent);
	Claridade->SetMobility(EComponentMobility::Movable);
	Claridade->bRealTimeCapture = true;  // a cor da sombra vem do céu desta hora
	Nevoa = CreateDefaultSubobject<UExponentialHeightFogComponent>(TEXT("Nevoa"));
	Nevoa->SetupAttachment(RootComponent);
}

void AVila::Montar(UFormas* Dono)
{
	Formas = Dono;
	const double Comeco = FPlatformTime::Seconds();
	for (const doutor::Copias& G : Formas->Mundo.copias)
	{
		UInstancedStaticMeshComponent* Grupo = NewObject<UInstancedStaticMeshComponent>(this);
		Grupo->SetMobility(EComponentMobility::Movable);
		Grupo->SetStaticMesh(Formas->Forma(G.forma));
		Grupo->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		Grupo->SetCastShadow(G.sombra);
		if (G.tinta >= 0)
		{
			const int32 Partes = static_cast<int32>(Formas->Mundo.formas[G.forma].partes.size());
			for (int32 P = 0; P < Partes; ++P)
			{
				Grupo->SetMaterial(P, Formas->Tinta(G.tinta));
			}
		}
		if (G.ate > 0)
		{
			Grupo->SetCullDistances(static_cast<int32>(G.ate * 0.9), static_cast<int32>(G.ate));
		}
		Grupo->SetupAttachment(RootComponent);
		Grupo->RegisterComponent();
		TArray<FTransform> Onde;
		Onde.Reserve(static_cast<int32>(G.onde.size()));
		for (const doutor::Eixos& E : G.onde)
		{
			Onde.Add(UFormas::Lugar(E));
		}
		Grupo->AddInstances(Onde, false, true);
	}
	PorParedes();
	for (const doutor::Lampada& L : Formas->Mundo.lampadas)
	{
		UPointLightComponent* Luz = NewObject<UPointLightComponent>(this);
		Luz->SetMobility(EComponentMobility::Movable);
		Luz->SetupAttachment(RootComponent);
		Luz->SetRelativeLocation(FVector(L.lugar[0], L.lugar[1], L.lugar[2]));
		Luz->SetAttenuationRadius(L.alcance);
		Luz->SetIntensityUnits(ELightUnits::Candelas);
		Luz->SetIntensity(L.forca * UE_PI);  // no Godot, força 1 clareia uma parede branca por inteiro. No Unreal, isso pede pi
		Luz->SetLightColor(FLinearColor(L.cor.r, L.cor.g, L.cor.b));
		Luz->SetCastShadows(false);
		Luz->RegisterComponent();
	}
	for (const doutor::Letreiro& L : Formas->Mundo.letreiros)
	{
		UTextRenderComponent* Placa = NewObject<UTextRenderComponent>(this);
		Placa->SetupAttachment(RootComponent);
		Placa->SetText(FText::FromString(Texto(L.texto)));
		Placa->SetWorldSize(L.altura);
		Placa->SetTextRenderColor(FLinearColor(L.cor.r, L.cor.g, L.cor.b).ToFColor(true));
		Placa->SetHorizontalAlignment(EHTA_Center);
		Placa->SetVerticalAlignment(EVRTA_TextCenter);
		// O texto do Unreal olha para o próprio eixo x. O do Godot olha para +z, que aqui é -x: meia-volta.
		const FTransform Onde = UFormas::Lugar(L.onde);
		Placa->SetRelativeLocationAndRotation(Onde.GetLocation(), Onde.GetRotation() * FQuat(FVector::UpVector, UE_DOUBLE_PI));
		Placa->RegisterComponent();
		if (L.vira)
		{
			QueViram.Add(Placa);
		}
	}
	UE_LOG(LogODoutor, Display, TEXT("Vila montada em %.1f s: %d grupos de peças"), FPlatformTime::Seconds() - Comeco, static_cast<int32>(Formas->Mundo.copias.size()));
}

void AVila::Tick(float Segundos)
{
	Super::Tick(Segundos);
	if (const APlayerCameraManager* Camera = UGameplayStatics::GetPlayerCameraManager(this, 0))
	{
		for (UTextRenderComponent* Placa : QueViram)
		{
			Placa->SetWorldRotation(FRotator(0, (Camera->GetCameraLocation() - Placa->GetComponentLocation()).Rotation().Yaw, 0));
		}
	}
}

void AVila::PorParedes()
{
	for (const doutor::Parede& P : Formas->Mundo.paredes)
	{
		UShapeComponent* Forma = nullptr;
		FTransform Onde = UFormas::Lugar(P.onde);
		switch (P.tipo)
		{
		case doutor::Parede::CAIXA:
		{
			UBoxComponent* Caixa = NewObject<UBoxComponent>(this);
			Caixa->SetBoxExtent(FVector(P.medidas[0], P.medidas[1], P.medidas[2]) * 0.5);  // a metade de cada lado
			Forma = Caixa;
			break;
		}
		case doutor::Parede::CILINDRO:
		{
			UCapsuleComponent* Capsula = NewObject<UCapsuleComponent>(this);
			// A altura do Godot é a de ponta a ponta. Comprida embaixo e em cima, a cápsula não deixa ninguém subir na curva.
			Capsula->SetCapsuleSize(P.medidas[0], P.medidas[1] * 0.5 + P.medidas[0]);
			Forma = Capsula;
			break;
		}
		case doutor::Parede::BOLA:
		{
			USphereComponent* Bola = NewObject<USphereComponent>(this);
			Bola->SetSphereRadius(P.medidas[0]);
			Forma = Bola;
			break;
		}
		default:  // o chão, que não acaba: uma caixa de 2 km com o topo na altura zero
		{
			UBoxComponent* Chao = NewObject<UBoxComponent>(this);
			Chao->SetBoxExtent(FVector(100000.0, 100000.0, 50.0));
			Onde = FTransform(Onde.GetLocation() - FVector(0, 0, 50.0));
			Forma = Chao;
		}
		}
		Forma->SetMobility(EComponentMobility::Movable);
		Forma->SetCollisionProfileName(UCollisionProfile::BlockAll_ProfileName);
		Forma->SetupAttachment(RootComponent);
		Forma->SetRelativeTransform(Onde);
		Forma->RegisterComponent();
	}
}

void AVila::Povoar()
{
	TSet<FString> Hoje;
	for (const doutor::Gente& G : doutor::Jogo::na_rua())
	{
		const FString Nome = Texto(G.nome);
		const auto Corpo = Formas->Mundo.pessoas.find(G.nome);
		if (Corpo == Formas->Mundo.pessoas.end())
		{
			UE_LOG(LogODoutor, Warning, TEXT("%s não tem corpo em mundo.json"), *Nome);
			continue;
		}
		Hoje.Add(Nome);
		if (!Gente.Contains(Nome))
		{
			APessoa* Nova = GetWorld()->SpawnActor<APessoa>();
			Nova->Vestir(Formas, Corpo->second, false);
			Gente.Add(Nome, Nova);
		}
		FTransform Onde = UFormas::Lugar(doutor::para_o_unreal(G.onde));
		Onde.SetScale3D(FVector::OneVector);  // o tamanho da pessoa já está no corpo dela
		Gente[Nome]->SetActorTransform(Onde);
		Gente[Nome]->RumoDeCasa = Onde.Rotator().Yaw;
	}
	for (auto It = Gente.CreateIterator(); It; ++It)
	{
		if (!Hoje.Contains(It.Key()))
		{
			It.Value()->Destroy();
			It.RemoveCurrent();
		}
	}
}

APessoa* AVila::Quem(const FString& Nome) const
{
	const TObjectPtr<APessoa>* Achada = Gente.Find(Nome);
	return Achada ? Achada->Get() : nullptr;
}

void AVila::AcertarOCeu()
{
	const doutor::Ceu C = doutor::Jogo::ceu();
	// A conta é a de vila/ceu.gd: 9 graus por hora. O giro troca de sinal porque o Unreal conta para a direita.
	Sol->SetWorldRotation(FRotator(-C.altura_do_sol, (C.hora - 6.0) * 9.0 - 130.0, 0));
	Sol->SetLightColor(FLinearColor(FMath::Pow(C.luz.r, 2.2), FMath::Pow(C.luz.g, 2.2), FMath::Pow(C.luz.b, 2.2)));
	Sol->SetIntensity(C.forca * UE_PI);
	Claridade->SetIntensity(0.6f + C.forca);
	const FLinearColor Longe(FMath::Pow(C.nevoa.r, 2.2), FMath::Pow(C.nevoa.g, 2.2), FMath::Pow(C.nevoa.b, 2.2));
	Nevoa->SetFogInscatteringColor(Longe * FMath::Clamp(C.forca * 2.0, 0.05, 1.0));
	Nevoa->SetStartDistance(C.longe * 25.f);  // a um quarto do caminho
	Nevoa->SetFogDensity(40.f / C.longe);
	Nevoa->SetFogHeightFalloff(0.02f);
	Nevoa->SetFogMaxOpacity(0.85f);
}
