#include "ODoutor.h"

#include "Misc/Paths.h"
#include "Modules/ModuleManager.h"

DEFINE_LOG_CATEGORY(LogODoutor);
IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, ODoutor, "ODoutor");

std::string PastaDosDados()
{
	return ParaRegras(FPaths::ConvertRelativePathToFull(FPaths::ProjectContentDir() / TEXT("Dados")));
}
