#include "Comando.h"

#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Doutor.h"
#include "Engine/Engine.h"
#include "Engine/GameViewportClient.h"
#include "Engine/World.h"
#include "Formas.h"
#include "InputKeyEventArgs.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "Misc/Paths.h"
#include "Motor/Jogo.h"
#include "ODoutor.h"
#include "Pessoa.h"
#include "Tela.h"
#include "Vila.h"
#include "Voz.h"

constexpr double MOUSE = 0.003;  // radianos por ponto que o mouse anda
constexpr double GIRO_TECLADO = 2.0;  // radianos por segundo

AODoutorGameMode::AODoutorGameMode()
{
	DefaultPawnClass = ADoutor::StaticClass();
	PlayerControllerClass = AComando::StaticClass();
}

void AComando::BeginPlay()
{
	Super::BeginPlay();
	doutor::Jogo::ligar_avisos([](const std::string& T) { UE_LOG(LogODoutor, Error, TEXT("Regras: %s"), *Texto(T)); });
	UFormas* Formas = NewObject<UFormas>(this);
	const std::string Guardados = ParaRegras(FPaths::ConvertRelativePathToFull(FPaths::ProjectSavedDir() / TEXT("Partida")));
	// Com -novo na linha de comando, a partida guardada é ignorada e começa outra.
	if (!Formas->Ler() || !doutor::Jogo::comecar(PastaDosDados(), Guardados, FParse::Param(FCommandLine::Get(), TEXT("novo"))))
	{
		const FString Aviso = TEXT("Faltam os arquivos da vila em Content/Dados. Rode unreal/exportar.sh e abra de novo.");
		UE_LOG(LogODoutor, Error, TEXT("%s"), *Aviso);
		GEngine->AddOnScreenDebugMessage(-1, 60.f, FColor::Red, Aviso);
		return;
	}
	Vila = GetWorld()->SpawnActor<AVila>();
	Vila->Montar(Formas);
	if (ADoutor* Doutor = Cast<ADoutor>(GetPawn()))
	{
		Doutor->Vestir(Formas);
	}
	Tela = SNew(STelaDoJogo);
	GetWorld()->GetGameViewport()->AddViewportWidgetContent(Tela.ToSharedRef());
	DiaVisto = MAX_uint64;
	bPronto = true;
	Roteiro.Abrir();
	SoltarOMouse(false);
}

void AComando::EndPlay(const EEndPlayReason::Type Motivo)
{
	if (bPronto)
	{
		doutor::Jogo::guardar();
		if (UGameViewportClient* Janela = GetWorld()->GetGameViewport())
		{
			Janela->RemoveViewportWidgetContent(Tela.ToSharedRef());
		}
		Tela.Reset();
		doutor::Jogo::acabar();
		doutor::Jogo::ligar_avisos(nullptr);
		bPronto = false;
	}
	Super::EndPlay(Motivo);
}

void AComando::SoltarOMouse(bool bSolta)
{
	bAberto = bSolta;
	SetShowMouseCursor(bSolta);
	if (bSolta)
	{
		FInputModeGameAndUI Modo;
		Modo.SetHideCursorDuringCapture(false);
		SetInputMode(Modo);
	}
	else
	{
		SetInputMode(FInputModeGameOnly());
	}
}

bool AComando::InputKey(const FInputKeyEventArgs& Tecla)
{
	if (bPronto && Tecla.Event == IE_Pressed)
	{
		static const FKey NUMEROS[] = {EKeys::One, EKeys::Two, EKeys::Three, EKeys::Four, EKeys::Five, EKeys::Six, EKeys::Seven, EKeys::Eight, EKeys::Nine};
		const doutor::NaTela Q = doutor::Jogo::quadro();
		if (!Q.aberto && Tecla.Key == EKeys::E)
		{
			doutor::Jogo::agir();
			return true;
		}
		if (!Q.aberto && Tecla.Key == EKeys::N)
		{
			doutor::Jogo::dormir();
			return true;
		}
		if (Q.aberto && !Q.pede_nome)
		{
			for (int32 I = 0; I < 9; ++I)
			{
				if (Tecla.Key == NUMEROS[I])
				{
					doutor::Jogo::apertar(I);
					return true;
				}
			}
			if (Tecla.Key == EKeys::Escape || Tecla.Key == EKeys::Tab)  // dentro do editor, Esc fecha o jogo: Tab serve igual
			{
				doutor::Jogo::desistir();
				return true;
			}
		}
	}
	return Super::InputKey(Tecla);
}

