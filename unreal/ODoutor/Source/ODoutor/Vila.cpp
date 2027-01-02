#include "Vila.h"

#include "Bicho.h"
#include "Components/BoxComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/PostProcessComponent.h"
#include "Components/SphereComponent.h"
#include "Components/TextRenderComponent.h"
#include "Engine/CollisionProfile.h"
#include "Engine/TextureCube.h"
#include "Engine/World.h"
#include "Formas.h"
#include "Camera/PlayerCameraManager.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "ODoutor.h"
#include "Pessoa.h"
#include "UObject/ConstructorHelpers.h"

// Medidos, e não calculados: a mesma vista foi fotografada nos dois motores, com o sol apagado e com a sombra apagada,
// e estes são os números que deixam paredes e chão com a cor do Godot. Os dois motores contam a luz em unidades diferentes.
constexpr float SOL_DO_GODOT = 21.f;
constexpr float SOMBRA_DO_GODOT = 1.03f;

AVila::AVila()
{
	PrimaryActorTick.bCanEverTick = true;
	static ConstructorHelpers::FObjectFinder<UTextureCube> Cubo(TEXT("/Engine/EngineResources/GrayLightTextureCube.GrayLightTextureCube"));
	LuzDeTodoLado = Cubo.Object;
	static ConstructorHelpers::FObjectFinder<UMaterialInterface> Letra(TEXT("/Engine/EngineMaterials/UnlitText.UnlitText"));
	LetraSemLuz = Letra.Object;
	RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Raiz"));
	Sol = CreateDefaultSubobject<UDirectionalLightComponent>(TEXT("Sol"));
	Sol->SetupAttachment(RootComponent);
	Sol->SetMobility(EComponentMobility::Movable);
	Sol->DynamicShadowDistanceMovableLight = 4500.f;  // 45 metros, como no Godot
	Sol->DynamicShadowCascades = 2;
	Olho = CreateDefaultSubobject<UPostProcessComponent>(TEXT("Olho"));
	Olho->SetupAttachment(RootComponent);
	Olho->bUnbound = true;  // vale no mundo inteiro
}

