#include "Formas.h"

#include "Engine/StaticMesh.h"
#include "Engine/Texture2D.h"
#include "ImageUtils.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "MeshDescription.h"
#include "ODoutor.h"
#include "StaticMeshAttributes.h"

bool UFormas::Ler()
{
	return doutor::ler_mundo(PastaDosDados(), Mundo);
}

FTransform UFormas::Lugar(const doutor::Eixos& E)
{
	const FMatrix M(FVector(E.x[0], E.x[1], E.x[2]), FVector(E.y[0], E.y[1], E.y[2]), FVector(E.z[0], E.z[1], E.z[2]), FVector(E.lugar[0], E.lugar[1], E.lugar[2]));
	return FTransform(M);
}

UStaticMesh* UFormas::Forma(int32 Qual)
{
	if (const TObjectPtr<UStaticMesh>* Pronta = Feitas.Find(Qual))
	{
		return *Pronta;
	}
	UStaticMesh* Nova = Fazer(Mundo.formas[Qual]);
	Feitas.Add(Qual, Nova);
	return Nova;
}

UStaticMesh* UFormas::Fazer(const doutor::Forma& F)
{
	// Um FMeshDescription é a forma por extenso: pontos, cantos (um ponto visto por um triângulo) e triângulos.
	FMeshDescription Descricao;
	FStaticMeshAttributes Campos(Descricao);
	Campos.Register();
	TVertexAttributesRef<FVector3f> Pontos = Campos.GetVertexPositions();
	TVertexInstanceAttributesRef<FVector3f> Normais = Campos.GetVertexInstanceNormals();
	TVertexInstanceAttributesRef<FVector4f> Cores = Campos.GetVertexInstanceColors();
	TVertexInstanceAttributesRef<FVector2f> Voltas = Campos.GetVertexInstanceUVs();
	TPolygonGroupAttributesRef<FName> Nomes = Campos.GetPolygonGroupMaterialSlotNames();

	UStaticMesh* Nova = NewObject<UStaticMesh>(this);
	for (int32 P = 0; P < static_cast<int32>(F.partes.size()); ++P)
	{
		const doutor::Superficie& S = F.partes[P];
		const FName Nome(TEXT("Parte"), P + 1);
		FStaticMaterial& Cara = Nova->GetStaticMaterials().Emplace_GetRef(Tinta(S.tinta), Nome);
#if WITH_EDITORONLY_DATA
		Cara.ImportedMaterialSlotName = Nome;  // no editor, é por este nome que a forma acha a tinta
#endif
		const FPolygonGroupID Grupo = Descricao.CreatePolygonGroup();
		Nomes[Grupo] = Nome;

		TArray<FVertexInstanceID> Cantos;
		const int32 Quantos = static_cast<int32>(S.pontos.size() / 3);
		Cantos.Reserve(Quantos);
		for (int32 I = 0; I < Quantos; ++I)
		{
			const FVertexID Ponto = Descricao.CreateVertex();
			Pontos[Ponto] = FVector3f(S.pontos[I * 3], S.pontos[I * 3 + 1], S.pontos[I * 3 + 2]);
			const FVertexInstanceID Canto = Descricao.CreateVertexInstance(Ponto);
			Normais[Canto] = FVector3f(S.normais[I * 3], S.normais[I * 3 + 1], S.normais[I * 3 + 2]);
			Voltas.Set(Canto, 0, FVector2f(S.voltas[I * 2], S.voltas[I * 2 + 1]));
			// O motor volta a passar esta cor para a escala do olho ao guardá-la: no fim, os bytes são os do arquivo.
			const FLinearColor Cor(FColor(S.cores[I * 4], S.cores[I * 4 + 1], S.cores[I * 4 + 2], S.cores[I * 4 + 3]));
			Cores[Canto] = FVector4f(Cor.R, Cor.G, Cor.B, Cor.A);
			Cantos.Add(Canto);
		}
		for (size_t T = 0; T + 2 < S.cantos.size(); T += 3)
		{
			Descricao.CreateTriangle(Grupo, {Cantos[S.cantos[T]], Cantos[S.cantos[T + 1]], Cantos[S.cantos[T + 2]]});
		}
	}
	UStaticMesh::FBuildMeshDescriptionsParams Como;
	Como.bFastBuild = true;  // o único jeito que existe fora do editor
	Como.bBuildSimpleCollision = false;  // as paredes vêm prontas, em Mundo.paredes
	Como.bMarkPackageDirty = false;
	Como.bCommitMeshDescription = false;
	Nova->BuildFromMeshDescriptions({&Descricao}, Como);
	return Nova;
}