void AComando::PlayerTick(float Segundos)
{
	Super::PlayerTick(Segundos);
	ADoutor* Doutor = Cast<ADoutor>(GetPawn());
	if (!bPronto || !Doutor)
	{
		return;
	}
	const FVector Aqui = Doutor->GetActorLocation();
	// Daqui para as regras, centímetros do Unreal voltam a ser metros do Godot.
	doutor::Jogo::passar(Segundos, Aqui.Y / 100.0, -Aqui.X / 100.0);

	Vila->MoverARua();
	if (UVoz* Voz = GetGameInstance()->GetSubsystem<UVoz>())
	{
		Voz->Passar(Segundos);
	}

	double X, Y, Z, Giro;
	if (doutor::Jogo::tirar_destino(X, Y, Z, Giro))
	{
		Doutor->IrPara(FVector(-Z, X, Y) * 100.0, Giro);
	}
	if (doutor::Jogo::dia() != DiaVisto)
	{
		DiaVisto = doutor::Jogo::dia();
		Vila->Povoar();
		HoraVista = -1;
	}
	if (const double Hora = doutor::Jogo::ceu().hora; FMath::Abs(Hora - HoraVista) > 0.02)
	{
		HoraVista = Hora;
		Vila->AcertarOCeu();
	}

	Roteiro.Passar(Doutor, Segundos);
	Tela->Atualizar(Segundos);
	const bool bAgora = doutor::Jogo::quadro().aberto;
	if (bAgora != bAberto)
	{
		SoltarOMouse(bAgora);
	}
	Doutor->Afastar(bAberto);
	doutor::Medidas Camera, Medico;
	const bool bConsulta = doutor::Jogo::em_consulta(Camera, Medico);
	if (bConsulta != (CameraDaConsulta != nullptr))
	{
		if (bConsulta)
		{
			const FTransform Pes = UFormas::Lugar(doutor::para_o_unreal(Medico));
			Doutor->IrPara(Pes.GetLocation(), FMath::DegreesToRadians(180.0 - Pes.Rotator().Yaw));
			CameraDaConsulta = GetWorld()->SpawnActor<ACameraActor>();
			CameraDaConsulta->GetCameraComponent()->SetFieldOfView(97.f);
			CameraDaConsulta->GetCameraComponent()->bConstrainAspectRatio = false;
			FTransform Vista = UFormas::Lugar(doutor::para_o_unreal(Camera));
			Vista.SetScale3D(FVector::OneVector);
			// Mais perto do que no Godot, para se ver na cara o que o doente tem. Como ela anda na direção dos dois,
			// sem girar, eles crescem e continuam no mesmo canto da tela, ao lado do painel.
			const APessoa* Doente = Vila->Quem(Texto(doutor::Jogo::falando_com()));
			const FVector Meio = (Pes.GetLocation() + (Doente ? Doente->GetActorLocation() : Pes.GetLocation())) * 0.5 + FVector(0, 0, 145);
			Vista.SetLocation(Meio + (Vista.GetLocation() - Meio).GetSafeNormal() * 235.0);
			CameraDaConsulta->SetActorTransform(Vista);
			SetViewTargetWithBlend(CameraDaConsulta, 0.4f);
		}
		else
		{
			SetViewTargetWithBlend(Doutor, 0.4f);
			CameraDaConsulta->SetLifeSpan(1.f);
			CameraDaConsulta = nullptr;
		}
	}
	const FString Nome = Texto(doutor::Jogo::falando_com());
	if (Nome != Ouvinte)
	{
		if (APessoa* Antes = Vila->Quem(Ouvinte))
		{
			Antes->bAtenta = false;
		}
		Ouvinte = Nome;
	}
	if (APessoa* Quem = Vila->Quem(Nome))
	{
		Quem->bAtenta = true;
		Quem->OlharPara(Aqui, Segundos);
	}
	if (bAberto)
	{
		return;
	}

	float MouseX = 0, MouseY = 0;
	GetInputMouseDelta(MouseX, MouseY);
	const double Teclado = (IsInputKeyDown(EKeys::Q) ? 1.0 : 0.0) - (IsInputKeyDown(EKeys::R) ? 1.0 : 0.0);
	// O eixo do mouse já vem multiplicado por 0,07 em DefaultInput.ini. Dividir devolve os pontos.
	Doutor->GirarCamera(-MouseX / 0.07 * MOUSE + Teclado * GIRO_TECLADO * Segundos, MouseY / 0.07 * MOUSE);
	const auto Tecla = [this](const FKey& A, const FKey& B) { return IsInputKeyDown(A) || IsInputKeyDown(B) ? 1.0 : 0.0; };
	const FVector2D Entrada(Tecla(EKeys::D, EKeys::Right) - Tecla(EKeys::A, EKeys::Left), (Roteiro.AndaParaFrente() ? 1.0 : Tecla(EKeys::W, EKeys::Up)) - Tecla(EKeys::S, EKeys::Down));
	Doutor->Andar(Entrada, doutor::Jogo::rapidez(Segundos, !Entrada.IsNearlyZero(), IsInputKeyDown(EKeys::LeftShift)));
}
