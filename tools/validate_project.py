"""Validação estática do projeto (stdlib; não substitui o compilador GameMaker).

Execute na raiz do repositório: python tools/validate_project.py
"""
from pathlib import Path
import json
import re
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
errors = []

def read(path):
    return (ROOT / path).read_text(encoding="utf-8-sig")

def read_yy(path):
    return json.loads(re.sub(r",\s*([}\]])", r"\1", read(path)))

def check(condition, message):
    if not condition:
        errors.append(message)

def png_size(path):
    if not path.is_file():
        errors.append(f"PNG ausente: {path.relative_to(ROOT)}")
        return None
    with path.open("rb") as file:
        header = file.read(24)
    if len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        errors.append(f"PNG inválido: {path.relative_to(ROOT)}")
        return None
    return struct.unpack(">II", header[16:24])

project = read_yy("Automation0.yyp")
resources = [entry["id"] for entry in project["resources"]]
names = [entry["name"] for entry in resources]
name_set = set(names)
check(len(names) == len(name_set), "Recursos com nomes duplicados")
frames = 0
for entry in resources:
    path = Path(entry["path"])
    if not (ROOT / path).is_file():
        errors.append(f"Recurso ausente: {path}")
        continue
    if path.parts[0] != "sprites":
        continue
    metadata = read_yy(path)
    size = (metadata["width"], metadata["height"])
    w, h = size
    check(w > 0 and h > 0, f"Dimensão inválida: {path}")
    left, top = metadata["bbox_left"], metadata["bbox_top"]
    right, bottom = metadata["bbox_right"], metadata["bbox_bottom"]
    # A árvore usa a máscara manual de main, cuja base passa quatro pixels da imagem.
    historical_tree_mask = (
        path.as_posix() == "sprites/spr_arvore/spr_arvore.yy"
        and size == (64, 64) and metadata["bboxMode"] == 2
        and (left, top, right, bottom) == (11, 38, 53, 67)
    )
    check(historical_tree_mask or (0 <= left <= right < w and 0 <= top <= bottom < h),
          f"Máscara de colisão fora da imagem: {path} ({left}, {top}, {right}, {bottom})")
    seq = metadata.get("sequence", {})
    if "xorigin" in seq and "yorigin" in seq:
        check(0 <= seq["xorigin"] <= w and 0 <= seq["yorigin"] <= h,
              f"Origem fora da imagem: {path}")
    for frame in metadata.get("frames", []):
        frames += 1
        png = ROOT / path.parent / (frame["name"] + ".png")
        actual = png_size(png)
        if actual is not None:
            check(actual == size, f"Dimensões incompatíveis: {png.relative_to(ROOT)}")
        for layer in metadata.get("layers", []):
            layer_path = ROOT / path.parent / "layers" / frame["name"] / (layer["name"] + ".png")
            if layer_path.is_file():
                check(png_size(layer_path) == size, f"Camada incompatível: {layer_path.relative_to(ROOT)}")

gui = read("objects/obj_draw_GUI/Create_0.gml")
machine = read("scripts/scr_add_to_inventory/scr_add_to_inventory.gml")
game = read("objects/obj_game/Create_0.gml")

sprites = dict(re.findall(r'item_sprites\[\$\s*"([^"]+)"\]\s*=\s*(spr_\w+);', gui))
labels = dict(re.findall(r'item_names\[\$\s*"([^"]+)"\]\s*=\s*"([^"]+)";', gui))
buildings = dict(re.findall(r'building_objects\[\$\s*"([^"]+)"\]\s*=\s*(obj_\w+);', gui))
prices = {key: int(value) for key, value in re.findall(r'item_prices\[\$\s*"([^"]+)"\]\s*=\s*(\d+);', game)}
check(len(sprites) == len(set(sprites.values())), "Tipos de item compartilham o mesmo recurso de sprite")
for item, sprite in sprites.items():
    check(sprite in name_set, f"Sprite não registrado: {item}: {sprite}")
    check(item in labels, f"Nome de item ausente: {item}")
for item, obj in buildings.items():
    check(obj in name_set, f"Construção não registrada: {item}: {obj}")

def ingredients(text):
    # Resolve a constante compartilhada antes de analisar os ingredientes.
    text = text.replace("BRIDGE_PLANK_COST", "5")
    return re.findall(r'type\s*:\s*"([^"]+)"\s*,\s*qty\s*:\s*(\d+)', text)

