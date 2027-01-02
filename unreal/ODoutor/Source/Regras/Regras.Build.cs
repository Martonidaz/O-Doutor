using UnrealBuildTool;

// As regras, as conversas e a leitura da vila. É C++ comum: não inclui nada do Unreal, e por isso se testa sem ele.
public class Regras : ModuleRules
{
	public Regras(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.NoPCHs;  // o cabeçalho pronto do Unreal traria macros com nomes que as regras usam
		bUseUnity = false;  // cada arquivo sozinho, como nos testes
		CppStandard = CppStandardVersion.Cpp20;
		bEnableExceptions = true;  // a biblioteca padrão de arquivos precisa
		CppCompileWarningSettings.ShadowVariableWarningLevel = WarningLevel.Off;  // em GDScript, uma variável pode ter o nome de outra de fora
		PrivateDependencyModuleNames.Add("Core");  // só para Private/Motor/Modulo.cpp
	}
}
