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


# O relevo: as mesmas três colagens, mas cada ponto da textura diz para onde a superfície olha ali.
# Somar esse desvio à direção da parede faz a luz ver grão, trinca e fresta onde a forma é lisa.
RELEVO = """
float3 n = normalize(N);
if (Altura < 0.01)
{
	return n;
}
float3 m = float3(P.y, P.z, -P.x) * 0.01 * Escala;
float3 peso = pow(abs(float3(N.y, N.z, N.x)), 4);
peso /= max(peso.x + peso.y + peso.z, 0.0001);
float2 a = Texture2DSample(Relevo, RelevoSampler, float2(m.z, -m.y)).rg * 2 - 1;
float2 b = Texture2DSample(Relevo, RelevoSampler, m.xz).rg * 2 - 1;
float2 c = Texture2DSample(Relevo, RelevoSampler, float2(m.x, -m.y)).rg * 2 - 1;
// Em metros do Godot: para a direita da textura e para cima dela, em cada um dos três lados.
float3 desvio = float3(0, a.y, a.x) * peso.x + float3(b.x, 0, -b.y) * peso.y + float3(c.x, c.y, 0) * peso.z;
return normalize(n + float3(-desvio.z, desvio.x, desvio.y) * Altura);
"""


# A última demão, sobre a imagem pronta: o céu, a névoa e a passagem da luz para a tela. As contas são as do Godot.
OLHO = """
float3 luz = Cena.rgb;
if (Fundo > 1000000)
{
	// Nada a menos de 10 km: é o céu. A altura do olhar vai de 0, no horizonte, a 1, em cima.
	float altura = 1 - acos(clamp(-Olhar.z, -1, 1)) / 1.5707963;
	luz = lerp(Horizonte, Alto, clamp(1 - pow(1 - saturate(altura), 6.67), 0, 1));
}
else
{
	// A poeira perto do chão é parda. De longe o ar é azulado: é a luz do céu espalhada entre o olho e a serra.
	float serra = smoothstep(Longe * 0.8, Longe * 1.15, Fundo);
	float3 ar = lerp(Nevoa, dot(Nevoa, float3(0.3, 0.59, 0.11)) * float3(0.62, 0.78, 1.0), serra);
	luz = lerp(luz, ar, smoothstep(2500, Longe, Fundo) * lerp(0.36, 0.16, serra));
}
// A curva "filmic" do Godot: abre as sombras e segura os claros.
float3 x = max(luz, 0);
float3 curva = (x * (0.88 * x + 0.06) + 0.002) / (x * (0.88 * x + 0.6) + 0.06) - 0.0333333;
x = saturate(curva / 0.5783983);
return x < 0.0031308 ? x * 12.92 : 1.055 * pow(x, 1 / 2.4) - 0.055;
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


# Um nó com código escrito à mão. Cada entrada é (nome no código, nó de onde vem, saída desse nó).
def escrita(material, nome, codigo, entradas):
    conta = no(material, unreal.MaterialExpressionCustom, -300, 0)
    conta.set_editor_property("code", codigo)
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
    return conta


def fazer_o_olho():
    material = unreal.AssetToolsHelpers.get_asset_tools().create_asset("M_Olho", PASTA, unreal.Material, unreal.MaterialFactoryNew())
    material.set_editor_property("material_domain", unreal.MaterialDomain.MD_POST_PROCESS)
    material.set_editor_property("blendable_location", unreal.BlendableLocation.BL_REPLACING_TONEMAPPER)
    cena = no(material, unreal.MaterialExpressionSceneTexture, -700, -300)
    cena.set_editor_property("scene_texture_id", unreal.SceneTextureId.PPI_POST_PROCESS_INPUT0)
    conta = escrita(material, "M_Olho", OLHO, [
        ("Cena", cena, "Color"),
        ("Fundo", no(material, unreal.MaterialExpressionSceneDepth, -700, -100), ""),
        ("Olhar", no(material, unreal.MaterialExpressionCameraVectorWS, -700, 0), ""),
        ("Alto", cor(material, "Alto", (0.1, 0.2, 0.4, 1), 100), ""),
        ("Horizonte", cor(material, "Horizonte", (0.8, 0.7, 0.5, 1), 300), ""),
        ("Nevoa", cor(material, "Nevoa", (0.8, 0.6, 0.3, 1), 500), ""),
        ("Longe", numero(material, "Longe", 11000.0, 700), ""),
    ])
    EDITOR.connect_material_property(conta, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    EDITOR.recompile_material(material)
    ARQUIVOS.save_loaded_asset(material)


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
    conta = escrita(material, nome, COR, entradas)

    brilho = cor(material, "Brilho", (0, 0, 0, 1), 950)
    if sem_luz:
        EDITOR.connect_material_property(conta, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    else:
        EDITOR.connect_material_property(conta, "", unreal.MaterialProperty.MP_BASE_COLOR)
        relevo = no(material, unreal.MaterialExpressionTextureObjectParameter, -700, 1300)
        relevo.set_editor_property("parameter_name", "Relevo")
        relevo.set_editor_property("texture", unreal.load_asset("/Engine/EngineMaterials/DefaultNormal"))
        relevo.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
        material.set_editor_property("tangent_space_normal", False)
        rumo = escrita(material, nome, RELEVO, [
            ("Altura", numero(material, "Altura", 0.0, 1400), ""),
            ("Escala", entradas[5][1], ""),
            ("Relevo", relevo, ""),
            ("P", entradas[7][1], ""),
            ("N", entradas[8][1], ""),
        ])
        EDITOR.connect_material_property(rumo, "", unreal.MaterialProperty.MP_NORMAL)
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
    if not ARQUIVOS.does_asset_exist(PASTA + "/M_Olho"):
        fazer_o_olho()


if unreal.is_editor():  # com "-game", o editor abre só o jogo, e não há quem guarde arquivos
    preparar()
