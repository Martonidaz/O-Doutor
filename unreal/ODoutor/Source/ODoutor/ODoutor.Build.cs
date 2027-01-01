using UnrealBuildTool;

// A parte que mostra o jogo: a vila, as pessoas, a câmera, os sons e os painéis.
public class ODoutor : ModuleRules
{
	public ODoutor(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		CppStandard = CppStandardVersion.Cpp20;
		PublicDependencyModuleNames.AddRange(new string[] { "Core", "CoreUObject", "Engine", "InputCore" });
		PrivateDependencyModuleNames.AddRange(new string[] { "Regras", "Slate", "SlateCore", "MeshDescription", "StaticMeshDescription" });
		// Lido direto do disco, e por isso vai ao lado do jogo, fora do pacote .pak.
		RuntimeDependencies.Add("$(ProjectDir)/Content/Dados/...", StagedFileType.NonUFS);
	}
}
