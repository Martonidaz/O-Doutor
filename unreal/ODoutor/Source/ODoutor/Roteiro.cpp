#include "Roteiro.h"

#include "Doutor.h"
#include "Misc/CommandLine.h"
#include "Misc/FileHelper.h"
#include "Misc/Parse.h"
#include "Misc/Paths.h"
#include "Motor/Jogo.h"
#include "ODoutor.h"
#include "UnrealClient.h"

void FRoteiro::Abrir()
{
	FString Arquivo;
	if (FParse::Value(FCommandLine::Get(), TEXT("-roteiro="), Arquivo))
	{
		Pasta = FPaths::GetPath(Arquivo);
		if (!FFileHelper::LoadFileToStringArray(Ordens, *Arquivo))
		{
			UE_LOG(LogODoutor, Error, TEXT("Não abri o roteiro %s"), *Arquivo);
		}
	}
}

void FRoteiro::Passar(ADoutor* Doutor, float Segundos)
{
	Espera -= Segundos;
	Andando -= Segundos;
	if (Espera > 0 || Andando > 0 || Qual >= Ordens.Num())
	{
		return;
	}
	TArray<FString> P;
	Ordens[Qual++].ParseIntoArrayWS(P);
	if (P.IsEmpty())
	{
		return;
	}
	const auto Numero = [&P](int32 I) { return P.IsValidIndex(I) ? FCString::Atod(*P[I]) : 0.0; };
	if (P[0] == TEXT("ir"))
	{
		Doutor->IrPara(FVector(-Numero(2), Numero(1), 0) * 100.0, FMath::DegreesToRadians(Numero(3)));
	}
	else if (P[0] == TEXT("esperar"))
	{
		Espera = Numero(1);
	}
	else if (P[0] == TEXT("andar"))
	{
		Andando = Numero(1);
	}
	else if (P[0] == TEXT("agir"))
	{
		doutor::Jogo::agir();
	}
	else if (P[0] == TEXT("dormir"))
	{
		doutor::Jogo::dormir();
	}
	else if (P[0] == TEXT("apertar"))
	{
		doutor::Jogo::apertar(static_cast<int>(Numero(1)) - 1);  // os botões são contados de 1, como na tela
	}
	else if (P[0] == TEXT("hora"))
	{
		doutor::Jogo::acertar_hora(Numero(1));
	}
	else if (P[0] == TEXT("tempo"))
	{
		doutor::Jogo::mudar_tempo(P.IsValidIndex(1) ? ParaRegras(P[1]) : std::string());
	}
	else if (P[0] == TEXT("doenca"))
	{
		doutor::Jogo::mostrar_doenca(ParaRegras(P[1]));
	}
	else if (P[0] == TEXT("foto"))
	{
		const doutor::NaTela Q = doutor::Jogo::quadro();
		const FVector Onde = Doutor->GetActorLocation();
		UE_LOG(LogODoutor, Display, TEXT("Foto %s em (%.1f, %.1f, %.1f), às %.1f h, painel: %s"), *P[1], Onde.Y / 100, Onde.Z / 100, -Onde.X / 100, doutor::Jogo::ceu().hora, *Texto(Q.titulo));
		FScreenshotRequest::RequestScreenshot(Pasta / P[1] + TEXT(".png"), true, false);
		Espera = 0.5;  // a imagem sai no fim do quadro
	}
	else if (P[0] == TEXT("sair"))
	{
		FPlatformMisc::RequestExit(false);
	}
}