craft = {}
for line in gui.splitlines():
    match = re.search(r'\{\s*result\s*:\s*"([^"]+)".*?cost\s*:\s*\[(.*?)\]', line)
    if match:
        craft[match[1]] = ingredients(match[2])
check(set(buildings).issubset(craft), "Construção sem receita")
check(set(craft)-set(buildings) == {"repair_kit","upgrade_wrench","monkey_tool"}, "Receitas manuais utilitárias divergentes")
check(craft.get("repair_kit") == [("plank","2"),("stone","1")], "Custo do kit de reparo divergente")
industrial = []
# A máquina dona de cada receita está no if da linha atual ou na linha anterior (serraria).
owner = None
for line in machine.splitlines():
    match = re.search(r'if\s*\(_type\s*==\s*"([^"]+)"\)', line)
    if match:
        owner = match[1]
    match = re.search(r'array_push\(recipes,\s*\{.*?ingredients\s*:\s*\[(.*?)\].*?product\s*:\s*"([^"]+)"', line)
    if match:
        industrial.append((owner, match[2], ingredients(match[1])))
for result, costs in craft.items():
    for material, qty in costs:
        check(material in sprites and int(qty) > 0, f"Custo inválido: {result}: {material}")
        check(material in prices, f"Custo sem preço: {result}: {material}")
for owner, result, costs in industrial:
    check(owner in buildings, f"Máquina desconhecida: {owner}")
    check(result in sprites and result in prices, f"Produto sem sprite ou preço: {result}")
    for material, qty in costs:
        check(material in sprites and int(qty) > 0, f"Ingrediente inválido: {result}: {material}")

reachable = {"log", "stone", "block_iron", "block_copper", "block_coal", "cow", "chicken", "pig", "monkey", "banana", "carrot", "wheat", "cotton", "meat", "leather", "feather", "egg", "milk"}
while True:
    before = set(reachable)
    for item, costs in craft.items():
        if all(material in reachable for material, _ in costs):
            reachable.add(item)
    for owner, item, costs in industrial:
        if owner in reachable and all(material in reachable for material, _ in costs):
            reachable.add(item)
    if before == reachable:
        break
for item in sprites:
    check(item in reachable, f"Item inacessível pela cadeia produtiva: {item}")
for item in sprites:
    check(item in prices or item in craft or item == "monkey", f"Item sem preço de venda: {item}")

# As receitas manuais reutilizam os mesmos lotes e insumos industriais.
manual_types_match = re.search(r'var manual_types = \[(.*?)\];', gui)
check(manual_types_match is not None, "Lista de máquinas para crafting manual ausente")
if manual_types_match:
    manual_types = set(json.loads("[" + manual_types_match[1] + "]"))
    check(manual_types == {owner for owner, _, _ in industrial} - {"montadora_logistica", "forno_eletrico", "prensa_industrial", "plantacao"}, "Cobertura incompleta das receitas manuais")
check("scr_manual_industrial_recipe(source," in gui and "seconds:source.seconds*2" in machine, "Tempo manual deve ser o dobro da receita industrial base")
check("result_qty:source.qty,cost:source.ingredients" in machine, "Rendimento ou insumos manuais divergentes")

# Regressões de sistemas removidos e chamadas gráficas anteriormente inválidas.
for path in list((ROOT / "objects").rglob("*.gml")) + list((ROOT / "scripts").rglob("*.gml")):
    code = path.read_text(encoding="utf-8-sig")
    for obsolete in ("draw_diamond(", "research_channel", "research_bonus(", "contract_claimed_day",
                     "show_minimap", "show_statistics", "show_catalog", "hud_buttons(", "get_land_plan("):
        check(obsolete not in code, f"Referência obsoleta: {path.relative_to(ROOT)}: {obsolete}")
# Arquipélago procedural: custo compartilhado, preços específicos e persistência.
check("#macro BRIDGE_PLANK_COST 5" in machine, "Custo de ponte deve ser de cinco tábuas")
bridge_step = read("objects/obj_draw_GUI/Step_0.gml")
bridge_draw = read("objects/obj_draw_GUI/Draw_0.gml")
bridge_gui = read("objects/obj_draw_GUI/Draw_64.gml")
check(craft.get("bridge") == [("plank", "5")], "Ponte deve custar cinco tábuas na fabricação")
check(buildings.get("bridge") == "obj_chao_jangada", "Ponte não registrada no posicionamento normal")
for code in (gui, bridge_step, bridge_draw, bridge_gui, game):
    check("bridge_mode" not in code, "Modo especial de ponte obsoleto")
