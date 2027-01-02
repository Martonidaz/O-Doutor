#pragma once

#include "CoreMinimal.h"

class ADoutor;

// Joga sozinho, para testar e tirar imagens: ODoutor.uproject -game -roteiro=/caminho/roteiro.txt
// Uma ordem por linha: "ir X Z GIRO" (metros e graus do Godot), "esperar S", "andar S", "agir", "dormir", "apertar N", "hora H", "foto NOME", "sair".
class FRoteiro
{
public:
	void Abrir();  // não faz nada se não há -roteiro na linha de comando
	void Passar(ADoutor* Doutor, float Segundos);
	bool AndaParaFrente() const { return Andando > 0; }

private:
	TArray<FString> Ordens;
	FString Pasta;
	int32 Qual = 0;
	double Espera = 0, Andando = 0;
};
