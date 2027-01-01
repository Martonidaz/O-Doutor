using UnrealBuildTool;

// O jogo pronto, sem o editor.
public class ODoutorTarget : TargetRules
{
	public ODoutorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.AddRange(new string[] { "Regras", "ODoutor" });
	}
}