FLinearColor UFormas::CorDeHoje(const doutor::Tinta& T) const
{
	const auto Entre = [this](double Seca, double Verdinha) { return FMath::Lerp(Seca, Verdinha, Verde); };
	return T.varia ? FLinearColor(Entre(T.seca.r, T.verde.r), Entre(T.seca.g, T.verde.g), Entre(T.seca.b, T.verde.b), T.transparencia)
		: FLinearColor(T.cor.r, T.cor.g, T.cor.b, T.transparencia);
}

void UFormas::Verdejar(double Quanto)
{
	Verde = Quanto;
	for (const TPair<int32, TObjectPtr<UMaterialInterface>>& T : Tintas)
	{
		UMaterialInstanceDynamic* Viva = Cast<UMaterialInstanceDynamic>(T.Value);
		if (Viva && Mundo.tintas[T.Key].varia)
		{
			Viva->SetVectorParameterValue(TEXT("Cor"), CorDeHoje(Mundo.tintas[T.Key]));
		}
	}
}

UMaterialInterface* UFormas::Tinta(int32 Qual)
{
	if (const TObjectPtr<UMaterialInterface>* Pronta = Tintas.Find(Qual))
	{
		return *Pronta;
	}
	const doutor::Tinta& T = Mundo.tintas[Qual];
	// Os quatro são feitos por Content/Python/init_unreal.py, na primeira vez que o editor abre.
	const TCHAR* Caminho = T.sem_luz ? TEXT("/Game/Tintas/M_SemLuz.M_SemLuz")
		: T.transparente ? TEXT("/Game/Tintas/M_Transparente.M_Transparente")
		: T.dois_lados ? TEXT("/Game/Tintas/M_DoisLados.M_DoisLados")
		: TEXT("/Game/Tintas/M_Mundo.M_Mundo");
	UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, Caminho);
	if (!Base)
	{
		static bool bAvisou = false;
		if (!bAvisou)
		{
			UE_LOG(LogODoutor, Warning, TEXT("Falta %s. Abra o projeto no editor uma vez, com o plugin de Python ligado. Por enquanto, tudo fica de uma cor só."), Caminho);
			bAvisou = true;
		}
		Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	}
	UMaterialInstanceDynamic* Nova = UMaterialInstanceDynamic::Create(Base, this);
	const FLinearColor Cor = CorDeHoje(T);
	Nova->SetVectorParameterValue(TEXT("Color"), Cor);  // o nome no material de reserva
	Nova->SetVectorParameterValue(TEXT("Cor"), Cor);
	Nova->SetScalarParameterValue(TEXT("Opaco"), T.transparencia);
	Nova->SetScalarParameterValue(TEXT("Pintada"), T.pintada ? 1.f : 0.f);
	Nova->SetScalarParameterValue(TEXT("Aspereza"), T.aspereza);
	Nova->SetScalarParameterValue(TEXT("Metal"), T.metal);
	Nova->SetVectorParameterValue(TEXT("Brilho"), FLinearColor(T.brilho.r * T.forca, T.brilho.g * T.forca, T.brilho.b * T.forca));
	if (!T.textura.empty())
	{
		if (UTexture2D* Desenho = Textura(T.textura))
		{
			Nova->SetTextureParameterValue(TEXT("Textura"), Desenho);
			Nova->SetScalarParameterValue(TEXT("TemTextura"), 1.f);
			Nova->SetScalarParameterValue(TEXT("NoMundo"), T.no_mundo ? 1.f : 0.f);
			Nova->SetVectorParameterValue(TEXT("Escala"), FLinearColor(T.escala[0], T.escala[1], T.escala[2]));
		}
	}
	if (!T.relevo.empty() && T.no_mundo)
	{
		if (UTexture2D* Desenho = Textura(T.relevo, true))
		{
			Nova->SetTextureParameterValue(TEXT("Relevo"), Desenho);
			Nova->SetScalarParameterValue(TEXT("Altura"), T.altura);
		}
	}
	Tintas.Add(Qual, Nova);
	return Nova;
}

UTexture2D* UFormas::Textura(const std::string& Nome, bool bRelevo)
{
	const FString Chave = Texto(Nome);
	if (const TObjectPtr<UTexture2D>* Pronta = Texturas.Find(Chave))
	{
		return *Pronta;
	}
	UTexture2D* Nova = FImageUtils::ImportFileAsTexture2D(Texto(PastaDosDados()) / TEXT("texturas") / Chave + TEXT(".png"));
	if (Nova)
	{
		Nova->AddressX = TA_Wrap;
		Nova->AddressY = TA_Wrap;
		Nova->SRGB = !bRelevo;  // no relevo, os três números são uma direção, e não uma cor
		Nova->UpdateResource();
	}
	else
	{
		UE_LOG(LogODoutor, Warning, TEXT("Não abri a textura %s"), *Chave);
	}
	Texturas.Add(Chave, Nova);
	return Nova;
}
