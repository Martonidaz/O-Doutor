"""O editor roda este arquivo sozinho ao abrir o projeto. Ele faz, uma vez só, os quatro materiais da vila.

Um material é a receita de como a luz bate numa superfície. Aqui ela é uma só: cor × cor do ponto × textura.
Os quatro mudam apenas no que o Unreal não deixa trocar depois: se é transparente, se tem dois lados e se recebe luz.
"""
import unreal

PASTA = "/Game/Tintas"
EDITOR = unreal.MaterialEditingLibrary
ARQUIVOS = unreal.EditorAssetLibrary

# A textura é colada pelos três lados do mundo, e cada lado pesa conforme a parede olha para ele. Assim ela não estica.
# P vem em centímetros do Unreal. Em metros do Godot, x é y, y é z e z é -x.
COR = """
float3 pintura = lerp(float3(1, 1, 1), pow(max(Ponto, 0.0001), 2.2), Pintada);
float3 desenho = float3(1, 1, 1);
if (TemTextura > 0.5)
{
	if (NoMundo > 0.5)
	{
		float3 m = float3(P.y, P.z, -P.x) * 0.01 * Escala;
		float3 peso = pow(abs(float3(N.y, N.z, N.x)), 4);
		peso /= max(peso.x + peso.y + peso.z, 0.0001);
		desenho = Texture2DSample(Textura, TexturaSampler, float2(m.z, -m.y)).rgb * peso.x
			+ Texture2DSample(Textura, TexturaSampler, m.xz).rgb * peso.y
			+ Texture2DSample(Textura, TexturaSampler, float2(m.x, -m.y)).rgb * peso.z;
	}
	else
	{
		desenho = Texture2DSample(Textura, TexturaSampler, Volta * Escala.xy).rgb;
	}
}
return Cor * pintura * desenho;
"""


def no(material, tipo, x, y):
    return EDITOR.create_material_expression(material, tipo, x, y)


def numero(material, nome, valor, y):
    novo = no(material, unreal.MaterialExpressionScalarParameter, -700, y)
    novo.set_editor_property("parameter_name", nome)
    novo.set_editor_property("default_value", valor)
    return novo


def cor(material, nome, valor, y):
    novo = no(material, unreal.MaterialExpressionVectorParameter, -700, y)
    novo.set_editor_property("parameter_name", nome)
    novo.set_editor_property("default_value", unreal.LinearColor(*valor))
    return novo


def fazer(nome, transparente=False, dois_lados=False, sem_luz=False):
    material = unreal.AssetToolsHelpers.get_asset_tools().create_asset(nome, PASTA, unreal.Material, unreal.MaterialFactoryNew())
    material.set_editor_property("two_sided", dois_lados)
    if transparente:
        material.set_editor_property("blend_mode", unreal.BlendMode.BLEND_TRANSLUCENT)
    if sem_luz:
        material.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)

    desenho = no(material, unreal.MaterialExpressionTextureObjectParameter, -700, 500)
    desenho.set_editor_property("parameter_name", "Textura")
    desenho.set_editor_property("texture", unreal.load_asset("/Engine/EngineResources/WhiteSquareTexture"))
    entradas = [
        ("Cor", cor(material, "Cor", (1, 1, 1, 1), -300), ""),
        ("Ponto", no(material, unreal.MaterialExpressionVertexColor, -700, -100), ""),
        ("Pintada", numero(material, "Pintada", 0.0, 50), ""),
        ("TemTextura", numero(material, "TemTextura", 0.0, 130), ""),
        ("NoMundo", numero(material, "NoMundo", 0.0, 210), ""),
        ("Escala", cor(material, "Escala", (1, 1, 1, 1), 290), ""),
        ("Textura", desenho, ""),
        ("P", no(material, unreal.MaterialExpressionWorldPosition, -700, 650), ""),
        ("N", no(material, unreal.MaterialExpressionVertexNormalWS, -700, 750), ""),
        ("Volta", no(material, unreal.MaterialExpressionTextureCoordinate, -700, 850), ""),
    ]
    conta = no(material, unreal.MaterialExpressionCustom, -300, 0)
    conta.set_editor_property("code", COR)
    conta.set_editor_property("output_type", unreal.CustomMaterialOutputType.CMOT_FLOAT3)
    nomes = []
    for entrada, _, _ in entradas:
        novo = unreal.CustomInput()
        novo.set_editor_property("input_name", entrada)
        nomes.append(novo)
    conta.set_editor_property("inputs", nomes)
    for entrada, origem, saida in entradas:
        if not EDITOR.connect_material_expressions(origem, saida, conta, entrada):
            unreal.log_warning("O Doutor: não liguei %s em %s" % (entrada, nome))

    brilho = cor(material, "Brilho", (0, 0, 0, 1), 950)
    if sem_luz:
        EDITOR.connect_material_property(conta, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    else:
        EDITOR.connect_material_property(conta, "", unreal.MaterialProperty.MP_BASE_COLOR)
        EDITOR.connect_material_property(brilho, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
        EDITOR.connect_material_property(numero(material, "Aspereza", 1.0, 1050), "", unreal.MaterialProperty.MP_ROUGHNESS)
        EDITOR.connect_material_property(numero(material, "Metal", 0.0, 1130), "", unreal.MaterialProperty.MP_METALLIC)
    if transparente:
        EDITOR.connect_material_property(numero(material, "Opaco", 1.0, 1210), "", unreal.MaterialProperty.MP_OPACITY)
    # Sem isto, no jogo pronto, as peças desenhadas em grupo apareceriam quadriculadas de cinza.
    EDITOR.set_material_usage(material, unreal.MaterialUsage.MATUSAGE_INSTANCED_STATIC_MESHES)
    EDITOR.recompile_material(material)
    ARQUIVOS.save_loaded_asset(material)


def preparar():
    receitas = {
        "M_Mundo": {},
        "M_DoisLados": {"dois_lados": True},
        "M_Transparente": {"transparente": True, "dois_lados": True},
        "M_SemLuz": {"sem_luz": True, "dois_lados": True},
    }
    for nome, como in receitas.items():
        if not ARQUIVOS.does_asset_exist("%s/%s" % (PASTA, nome)):
            fazer(nome, **como)
            unreal.log("O Doutor: fiz o material %s" % nome)


preparar()
