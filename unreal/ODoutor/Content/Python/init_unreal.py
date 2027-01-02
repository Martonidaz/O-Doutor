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


# A última demão, sobre a imagem pronta: o céu com nuvens, sol, lua e estrelas, a névoa e a passagem da luz para a tela. As contas são as do Godot.
OLHO = """
// Um sorteio que dá sempre o mesmo número no mesmo lugar, e a soma de cinco deles, cada um mais miúdo e mais fraco.
struct Ruido
{
	float dado(float3 p)
	{
		p = frac(p * 0.1031);
		p += dot(p, p.zyx + 31.32);
		return frac((p.x + p.y) * p.z);
	}
	float liso(float3 p)
	{
		float3 i = floor(p), f = frac(p);
		f = f * f * (3 - 2 * f);
		return lerp(lerp(lerp(dado(i), dado(i + float3(1, 0, 0)), f.x), lerp(dado(i + float3(0, 1, 0)), dado(i + float3(1, 1, 0)), f.x), f.y),
			lerp(lerp(dado(i + float3(0, 0, 1)), dado(i + float3(1, 0, 1)), f.x), lerp(dado(i + float3(0, 1, 1)), dado(i + float3(1, 1, 1)), f.x), f.y), f.z);
	}
	float soma(float3 p)
	{
		float total = 0, peso = 0.52;
		for (int k = 0; k < 5; k++)
		{
			total += liso(p) * peso;
			p = p * 2.03 + 11.7;
			peso *= 0.5;
		}
		return total;
	}
};
float3 luz = Cena.rgb;
if (Fundo > 1000000)
{
	// Nada a menos de 10 km: é o céu. A altura do olhar vai de 0, no horizonte, a 1, em cima.
	float altura = 1 - acos(clamp(-Olhar.z, -1, 1)) / 1.5707963;
	luz = lerp(Horizonte, Alto, clamp(1 - pow(1 - saturate(altura), 6.67), 0, 1));
	float3 d = -normalize(Olhar);
	float perto = dot(d, normalize(Astro));
	Ruido conta;
	// As estrelas: o céu é cortado em cubinhos, e um em cada cem tem a sua, num ponto sorteado lá dentro.
	float3 cubo = floor(d * 130);
	float sorte = conta.dado(cubo);
	float longe_dela = length(frac(d * 130) - 0.5 - 0.3 * (conta.dado(cubo + 7) - 0.5));
	float estrela = step(0.988, sorte) * smoothstep(0.34, 0.05, longe_dela) * (0.25 + 3 * frac(sorte * 971));
	// A Via Láctea: uma faixa de névoa clara que corta o céu, falhada no meio.
	float faixa = exp(-pow(dot(d, normalize(float3(0.5, 0.62, 0.35))) * 4.2, 2));
	float leite = faixa * smoothstep(0.35, 0.8, conta.soma(d * 6)) * 0.045;
	float acima = smoothstep(0.0, 0.25, d.z);
	luz += (estrela * float3(0.85, 0.9, 1) * (1 + 2 * faixa) * 0.5 + leite * float3(0.8, 0.85, 1)) * Escuro * acima;
	// O sol ofusca em volta. A lua é um disco com manchas, e falta nela uma fatia que muda com os dias.
	float3 lado = normalize(cross(Astro, float3(0, 0, 1)));
	float2 disco = float2(dot(d, lado), dot(d, cross(lado, normalize(Astro)))) / 0.021;
	float dentro = smoothstep(1.0, 0.93, length(disco)) * step(0, perto);
	float cheia = 0.62 + 0.38 * cos(Dias * 0.2128);
	float iluminada = smoothstep(-0.12, 0.12, disco.x + (2 * cheia - 1) * sqrt(saturate(1 - disco.y * disco.y)));
	float lua = dentro * iluminada * (0.75 + 0.35 * conta.soma(float3(disco * 1.6, 3)));
	luz = lerp(luz, float3(0.95, 0.93, 0.85) * lua + luz * (1 - lua), Escuro);
	luz += Luz * (pow(saturate(perto), 900) * 0.07 + pow(saturate(perto), 60) * 0.03) * Escuro;
	luz += Luz * (smoothstep(0.99985, 0.99995, perto) * 6 + pow(saturate(perto), 1400) * 1.2 + pow(saturate(perto), 24) * 0.16) * (1 - Escuro) * (1 - 0.95 * Nuvens);
	// As nuvens ficam num teto plano: por isso se juntam e achatam perto do horizonte.
	if (d.z > 0.015)
	{
		float2 teto = d.xy / (d.z + 0.07) * 1.15 + float2(0.8, 0.35) * Dias * 9;
		float cheio = conta.soma(float3(teto, Dias * 2));
		float corta = lerp(0.74, 0.18, Nuvens);
		float nuvem = smoothstep(corta, corta + 0.2, cheio) * smoothstep(0.015, 0.16, d.z);
		// A beira é clara, e o miolo, que tapa o sol, é cinzento. Perto do sol a nuvem acende.
		float miolo = smoothstep(corta + 0.06, corta + 0.34, conta.soma(float3(teto - Astro.xy * 0.09, Dias * 2)));
		float3 clara = lerp(Horizonte, Luz, 0.6) * (1.06 - 0.35 * Nuvens) + Luz * pow(saturate(perto), 12) * 0.35;
		float3 escura = lerp(Horizonte, Alto, 0.45) * lerp(0.9, 0.6, Nuvens);
		float3 de_noite = Alto * 1.3 + Horizonte * 0.35;
		luz = lerp(luz, lerp(lerp(clara, escura, miolo), de_noite, Escuro), nuvem * 0.92);
	}
}
else
{
	// A poeira perto do chão é parda. De longe o ar é azulado: é a luz do céu espalhada entre o olho e a serra.
	float serra = smoothstep(Longe * 0.8, Longe * 1.15, Fundo);
	float3 ar = lerp(Nevoa, dot(Nevoa, float3(0.3, 0.59, 0.11)) * float3(0.62, 0.78, 1.0), serra);
	luz = lerp(luz, ar, smoothstep(2500, Longe, Fundo) * lerp(0.36, 0.16, serra));
}
Ruido acaso;
if (Chuva > 0.01)
{
	float raso = 1 - saturate(Olhar.z);  // 0 olhando direto para baixo, 1 rente ao chão
	float3 reflexo = lerp(Horizonte, Alto, 0.35);
	if (Fundo < 9000 && P.z > -8 && P.z < 5)
	{
		// O chão molhado escurece. Onde ele é mais baixo junta uma poça, que devolve o céu e treme com os pingos.
		luz *= 1 - 0.35 * Chuva;
		float poca = smoothstep(0.55, 0.6, acaso.soma(float3(P.xy * 0.0045, 1))) * Chuva;
		float3 quadra = floor(float3(P.xy / 38, 0));
		float sorte = acaso.dado(quadra + 5);
		float idade = frac(Tempo * 1.4 + sorte);
		float2 pingo = (quadra.xy + 0.3 + 0.4 * float2(sorte, acaso.dado(quadra + 9))) * 38;
		float anel = smoothstep(1.6, 0, abs(length(P.xy - pingo) - idade * 13)) * (1 - idade);
		luz = lerp(luz, luz * 0.5 + reflexo * (0.1 + 0.9 * pow(raso, 4)) + anel * 0.16 * reflexo, poca);
		luz += anel * 0.05 * reflexo * (1 - poca);
	}
	// A água no ar apaga o que está longe.
	luz = lerp(luz, Nevoa * 0.8, Chuva * 0.3 * smoothstep(300, 6000, Fundo));
	// Os riscos: quatro cortinas em volta do olho, uma atrás da outra. Cada uma só aparece na frente do que está depois dela.
	float3 d = -normalize(Olhar);
	float deitado = length(d.xy);
	float riscos = 0;
	float longe = 170;
	for (int k = 0; k < 4; k++)
	{
		if (Fundo > longe)
		{
			float altura = d.z / max(deitado, 0.2) * longe;
			float2 q = float2(atan2(d.y, d.x) / 6.2831853 * (70 + 60 * k) + altura * 0.0012, altura / 75 + Tempo * 11);
			float coluna = floor(q.x);
			q.y += acaso.dado(float3(coluna, k, 3)) * 31;
			float gota = acaso.dado(float3(coluna, floor(q.y), k + 11));
			float meio = abs(frac(q.x) - 0.5 - (gota - 0.5) * 0.7);
			riscos += step(0.5, gota) * smoothstep(0.045 + 0.012 * k, 0, meio) * smoothstep(0, 0.1, frac(q.y)) * smoothstep(0.7, 0.25, frac(q.y)) * (0.5 - 0.08 * k);
		}
		longe *= 2.1;
	}
	luz += riscos * Chuva * smoothstep(0.12, 0.4, deitado) * (reflexo * 0.55 + 0.03);
}
if (Poeira > 0.01 && Fundo < 1000000)
{
	// O vento seco levanta a terra em rolos baixos, que passam.
	float rolo = acaso.soma(float3(P.xy * 0.0016 - float2(0.13, 0.05) * Tempo, Tempo * 0.06));
	luz = lerp(luz, Nevoa, Poeira * 0.55 * smoothstep(0.45, 0.85, rolo) * smoothstep(330, 20, P.z) * smoothstep(250, 2600, Fundo));
}
luz += Clarao * float3(0.55, 0.6, 0.75) * (Fundo > 1000000 ? 0.7 : 0.12);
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
        ("Astro", cor(material, "Astro", (0, 0, 1, 1), 800), ""),
        ("Luz", cor(material, "Luz", (1, 1, 1, 1), 1000), ""),
        ("Nuvens", numero(material, "Nuvens", 0.3, 1200), ""),
        ("Escuro", numero(material, "Escuro", 0.0, 1300), ""),
        ("Dias", numero(material, "Dias", 1.0, 1400), ""),
        ("Chuva", numero(material, "Chuva", 0.0, 1500), ""),
        ("Poeira", numero(material, "Poeira", 0.0, 1600), ""),
        ("Clarao", numero(material, "Clarao", 0.0, 1700), ""),
        ("Tempo", no(material, unreal.MaterialExpressionTime, -700, 1800), ""),
        ("P", no(material, unreal.MaterialExpressionWorldPosition, -700, 1900), ""),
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