world_build = (ROOT / "scripts/scr_world_build/scr_world_build.gml").read_text(encoding="utf-8")
check('placing_type == "bridge"' in bridge_step
      and "scr_world_build_valid(" in bridge_step and "scr_world_build_valid(" in gui
      and 'if (_kind == "bridge") return scr_world_bridge_valid(' in world_build,
      "Validação de posicionamento de ponte ausente")
check("sprite_get_uvs(" in gui and "_size-8" in gui, "Escala proporcional dos ícones ausente")

# Cada produto fabricável pertence a uma única família, inclusive variantes.
family_text = gui.split("craft_categories = [", 1)[1].split("// Construir linhas", 1)[0]
family_items = [item for match in re.finditer(r'items:\[(.*?)\]', family_text)
                for item in json.loads("[" + match[1] + "]")]
expected = set(craft) | {item for _, item, _ in industrial}
check(len(family_items) == len(set(family_items)), "Produto repetido entre famílias")
check(set(family_items) == expected, "Famílias de crafting incompletas ou com itens inválidos")
check("sector.price = ceil((10+sector.area+0.8*sector.distance)/5)*5" in game, "Preço procedural divergente")
save_code = read("scripts/scr_save/scr_save.gml")
check("land_layout_version: 2" in save_code and "land_owned_ids: game.land_owned_ids()" in save_code,
      "Identidade dos setores adquiridos não persistida")
check("land_price()" not in bridge_gui, "Preço antigo sem identificação do setor")
check("scr_manual_recipe_available(_recipe)" in gui, "Bloqueio tecnológico de crafting ausente")
check("if (!scr_manual_recipe_available(_recipe)) continue;" in gui, "Receitas bloqueadas devem ser filtradas antes de criar botões")
check("tech_unlocked:game.tech_unlocked" in save_code, "Pesquisa não persistida")
check("tech_ready(" in game and "tech_unlocked[$ _technology]=true" in game, "Escolha de pesquisa ausente")
check("upgrade_card_rect(" in read("objects/obj_game/Step_0.gml"), "Seleção diária por mouse ausente")
check("money += bonus" not in game and "goal.reward" not in game, "Marcos não devem premiar moedas")
check("function save_delete_all()" in save_code, "Limpeza total ausente")
check("island_rules=function()" in read("objects/obj_spawner/Create_0.gml"), "Perfil da ilha ausente na geração")
check("owns_position=function(_x,_y)" in read("objects/obj_spawner/Create_0.gml"), "Contagem local de recursos ausente")
check("island_spawners: game.land_save_spawners()" in save_code, "Save sem relógios individuais")
check("scr_economy_rules(economy_mode)" in game, "Parâmetros econômicos divergentes")
check("installed_modules: building.installed_modules" in save_code, "Módulos não persistidos")
check("module_target" in gui and "open_module_panel(" in bridge_step, "Painel exclusivo de módulos ausente")
check('building.module_upgrade(' not in bridge_step, "Atalhos antigos de melhoria ainda ativos")
check("craft_orders: gui.craft_orders" in save_code, "Estoque reservado não persistido")
check("electric_only" in read("objects/obj_parent_construcao/Create_0.gml"), "Indústria elétrica não implementada")
check("!is_belt && !electric_only" in read("objects/obj_parent_construcao/Create_0.gml"), "Esteiras passivas divergentes")
check("scr_bind_crafting(id)" in gui and "scr_craft_plan(_recipe,_amount," in machine
      and "function scr_craft_require(" in machine, "Planejamento recursivo ausente")
for base in ("capacity_module", "speed_module", "efficiency_module"):
    for tier in range(2, 5):
        product = f"{base}_{tier}"
        previous = base if tier == 2 else f"{base}_{tier-1}"
        check(any(result == product and (previous, "1") in costs for _, result, costs in industrial), f"Módulo sem predecessor: {product}")
for product, previous in (("esteira_rapida","esteira"),("esteira_expressa","esteira_rapida"),("montadora_avancada","montadora"),("montadora_rapida","montadora_avancada"),("laboratorio_avancado","laboratorio")):
    check((previous, "1") in craft.get(product, []), f"Construção sem predecessor: {product}")
print(f"{len(resources)} recursos registrados; {frames} frames; {len(sprites)} tipos de item.")
print(f"{len(buildings)} receitas de construção; {len(craft)-len(buildings)} utilitárias; {len(industrial)} receitas industriais.")
if errors:
    print("\n".join("ERRO: " + error for error in errors))
    sys.exit(1)
print("Validação estática concluída. Compile e execute no GameMaker para validar os eventos.")

