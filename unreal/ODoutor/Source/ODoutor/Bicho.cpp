#include "Bicho.h"

#include "Components/StaticMeshComponent.h"
#include "Formas.h"
#include "ODoutor.h"

ABicho::ABicho()
{
	RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Raiz"));
}

void ABicho::Vestir(UFormas* Formas, const std::vector<doutor::Junta>& Corpo)
{
	Juntas = Corpo;
	for (int32 I = 0; I < static_cast<int32>(Juntas.size()); ++I)
	{
		const doutor::Junta& J = Juntas[I];
		USceneComponent* Peca;
		if (J.forma >= 0)
		{
			UStaticMeshComponent* Solida = NewObject<UStaticMeshComponent>(this);
			Solida->SetStaticMesh(Formas->Forma(J.forma));
			Solida->SetCollisionEnabled(ECollisionEnabled::NoCollision);
			if (J.tinta >= 0)
			{
				Solida->SetMaterial(0, Formas->Tinta(J.tinta));
			}
			Peca = Solida;
		}
		else
		{
			Peca = NewObject<USceneComponent>(this);
		}
		Peca->SetMobility(EComponentMobility::Movable);
		Peca->SetupAttachment(J.pai >= 0 ? Pecas[J.pai].Get() : RootComponent.Get());
		Peca->SetRelativeTransform(UFormas::Lugar(doutor::para_o_unreal(J.base)));
		Peca->RegisterComponent();
		Pecas.Add(Peca);
		Numero.FindOrAdd(Texto(J.nome), I);
	}
}

void ABicho::Mostrar(const doutor::Bicho& Agora)
{
	SetActorTransform(UFormas::Lugar(doutor::para_o_unreal(Agora.onde)));
	if (!WasRecentlyRendered(1.f) && GetGameTimeSinceCreation() > 2.f)
	{
		return;  // fora da vista ele muda de lugar, mas não mexe as patas
	}
	for (const doutor::Giro& G : Agora.giros)
	{
		if (const int32* Qual = Numero.Find(Texto(G.junta)))
		{
			doutor::Medidas Nova = doutor::com_giros(Juntas[*Qual].base, G.x, G.y, G.z);
			Nova[10] += G.sobe;
			Pecas[*Qual]->SetRelativeTransform(UFormas::Lugar(doutor::para_o_unreal(Nova)));
		}
	}
	for (const TCHAR* Asa : {TEXT("Asa0"), TEXT("Asa1")})
	{
		if (const int32* Qual = Numero.Find(Asa))
		{
			Pecas[*Qual]->SetVisibility(Agora.abertas, true);
		}
	}
}