void AVila::Montar(UFormas* Dono)
{
	Formas = Dono;
	// Quanta luz entra na câmera é fixo: o Unreal tentaria se adaptar, como a vista ao sair de um quarto escuro.
	Olho->Settings.bOverride_AutoExposureMethod = true;
	Olho->Settings.AutoExposureMethod = AEM_Manual;
	Olho->Settings.bOverride_AutoExposureApplyPhysicalCameraExposure = true;
	Olho->Settings.AutoExposureApplyPhysicalCameraExposure = false;
	Olho->Settings.bOverride_AutoExposureBias = true;
	Olho->Settings.AutoExposureBias = 0.f;
	if (UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Tintas/M_Olho.M_Olho")))
	{
		Demao = UMaterialInstanceDynamic::Create(Base, this);
		Olho->Settings.AddBlendable(Demao, 1.f);
	}
	Olho->Settings.AmbientCubemap = LuzDeTodoLado;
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
		Luz->SetIntensity(L.forca * SOL_DO_GODOT);
		Luz->SetLightColor(FLinearColor(L.cor.r, L.cor.g, L.cor.b));
		Luz->SetCastShadows(false);
		Luz->RegisterComponent();
	}
	for (const doutor::Letreiro& L : Formas->Mundo.letreiros)
	{
		UTextRenderComponent* Placa = NewObject<UTextRenderComponent>(this);
		Placa->SetupAttachment(RootComponent);
		Placa->SetTextMaterial(LetraSemLuz);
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
	if (Demao)  // as nuvens andam a cada quadro; as cores, só quando a hora muda
	{
		Demao->SetScalarParameterValue(TEXT("Dias"), doutor::Jogo::ceu().dias);
	}
	if (const APlayerCameraManager* Camera = UGameplayStatics::GetPlayerCameraManager(this, 0))
	{
		for (UTextRenderComponent* Placa : QueViram)
		{
			Placa->SetWorldRotation(FRotator(0, (Camera->GetCameraLocation() - Placa->GetComponentLocation()).Rotation().Yaw, 0));
		}
	}
}

// Os bichos e quem passa. As regras dizem onde cada um quer estar, e aqui se vê se há parede no caminho.
void AVila::MoverARua()
{
	for (const doutor::Bicho& B : doutor::Jogo::bichos())
	{
		const FString Nome = Texto(B.nome);
		if (!Bichos.Contains(Nome))
		{
			const auto Corpo = Formas->Mundo.bichos.find(B.nome);
			if (Corpo == Formas->Mundo.bichos.end())
			{
				continue;
			}
			ABicho* Novo = GetWorld()->SpawnActor<ABicho>();
			Novo->Vestir(Formas, Corpo->second);
			Bichos.Add(Nome, Novo);
		}
		Bichos[Nome]->Visto = GFrameCounter;
		Bichos[Nome]->SetActorHiddenInGame(false);
		Bichos[Nome]->Mostrar(B);
	}
	for (const TPair<FString, TObjectPtr<ABicho>>& B : Bichos)
	{
		if (B.Value->Visto != GFrameCounter)
		{
			B.Value->SetActorHiddenInGame(true);
		}
	}
	TSet<FString> NaRua;
	for (const doutor::Andante& A : doutor::Jogo::andantes())
	{
		const FString Nome = Texto(A.nome);
		const auto Corpo = Formas->Mundo.pessoas.find(A.nome);
		if (Corpo == Formas->Mundo.pessoas.end())
		{
			continue;
		}
		NaRua.Add(Nome);
		FTransform Onde = UFormas::Lugar(doutor::para_o_unreal(A.onde));
		if (!Andantes.Contains(Nome))
		{
			APessoa* Nova = GetWorld()->SpawnActor<APessoa>();
			Nova->Vestir(Formas, Corpo->second, false);
			Nova->SetActorTransform(Onde);
			Nova->bAtenta = true;  // para onde olha quem anda são as regras que dizem
			Andantes.Add(Nome, Nova);
		}
		APessoa* Alguem = Andantes[Nome];
		Alguem->SetActorHiddenInGame(false);
		Alguem->SetActorEnableCollision(true);
		Alguem->MetrosPorSegundo = A.anda;
		const FVector De = Alguem->GetActorLocation();
		FVector Ate = Onde.GetLocation();
		const FVector Meio(0, 0, 90);
		FCollisionQueryParams Menos(NAME_None, false, Alguem);
		FHitResult Parede;
		if (!De.Equals(Ate, 0.01) && GetWorld()->SweepSingleByChannel(Parede, De + Meio, Ate + Meio, FQuat::Identity, ECC_Pawn, FCollisionShape::MakeCapsule(28.f, 80.f), Menos))
		{
			const FVector Para = FVector(Parede.ImpactNormal.X, Parede.ImpactNormal.Y, 0).GetSafeNormal();
			// Encostou: fica um dedo antes da parede, e as regras escolhem por que lado dar a volta.
			Ate = De + (Ate - De) * FMath::Max(0.f, Parede.Time - 0.05f) + Para * 0.5;
			doutor::Jogo::esbarrou(A.nome, Ate.Y / 100.0, -Ate.X / 100.0, Para.Y, -Para.X);
		}
		Onde.SetLocation(Ate);
		Onde.SetScale3D(FVector::OneVector);
		Alguem->SetActorTransform(Onde);
	}
	for (const TPair<FString, TObjectPtr<APessoa>>& A : Andantes)
	{
		if (!NaRua.Contains(A.Key))
		{
			A.Value->SetActorHiddenInGame(true);
			A.Value->SetActorEnableCollision(false);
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
		if (Gente[Nome]->Doenca != G.doenca)
		{
			const double Antes = FPlatformTime::Seconds();
			Gente[Nome]->Mudar(Formas, G.doenca ? doutor::Jogo::corpo_de_hoje(G.nome, Corpo->second) : Corpo->second);
			Gente[Nome]->Doenca = G.doenca;
			UE_LOG(LogODoutor, Display, TEXT("%s mudou de cara em %.0f ms"), *Nome, 1000.0 * (FPlatformTime::Seconds() - Antes));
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

// As cores do céu vêm como o olho as vê. A luz se soma noutra escala, a linear.
static FLinearColor Linear(const doutor::Cor& C)
{
	return FLinearColor(FColor(FMath::RoundToInt(C.r * 255), FMath::RoundToInt(C.g * 255), FMath::RoundToInt(C.b * 255)));
}

void AVila::AcertarOCeu()
{
	const doutor::Ceu C = doutor::Jogo::ceu();
	// A conta é a de vila/ceu.gd: 9 graus por hora. O giro troca de sinal porque o Unreal conta para a direita.
	Sol->SetWorldRotation(FRotator(-C.altura_do_sol, (C.hora - 6.0) * 9.0 - 130.0, 0));
	// O olho se acostuma com a cor da luz: metade do amarelo da manhã some, e a cal volta a ser branca e a terra, marrom.
	Sol->SetLightColor(FMath::Lerp(Linear(C.luz), FLinearColor::White, 0.45f));
	Sol->SetIntensity(C.forca * SOL_DO_GODOT * 0.86);
	// A sombra não é preta: recebe a luz espalhada pelo céu. No Godot, 40% dela é uma cor fixa e 60% é a cor do céu.
	const FLinearColor Ceu = Linear(C.alto) * 0.75f + Linear(C.horizonte) * 0.25f;
	FPostProcessSettings& Imagem = Olho->Settings;
	Imagem.bOverride_AmbientCubemapTint = true;
	Imagem.AmbientCubemapTint = Linear(C.ambiente) * 0.4f + Ceu * 0.6f;
	Imagem.bOverride_AmbientCubemapIntensity = true;
	Imagem.AmbientCubemapIntensity = SOMBRA_DO_GODOT;
	if (Demao)
	{
		Demao->SetVectorParameterValue(TEXT("Alto"), Linear(C.alto));
		Demao->SetVectorParameterValue(TEXT("Horizonte"), Linear(C.horizonte));
		Demao->SetVectorParameterValue(TEXT("Nevoa"), Linear(C.nevoa));
		Demao->SetScalarParameterValue(TEXT("Longe"), C.longe * 100.f);
		// Para onde se olha para ver o sol, ou a lua de noite: o contrário do rumo da luz.
		Demao->SetVectorParameterValue(TEXT("Astro"), FLinearColor(-Sol->GetForwardVector()));
		Demao->SetVectorParameterValue(TEXT("Luz"), Linear(C.luz));
		Demao->SetScalarParameterValue(TEXT("Nuvens"), C.nuvens);
		Demao->SetScalarParameterValue(TEXT("Escuro"), C.escuro);
	}
}
