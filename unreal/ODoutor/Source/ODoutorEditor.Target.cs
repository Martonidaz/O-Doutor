using UnrealBuildTool;

// O mesmo jogo, aberto dentro do editor do Unreal.
public class ODoutorEditorTarget : TargetRules
{
	public ODoutorEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.AddRange(new string[] { "Regras", "ODoutor" });
	}
}
