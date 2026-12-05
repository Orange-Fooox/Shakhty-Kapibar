extends Node3D

# Шахты капибар — полная Godot-адаптация HTML-версии.
# Мир генерируется послойно: каждая колонна шахты имеет собственную глубину.

const GRID_SIZE := 9
const GRID_CENTER := 4
const DIG_MIN := 1
const DIG_MAX := 7
const CELL_SIZE := 1.45
const LAYER_HEIGHT := 1.12
const MAX_DEPTH := 500
const MAX_VISIBLE_WORKERS := 64
const RELIC_STEP := 40
const REBIRTH_DEPTH := 150
const HP_GROWTH := 1.045
const SAVE_PATH := "user://capybara_mines_v3.json"
const BACKUP_SAVE_PATH := "user://capybara_mines_v3.json.bak"
const TEMP_SAVE_PATH := "user://capybara_mines_v3.json.tmp"
const LEGACY_SAVE_PATH := "user://capybara_mines.cfg"
const GOALS: Array[int] = [25, 50, 80, 120, 170, 230, 300, 400]
const DIRECTIONS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1)
]

const BIOMES: Array[Dictionary] = [
	{"name": "🌱 Луга", "end": 12, "color": Color("#8c5c38"), "hp": 1.0, "accent": Color("#5aac3c")},
	{"name": "🧱 Глина", "end": 30, "color": Color("#b25c3c"), "hp": 1.5, "accent": Color("#6a3320")},
	{"name": "🪨 Каменоломня", "end": 55, "color": Color("#7c7c84"), "hp": 2.2, "accent": Color("#c4c8d0")},
	{"name": "💎 Кристальные пещеры", "end": 85, "color": Color("#38568c"), "hp": 3.0, "accent": Color("#7ff4ff")},
	{"name": "🌋 Магма", "end": 120, "color": Color("#6e2218"), "hp": 4.2, "accent": Color("#ff9a2a")},
	{"name": "❄️ Ледник", "end": 155, "color": Color("#96c8e8"), "hp": 6.0, "accent": Color("#ffffff")},
	{"name": "🕳 Бездна", "end": 195, "color": Color("#3c2c5c"), "hp": 9.0, "accent": Color("#c07bff")},
	{"name": "👑 Золотые недра", "end": 240, "color": Color("#c8a032"), "hp": 14.0, "accent": Color("#fff2a0")}
]

const MINE_GEOLOGIES: Array[Dictionary] = [
	{"id": "balanced", "name": "Смешанные пласты", "description": "Ровный баланс добычи и опасности", "coin_mult": 1.0, "gem_bonus": 0.0, "enemy_hp_mult": 1.0, "ore_mult": 1.0},
	{"id": "gold", "name": "Золотая жила", "description": "+25% монет за блоки и +10% сырья", "coin_mult": 1.25, "gem_bonus": 0.0, "enemy_hp_mult": 1.0, "ore_mult": 1.10},
	{"id": "crystal", "name": "Кристальные пласты", "description": "+8% к шансу самоцветов", "coin_mult": 1.0, "gem_bonus": 0.08, "enemy_hp_mult": 1.0, "ore_mult": 0.90},
	{"id": "ancient", "name": "Древние катакомбы", "description": "+10% монет, ослабленные стражи и богатая руда", "coin_mult": 1.10, "gem_bonus": 0.02, "enemy_hp_mult": 0.90, "ore_mult": 1.18},
	{"id": "abyss", "name": "Разлом бездны", "description": "+15% монет, но враги крепче на 15%", "coin_mult": 1.15, "gem_bonus": 0.04, "enemy_hp_mult": 1.15, "ore_mult": 1.25}
]

const WORKER_TYPES: Array[Dictionary] = [
	{"id": "miner", "name": "Шахтёр", "icon": "⛏️", "base": 25, "damage": 2.5, "rate": 1.0, "body": Color("#a8703a"), "hat": Color("#ffc928"), "tool": "pick"},
	{"id": "jack", "name": "Отбойник", "icon": "🔨", "base": 300, "damage": 6.0, "rate": 2.2, "body": Color("#9a6a40"), "hat": Color("#ff7a2a"), "tool": "hammer"},
	{"id": "dyn", "name": "Динамитчик", "icon": "🧨", "base": 2500, "damage": 22.0, "rate": 0.55, "body": Color("#b4784a"), "hat": Color("#e83a3a"), "tool": "dynamite"},
	{"id": "drill", "name": "Буровик", "icon": "🌀", "base": 25000, "damage": 100.0, "rate": 1.3, "body": Color("#8a8a96"), "hat": Color("#3a8aff"), "tool": "drill"},
	{"id": "gardener", "name": "Садовод", "icon": "🌱", "base": 6500, "damage": 24.0, "rate": 1.8, "body": Color("#9d7745"), "hat": Color("#5eb75b"), "tool": "shovel"},
	{"id": "geologist", "name": "Геолог", "icon": "💎", "base": 9000, "damage": 38.0, "rate": 1.15, "body": Color("#b17b4c"), "hat": Color("#55d6db"), "tool": "lantern"},
	{"id": "engineer", "name": "Инженер", "icon": "⚙️", "base": 65000, "damage": 160.0, "rate": 1.4, "body": Color("#9a8a64"), "hat": Color("#df9c32"), "tool": "wrench"},
	{"id": "prospector", "name": "Старатель", "icon": "🪙", "base": 180000, "damage": 360.0, "rate": 1.6, "body": Color("#946346"), "hat": Color("#e4c45d"), "tool": "detector"},
	{"id": "alchemist", "name": "Алхимик", "icon": "🧪", "base": 520000, "damage": 850.0, "rate": 1.2, "body": Color("#8d6d8d"), "hat": Color("#a47de0"), "tool": "staff"},
	{"id": "captain", "name": "Капитан", "icon": "🧭", "base": 1400000, "damage": 1800.0, "rate": 1.55, "body": Color("#9b6848"), "hat": Color("#6e8bd8"), "tool": "flag"},
	{"id": "explorer", "name": "Путешественник", "icon": "🗺️", "base": 3800000, "damage": 4200.0, "rate": 1.7, "body": Color("#96714a"), "hat": Color("#bd7d44"), "tool": "compass"},
	{"id": "guardian", "name": "Страж шахты", "icon": "🛡️", "base": 7200000, "damage": 6200.0, "rate": 1.3, "body": Color("#9b7857"), "hat": Color("#4d83bd"), "tool": "shield"},
	{"id": "medic", "name": "Медик", "icon": "🩹", "base": 9800000, "damage": 2600.0, "rate": 1.4, "body": Color("#b28c65"), "hat": Color("#e9eee6"), "tool": "medkit"},
	{"id": "bomber", "name": "Подрывник", "icon": "💣", "base": 16500000, "damage": 9800.0, "rate": 0.8, "body": Color("#9d704d"), "hat": Color("#d45143"), "tool": "dynamite"},
	{"id": "royal", "name": "Королевская капибара", "icon": "👑", "base": 12000000, "damage": 11000.0, "rate": 1.85, "body": Color("#a47d53"), "hat": Color("#e8c44c"), "tool": "scepter"},
	{"id": "lumberjack", "name": "Лесоруб", "icon": "🪓", "base": 28000000, "damage": 18500.0, "rate": 1.8, "body": Color("#a96e43"), "hat": Color("#4e8a44"), "tool": "axe"},
	{"id": "scout", "name": "Следопыт", "icon": "🏹", "base": 62000000, "damage": 29000.0, "rate": 2.05, "body": Color("#916447"), "hat": Color("#47765d"), "tool": "detector"},
	{"id": "blacksmith", "name": "Кузнец", "icon": "⚒️", "base": 145000000, "damage": 46000.0, "rate": 1.6, "body": Color("#77777c"), "hat": Color("#bd533e"), "tool": "hammer"},
	{"id": "crystal", "name": "Кристалломант", "icon": "🔮", "base": 360000000, "damage": 78000.0, "rate": 1.45, "body": Color("#8c6e9f"), "hat": Color("#4ec9d5"), "tool": "staff"},
	{"id": "archivist", "name": "Архивариус", "icon": "📜", "base": 850000000, "damage": 135000.0, "rate": 1.75, "body": Color("#8f785c"), "hat": Color("#b99c5c"), "tool": "compass"},
	{"id": "astronomer", "name": "Звездочёт", "icon": "🌟", "base": 2100000000, "damage": 240000.0, "rate": 1.9, "body": Color("#657aa4"), "hat": Color("#d4a8e6"), "tool": "scepter"}
]

const SKILLS: Array[Dictionary] = [
	{"id": "pick", "icon": "👆", "name": "Сила клика", "desc": "+1.5 урона ручной добычи", "currency": "coins", "base": 20, "growth": 1.5, "max": 30},
	{"id": "crit", "icon": "🎯", "name": "Критический удар", "desc": "+5% шанс нанести ×5 урона", "currency": "coins", "base": 150, "growth": 1.7, "max": 12},
	{"id": "auto", "icon": "⛏️", "name": "Закалка кирок", "desc": "+12% урона всех работников", "currency": "coins", "base": 100, "growth": 1.6, "max": 30},
	{"id": "spd", "icon": "⚡", "name": "Скорость", "desc": "+10% скорости ударов", "currency": "coins", "base": 120, "growth": 1.6, "max": 25},
	{"id": "luck", "icon": "🍀", "name": "Удача", "desc": "+10% монет за добычу", "currency": "coins", "base": 200, "growth": 1.7, "max": 20},
	{"id": "geo", "icon": "🧭", "name": "Геолог", "desc": "+15% монет за блоки", "currency": "coins", "base": 400, "growth": 1.8, "max": 15},
	{"id": "disc", "icon": "🏷️", "name": "Скидка на найм", "desc": "−3% к цене найма капибар", "currency": "coins", "base": 600, "growth": 1.8, "max": 15},
	{"id": "team", "icon": "🤝", "name": "Командная работа", "desc": "+8% к скорости всей бригады", "currency": "coins", "base": 850, "growth": 1.7, "max": 25},
	{"id": "rich", "icon": "💰", "name": "Жила богача", "desc": "+12% монет за каждый блок", "currency": "coins", "base": 1100, "growth": 1.8, "max": 20},
	{"id": "stamina", "icon": "💪", "name": "Мощный замах", "desc": "+10% ручного урона", "currency": "coins", "base": 1400, "growth": 1.75, "max": 20},
	{"id": "magnet", "icon": "🧲", "name": "Магнитный рюкзак", "desc": "Добыча и монеты притягиваются дальше", "currency": "gems", "base": 3, "growth": 1.8, "max": 15},
	{"id": "drill", "icon": "⚙️", "name": "Турбопривод", "desc": "+12% урона работников", "currency": "gems", "base": 4, "growth": 1.8, "max": 20},
	{"id": "blast", "icon": "💣", "name": "Большой взрыв", "desc": "+18% урона по соседним блокам", "currency": "gems", "base": 5, "growth": 1.85, "max": 15},
	{"id": "treasure", "icon": "✨", "name": "Чутьё на сокровища", "desc": "+2% к шансу самоцветов", "currency": "gems", "base": 5, "growth": 1.85, "max": 15},
	{"id": "echo", "icon": "🔔", "name": "Эхо кирки", "desc": "+4% шанс повторного удара", "currency": "gems", "base": 6, "growth": 1.9, "max": 15},
	{"id": "survey", "icon": "🧭", "name": "Большая экспедиция", "desc": "+15% награды за цели глубины", "currency": "gems", "base": 7, "growth": 1.9, "max": 15},
	{"id": "thunder", "icon": "🌩️", "name": "Гром", "desc": "Молния автоматически бьёт блоки", "currency": "gems", "base": 3, "growth": 1.8, "max": 10},
	{"id": "wave", "icon": "💥", "name": "Ударная волна", "desc": "Периодически ломает блоки вокруг цели", "currency": "gems", "base": 5, "growth": 1.9, "max": 10},
	{"id": "giant", "icon": "🦫", "name": "Гигантская капибара", "desc": "Открывает усиление ×3 к урону", "currency": "gems", "base": 8, "growth": 2.0, "max": 10},
	{"id": "gemn", "icon": "💠", "name": "Нюх на самоцветы", "desc": "+25% к шансу найти кристалл", "currency": "gems", "base": 4, "growth": 1.8, "max": 10},
	{"id": "fever", "icon": "🤑", "name": "Золотая лихорадка", "desc": "Открывает усиление ×3 к монетам", "currency": "gems", "base": 6, "growth": 1.8, "max": 10}
]

const WORKER_TRAITS: Array[Dictionary] = [
	{"id": "industrious", "name": "Трудолюбивый", "icon": "⚒️", "damage_mult": 1.08, "rate_mult": 1.18, "coin_mult": 1.0, "desc": "+18% скорость добычи"},
	{"id": "strong", "name": "Силач", "icon": "💪", "damage_mult": 1.24, "rate_mult": 0.98, "coin_mult": 1.0, "desc": "+24% урон"},
	{"id": "lucky", "name": "Удачливый", "icon": "🍀", "damage_mult": 0.96, "rate_mult": 1.06, "coin_mult": 1.18, "desc": "+18% доход бригады"},
	{"id": "genius", "name": "Изобретательный", "icon": "💡", "damage_mult": 1.12, "rate_mult": 1.08, "coin_mult": 1.04, "desc": "+12% урон и +8% скорость"},
	{"id": "careful", "name": "Аккуратный", "icon": "🧤", "damage_mult": 1.10, "rate_mult": 1.04, "coin_mult": 1.08, "desc": "+10% урон и +8% доход"},
	{"id": "lazy", "name": "Немного ленивый", "icon": "😴", "damage_mult": 1.02, "rate_mult": 0.86, "coin_mult": 1.0, "desc": "Спокойный характер, −14% скорость"}
]

const FORGE_RECIPES: Array[Dictionary] = [
	{"id": "reinforced_pick", "name": "Закалённая кирка", "icon": "⛏️", "desc": "+12% ручной урон за уровень", "coins": 1800, "gems": 0, "growth": 2.0, "blueprints": 0},
	{"id": "crystal_core", "name": "Кристальное ядро", "icon": "💎", "desc": "+8% урон всей бригады за уровень", "coins": 6500, "gems": 2, "growth": 2.05, "blueprints": 0},
	{"id": "lucky_compass", "name": "Компас геолога", "icon": "🧭", "desc": "+1,5% шанс самоцветов за уровень", "coins": 9000, "gems": 3, "growth": 2.1, "blueprints": 0},
	{"id": "abyssal_pick", "name": "Кирка бездны", "icon": "🌌", "desc": "+20% ручной и рабочий урон за уровень", "coins": 42000, "gems": 8, "growth": 2.25, "blueprints": 1}
]

const BASE_BUILDINGS: Array[Dictionary] = [
	{"id": "barracks", "name": "Казарма", "icon": "🛡️", "desc": "+8% урона всей бригады за уровень", "base": 2500, "growth": 1.90, "max": 10},
	{"id": "warehouse", "name": "Склад", "icon": "📦", "desc": "+8% монет за добычу за уровень", "base": 3200, "growth": 1.92, "max": 10},
	{"id": "laboratory", "name": "Лаборатория", "icon": "🔬", "desc": "+1% шанс самоцветов за уровень", "base": 6500, "growth": 2.00, "max": 10},
	{"id": "workshop", "name": "Мастерская", "icon": "⚒️", "desc": "+7% урона ручной кирки за уровень", "base": 9000, "growth": 2.05, "max": 10},
	{"id": "watchtower", "name": "Сторожевая башня", "icon": "🏹", "desc": "Замедляет противников на 6% за уровень", "base": 12000, "growth": 2.10, "max": 10},
	{"id": "infirmary", "name": "Лазарет", "icon": "🏥", "desc": "+8% здоровья капибар и быстрее восстановление за уровень", "base": 16000, "growth": 2.08, "max": 10},
	{"id": "guild", "name": "Гильдия шахтёров", "icon": "⚔️", "desc": "+12% боевого урона капибар за уровень", "base": 18500, "growth": 2.10, "max": 10},
	{"id": "wall", "name": "Частокол", "icon": "🪵", "desc": "−7% урона от врагов за уровень", "base": 22000, "growth": 2.12, "max": 10}
]

const SITE_BUILDINGS: Array[Dictionary] = [
	{"id": "lift", "name": "Шахтный подъёмник", "icon": "🛗", "desc": "+5% скорости работы бригады на этой шахте за уровень", "base": 8500, "growth": 1.85, "max": 8},
	{"id": "refinery", "name": "Рудный сортировщик", "icon": "⚒️", "desc": "+7% монет за добычу на этой шахте за уровень", "base": 6500, "growth": 1.88, "max": 8},
	{"id": "survey", "name": "Геологический пост", "icon": "🔭", "desc": "+0,8% к шансу самоцветов на этой шахте за уровень", "base": 9500, "growth": 1.92, "max": 8},
	{"id": "guard", "name": "Охранный пост", "icon": "🛡️", "desc": "−5% урона врагов на этой шахте за уровень", "base": 7200, "growth": 1.90, "max": 8},
	{"id": "extractor", "name": "Рудный экстрактор", "icon": "⛏️", "desc": "Производит руду даже когда ты занят другой шахтой", "base": 11000, "growth": 1.92, "max": 8},
	{"id": "smelter", "name": "Плавильня", "icon": "🔥", "desc": "Перерабатывает руду в товарные слитки", "base": 14500, "growth": 1.95, "max": 8},
	{"id": "warehouse", "name": "Склад снабжения", "icon": "📦", "desc": "+180 единиц вместимости руды и слитков за уровень", "base": 7800, "growth": 1.88, "max": 8},
	{"id": "trade_route", "name": "Торговый маршрут", "icon": "🚚", "desc": "Автоматически продаёт слитки; сеть шахт повышает цену", "base": 18500, "growth": 2.02, "max": 8}
]

const GEOLOGY_EVENTS: Dictionary = {
	"balanced": {"id": "caravan", "title": "Караван снабжения", "description": "Торговцы привезли монеты и выгодные контракты.", "icon": "🚚"},
	"gold": {"id": "gold_rush", "title": "Золотая лихорадка", "description": "Вскрыта богатая золотая жила. Забери премию и активируй выгодный рынок.", "icon": "🪙"},
	"crystal": {"id": "crystal_resonance", "title": "Кристальный резонанс", "description": "Пласты звенят: самоцветы усиливают друг друга.", "icon": "💎"},
	"ancient": {"id": "lost_expedition", "title": "Следы древней экспедиции", "description": "Найден тайник пропавших геологов с редким чертежом.", "icon": "📜"},
	"abyss": {"id": "rift_surge", "title": "Импульс разлома", "description": "Бездна выбрасывает сокровища, но на время усиливает подземных тварей.", "icon": "🕳️"}
}

const RELICS: Array[Dictionary] = [
	{"name": "Кирка предков", "kind": "power", "mult": 1.15},
	{"name": "Золотая чаша", "kind": "coin", "mult": 1.20},
	{"name": "Ботинки ветра", "kind": "speed", "mult": 1.15},
	{"name": "Амулет удачи", "kind": "luck", "mult": 1.25},
	{"name": "Маска шахтёра", "kind": "power", "mult": 1.20},
	{"name": "Урна эха", "kind": "speed", "mult": 1.15},
	{"name": "Жезл грома", "kind": "coin", "mult": 1.30},
	{"name": "Корона капибары", "kind": "all", "mult": 1.20}
]

const ENEMY_TYPES: Array[Dictionary] = [
	{"id": "slime_green", "name": "Зелёный слизень", "model": "slime_green", "scale": 0.5600, "height": 1.12, "hp": 32, "hp_depth": 0.310, "speed": 0.650, "reward": 35, "min_depth": 20, "attack": "stun", "float": 0.04, "damage_scale": 1.00},
	{"id": "slime_blue", "name": "Ледяной слизень", "model": "slime_blue", "scale": 0.5600, "height": 1.12, "hp": 38, "hp_depth": 0.346, "speed": 0.665, "reward": 42, "min_depth": 28, "attack": "web", "float": 0.04, "damage_scale": 1.00},
	{"id": "slime_pink", "name": "Розовый слизень", "model": "slime_pink", "scale": 0.5476, "height": 1.15, "hp": 53, "hp_depth": 0.436, "speed": 0.720, "reward": 59, "min_depth": 48, "attack": "stun", "float": 0.04, "damage_scale": 1.00},
	{"id": "skeleton_warrior", "name": "Костяной воин", "model": "skeleton_warrior", "scale": 0.3895, "height": 1.48, "hp": 43, "hp_depth": 0.378, "speed": 0.755, "reward": 48, "min_depth": 35, "attack": "stun", "float": 0.00, "damage_scale": 1.00},
	{"id": "skeleton_archer", "name": "Скелет-лучник", "model": "skeleton_archer", "scale": 0.3895, "height": 1.48, "hp": 83, "hp_depth": 0.625, "speed": 0.790, "reward": 94, "min_depth": 90, "attack": "ranged", "float": 0.00, "damage_scale": 1.00},
	{"id": "goblin", "name": "Шахтный гоблин", "model": "goblin", "scale": 0.5360, "height": 1.34, "hp": 36, "hp_depth": 0.333, "speed": 0.960, "reward": 39, "min_depth": 25, "attack": "steal", "float": 0.00, "damage_scale": 1.00},
	{"id": "goblin_shaman", "name": "Шахтный шаман", "model": "goblin_shaman", "scale": 0.4229, "height": 1.48, "hp": 65, "hp_depth": 0.512, "speed": 0.685, "reward": 73, "min_depth": 65, "attack": "ranged", "float": 0.00, "damage_scale": 1.00},
	{"id": "orc", "name": "Подземный орк", "model": "orc", "scale": 0.4684, "height": 1.78, "hp": 115, "hp_depth": 0.827, "speed": 1.080, "reward": 133, "min_depth": 135, "attack": "charge", "float": 0.00, "damage_scale": 0.90},
	{"id": "imp", "name": "Подземный бес", "model": "imp", "scale": 0.4571, "height": 1.28, "hp": 77, "hp_depth": 0.589, "speed": 0.755, "reward": 88, "min_depth": 82, "attack": "burn", "float": 0.00, "damage_scale": 1.00},
	{"id": "bat", "name": "Пещерный нетопырь", "model": "bat", "scale": 0.5647, "height": 0.96, "hp": 37, "hp_depth": 0.337, "speed": 0.790, "reward": 40, "min_depth": 26, "attack": "ranged", "float": 0.78, "damage_scale": 1.00},
	{"id": "spider", "name": "Пещерный паук", "model": "spider", "scale": 0.5048, "height": 1.06, "hp": 55, "hp_depth": 0.454, "speed": 0.630, "reward": 62, "min_depth": 52, "attack": "web", "float": 0.00, "damage_scale": 1.00},
	{"id": "shroomling", "name": "Грибной ходок", "model": "shroomling", "scale": 0.5091, "height": 1.12, "hp": 48, "hp_depth": 0.409, "speed": 0.645, "reward": 54, "min_depth": 42, "attack": "curse", "float": 0.00, "damage_scale": 1.00},
	{"id": "ghost", "name": "Шахтный призрак", "model": "ghost", "scale": 0.5120, "height": 1.28, "hp": 73, "hp_depth": 0.562, "speed": 0.660, "reward": 83, "min_depth": 76, "attack": "drain", "float": 0.42, "damage_scale": 1.00},
	{"id": "mimic", "name": "Мимик-сундук", "model": "mimic", "scale": 0.3556, "height": 0.96, "hp": 84, "hp_depth": 0.634, "speed": 1.065, "reward": 96, "min_depth": 92, "attack": "steal", "float": 0.00, "damage_scale": 1.00},
	{"id": "slime_magma", "name": "Магмовый слизень", "model": "slime_magma", "scale": 0.5130, "height": 1.18, "hp": 90, "hp_depth": 0.670, "speed": 0.790, "reward": 103, "min_depth": 100, "attack": "burn", "float": 0.04, "damage_scale": 1.00},
	{"id": "slime_shadow", "name": "Теневой слизень", "model": "slime_shadow", "scale": 0.5130, "height": 1.18, "hp": 126, "hp_depth": 0.895, "speed": 0.590, "reward": 146, "min_depth": 150, "attack": "drain", "float": 0.08, "damage_scale": 1.00},
	{"id": "fire_elemental", "name": "Огненный элементаль", "model": "fire_elemental", "scale": 0.3864, "height": 1.70, "hp": 104, "hp_depth": 0.760, "speed": 0.685, "reward": 120, "min_depth": 120, "attack": "burn", "float": 0.10, "damage_scale": 1.00},
	{"id": "frost_elemental", "name": "Ледяной элементаль", "model": "frost_elemental", "scale": 0.3767, "height": 1.62, "hp": 144, "hp_depth": 1.008, "speed": 0.700, "reward": 167, "min_depth": 175, "attack": "web", "float": 0.12, "damage_scale": 1.00},
	{"id": "storm_elemental", "name": "Грозовой элементаль", "model": "storm_elemental", "scale": 0.4750, "height": 1.52, "hp": 176, "hp_depth": 1.210, "speed": 0.755, "reward": 205, "min_depth": 220, "attack": "ranged", "float": 0.38, "damage_scale": 1.00},
	{"id": "zombie", "name": "Шахтный зомби", "model": "zombie", "scale": 0.5071, "height": 1.42, "hp": 76, "hp_depth": 0.580, "speed": 0.730, "reward": 86, "min_depth": 80, "attack": "drain", "float": 0.00, "damage_scale": 1.00},
	{"id": "mummy", "name": "Проклятая мумия", "model": "mummy", "scale": 0.5680, "height": 1.42, "hp": 112, "hp_depth": 0.805, "speed": 0.650, "reward": 128, "min_depth": 130, "attack": "stun", "float": 0.00, "damage_scale": 1.00},
	{"id": "skeleton_mage", "name": "Скелет-маг", "model": "skeleton_mage", "scale": 0.3375, "height": 1.62, "hp": 137, "hp_depth": 0.962, "speed": 0.685, "reward": 158, "min_depth": 165, "attack": "ranged", "float": 0.00, "damage_scale": 1.00},
	{"id": "wraith", "name": "Призрачный жнец", "model": "wraith", "scale": 0.3805, "height": 1.56, "hp": 169, "hp_depth": 1.165, "speed": 0.660, "reward": 196, "min_depth": 210, "attack": "drain", "float": 0.50, "damage_scale": 1.00},
	{"id": "bone_hound", "name": "Костяная гончая", "model": "bone_hound", "scale": 0.3379, "height": 0.98, "hp": 97, "hp_depth": 0.715, "speed": 1.115, "reward": 112, "min_depth": 110, "attack": "charge", "float": 0.00, "damage_scale": 1.00},
	{"id": "wolf", "name": "Подземный волк", "model": "wolf", "scale": 0.3517, "height": 1.02, "hp": 47, "hp_depth": 0.400, "speed": 1.150, "reward": 52, "min_depth": 40, "attack": "charge", "float": 0.00, "damage_scale": 1.00},
	{"id": "boar", "name": "Каменный кабан", "model": "boar", "scale": 0.4773, "height": 1.05, "hp": 58, "hp_depth": 0.467, "speed": 1.010, "reward": 65, "min_depth": 55, "attack": "charge", "float": 0.00, "damage_scale": 1.00},
	{"id": "cave_bear", "name": "Пещерный медведь", "model": "cave_bear", "scale": 0.5030, "height": 1.66, "hp": 148, "hp_depth": 1.030, "speed": 1.045, "reward": 171, "min_depth": 180, "attack": "charge", "float": 0.00, "damage_scale": 0.90},
	{"id": "giant_rat", "name": "Гигантская крыса", "model": "giant_rat", "scale": 0.4524, "height": 0.95, "hp": 41, "hp_depth": 0.364, "speed": 1.030, "reward": 45, "min_depth": 32, "attack": "steal", "float": 0.00, "damage_scale": 1.00},
	{"id": "serpent", "name": "Подземный змей", "model": "serpent", "scale": 0.5520, "height": 1.38, "hp": 158, "hp_depth": 1.097, "speed": 1.115, "reward": 184, "min_depth": 195, "attack": "charge", "float": 0.00, "damage_scale": 1.00},
	{"id": "pudge_demon", "name": "Демон-обжора", "model": "pudge_demon", "scale": 0.5379, "height": 1.56, "hp": 209, "hp_depth": 1.412, "speed": 0.790, "reward": 243, "min_depth": 265, "attack": "burn", "float": 0.00, "damage_scale": 1.00},
	{"id": "gazer", "name": "Глаз-бес", "model": "gazer", "scale": 0.4821, "height": 1.35, "hp": 184, "hp_depth": 1.255, "speed": 0.650, "reward": 214, "min_depth": 230, "attack": "ranged", "float": 0.26, "damage_scale": 1.00},
	{"id": "hellhound", "name": "Пламенный пёс", "model": "hellhound", "scale": 0.4214, "height": 1.18, "hp": 176, "hp_depth": 1.210, "speed": 0.685, "reward": 205, "min_depth": 220, "attack": "burn", "float": 0.00, "damage_scale": 1.00},
	{"id": "crab", "name": "Кристальный краб", "model": "crab", "scale": 0.4900, "height": 0.98, "hp": 58, "hp_depth": 0.467, "speed": 0.560, "reward": 65, "min_depth": 55, "attack": "armored", "float": 0.00, "damage_scale": 0.72},
	{"id": "fishfolk", "name": "Подземный тритон", "model": "fishfolk", "scale": 0.3946, "height": 1.46, "hp": 132, "hp_depth": 0.931, "speed": 0.755, "reward": 152, "min_depth": 158, "attack": "ranged", "float": 0.00, "damage_scale": 1.00},
	{"id": "jellyfish", "name": "Пещерная медуза", "model": "jellyfish", "scale": 0.4519, "height": 1.22, "hp": 151, "hp_depth": 1.052, "speed": 0.730, "reward": 175, "min_depth": 185, "attack": "drain", "float": 0.72, "damage_scale": 1.00},
	{"id": "rhino_beetle", "name": "Таранный жук", "model": "rhino_beetle", "scale": 0.4696, "height": 1.08, "hp": 68, "hp_depth": 0.535, "speed": 1.010, "reward": 78, "min_depth": 70, "attack": "charge", "float": 0.00, "damage_scale": 1.00},
	{"id": "wasp", "name": "Шахтная оса", "model": "wasp", "scale": 0.3333, "height": 0.90, "hp": 94, "hp_depth": 0.693, "speed": 0.685, "reward": 107, "min_depth": 105, "attack": "ranged", "float": 0.00, "damage_scale": 1.00},
	{"id": "scorpion", "name": "Кристальный скорпион", "model": "scorpion", "scale": 0.3852, "height": 1.04, "hp": 166, "hp_depth": 1.142, "speed": 1.080, "reward": 192, "min_depth": 205, "attack": "charge", "float": 0.00, "damage_scale": 1.00},
	{"id": "ant_soldier", "name": "Боевая муравьиха", "model": "ant_soldier", "scale": 0.4435, "height": 1.02, "hp": 108, "hp_depth": 0.782, "speed": 1.115, "reward": 124, "min_depth": 125, "attack": "charge", "float": 0.00, "damage_scale": 1.00},
	{"id": "living_armor", "name": "Живые доспехи", "model": "living_armor", "scale": 0.3897, "height": 1.52, "hp": 194, "hp_depth": 1.322, "speed": 0.630, "reward": 226, "min_depth": 245, "attack": "armored", "float": 0.00, "damage_scale": 0.72},
	{"id": "scarecrow", "name": "Пугало недр", "model": "scarecrow", "scale": 0.3682, "height": 1.62, "hp": 122, "hp_depth": 0.872, "speed": 0.610, "reward": 141, "min_depth": 145, "attack": "curse", "float": 0.00, "damage_scale": 1.00},
	{"id": "gargoyle", "name": "Каменная гаргулья", "model": "gargoyle", "scale": 0.4457, "height": 1.56, "hp": 223, "hp_depth": 1.502, "speed": 0.525, "reward": 260, "min_depth": 285, "attack": "armored", "float": 0.00, "damage_scale": 0.72}
]

const ENEMY_BOSSES: Array[Dictionary] = [
	{"id": "minotaur", "name": "Минотавр недр", "model": "minotaur", "scale": 0.5521, "height": 2.65, "hp": 520, "hp_depth": 5.00, "speed": 0.64, "reward": 950, "min_depth": 140, "attack": "boss", "float": 0.0, "damage_scale": 0.48, "boss": true},
	{"id": "magma_titan", "name": "Магмовый титан", "model": "magma_titan", "scale": 0.6132, "height": 3.25, "hp": 920, "hp_depth": 6.80, "speed": 0.50, "reward": 1750, "min_depth": 260, "attack": "boss", "float": 0.0, "damage_scale": 0.40, "boss": true},
	{"id": "dread_knight", "name": "Рыцарь бездны", "model": "dread_knight", "scale": 0.5357, "height": 3.00, "hp": 1180, "hp_depth": 8.20, "speed": 0.62, "reward": 2400, "min_depth": 360, "attack": "boss", "float": 0.0, "damage_scale": 0.46, "boss": true}
]

var state: Dictionary = {}
var gameplay_started := false
var graphics_quality := "medium"
var audio_quality := "high"
var base_building_nodes: Dictionary = {}
var site_building_nodes: Dictionary = {}
var site_building_buttons: Dictionary = {}
var event_panel: PanelContainer
var event_title_label: Label
var event_detail_label: Label
var event_claim_button: Button
var incident_panel: PanelContainer
var incident_title_label: Label
var incident_detail_label: Label
var incident_action_button: Button
var site_economy_sell_button: Button
var site_contract_label: Label
var site_contract_button: Button
var column_depths: Array[int] = []
var generated_layers: Dictionary = {}
var blocks: Dictionary = {}
var workers: Array[Dictionary] = []
var secret_room_nodes: Dictionary = {}
var forge_buttons: Dictionary = {}
var expedition_button: Button
var expedition_status_label: Label
var forge_scroll: ScrollContainer
var expedition_scroll: ScrollContainer
var forge_page: VBoxContainer
var expedition_page: VBoxContainer
var base_page: VBoxContainer
var base_scroll: ScrollContainer
var base_tab_button: Button
var site_page: VBoxContainer
var site_scroll: ScrollContainer
var site_tab_button: Button
var base_buttons: Dictionary = {}
var forge_tab_button: Button
var expedition_tab_button: Button
var enemies: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var next_drop_id := 1
var coin_combo_count := 0
var coin_combo_timer := 0.0
var economy_tick_timer := 0.0
var mine_event_tick_timer := 0.0
var mine_incident_tick_timer := 0.0
var pickup_effect_count := 0
var floaters: Array[Dictionary] = []
var bolts: Array[Dictionary] = []

var world_root: Node3D
var map_root: Node3D
var camera: Camera3D
var player: Node3D
var player_arm: Node3D
var player_body: MeshInstance3D
var player_hp_label: Label3D
var world_environment: WorldEnvironment
var music_player: AudioStreamPlayer
var music_button: Button
var camera_view_button: Button
var mine_prev_button: Button
var mine_next_button: Button
var mine_new_button: Button
var music_enabled := true
var music_tracks: Dictionary = {}
var current_music_theme := ""
var music_event_theme := ""
var music_event_timer := 0.0
var music_switching := false
var sfx_streams: Dictionary = {}
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_cooldowns: Dictionary = {}
var sfx_player_index := 0
var nature_scene_cache: Dictionary = {}
var enemy_scene_cache: Dictionary = {}
var virtual_worker_timer := 0.0
var canvas_root: Control
var status_label: Label
var ui_labels: Dictionary = {}
var ui_buttons: Dictionary = {}
var skill_buttons: Dictionary = {}
var worker_hire_buttons: Dictionary = {}
var worker_upgrade_buttons: Dictionary = {}
var skill_page: VBoxContainer
var worker_page: VBoxContainer
var skill_scroll: ScrollContainer
var worker_scroll: ScrollContainer
var side_title: Label
var skills_tab_button: Button
var workers_tab_button: Button
var active_tab := "skills"
var confirmation_dialog: ConfirmationDialog

var rng := RandomNumberGenerator.new()
var material_cache: Dictionary = {}
var voxel_material_cache: Dictionary = {}
var block_sprite_cache: Dictionary = {}
var drop_material_coin: StandardMaterial3D
var drop_material_gem: StandardMaterial3D
var enemy_materials: Array[StandardMaterial3D] = []

var player_target := Vector3.ZERO
var target_cell := Vector2i(3, 3)
var is_player_moving := false
var is_player_mining := false
var player_mine_timer := 0.0
var player_hp := 120.0
var player_max_hp := 120.0
var player_regen_delay := 0.0
var camera_focus_world := Vector2.ZERO
var camera_view_mode := "underground"
var mine_placement_mode := false
var camera_shake_time := 0.0
var camera_shake_strength := 0.0
var camera_angle := 0.0
var camera_pitch := 0.62
var camera_distance := 26.0
var camera_dragging := false
var camera_pan_dragging := false
var camera_left_pan_dragging := false
var camera_left_pan_moved := false
var camera_left_pan_start := Vector2.ZERO
var camera_focus_depth := 0.0
var camera_auto_follow := true
var camera_auto_zoom := true
var camera_cutaway_enabled := true
var camera_last_cutaway_edge := -1
var last_mouse := Vector2.ZERO
var autosave_timer := 0.0
var ui_timer := 0.0
var enemy_timer := 6.2
var enemy_ambush_cooldown := 0.0
var block_burst_count := 0
var block_fragment_count := 0
var combat_spark_count := 0
var explosion_effect_count := 0
var dynamite_projectile_count := 0
var enemy_spawn_progress := 0
var boss_spawn_index := 0
var combat_clock := 0.0
var thunder_timer := 3.0
var wave_timer := 6.0
var current_average_depth := 0.0
var max_workers_visual := MAX_VISIBLE_WORKERS
var status_timer := 0.0
var offline_economy_reward := 0
var mobile_controls_root: PanelContainer
var touch_active := false
var touch_dragging := false
var touch_start_position := Vector2.ZERO
var touch_last_position := Vector2.ZERO


func _ready() -> void:
	rng.randomize()
	column_depths.resize(GRID_SIZE * GRID_SIZE)
	for i in range(column_depths.size()):
		column_depths[i] = 0
	_load_game()
	graphics_quality = str((state.get("settings", {}) as Dictionary).get("graphics_quality", "medium"))
	audio_quality = str((state.get("settings", {}) as Dictionary).get("audio_quality", "high"))
	_apply_saved_display_settings()
	_create_materials()
	_create_world()
	_apply_graphics_quality(false)
	_create_island_environment()
	_create_world_map()
	_apply_active_mine_transform()
	_refresh_mine_map_markers()
	_refresh_base_building_nodes()
	_refresh_site_building_nodes()
	_create_camera()
	_create_player()
	_rebuild_mine_from_save()
	_restore_secret_rooms()
	_create_ui()
	_create_music()
	_create_sfx_library()
	var away_coins := maxi(0, int(state.get("offline_economy_reward", 0)))
	if away_coins > 0:
		status_label.text = "Пока тебя не было, шахты произвели и продали ресурсы на %s монет!" % _format_number(away_coins)
		status_timer = 5.0
		state["offline_economy_reward"] = 0
	_restore_workers()
	_update_camera(1.0)
	_refresh_ui()
	_save_game()
	print("Шахты капибар: Godot 4 build initialized")



func _create_materials() -> void:
	material_cache.clear()
	voxel_material_cache.clear()
	drop_material_coin = _material(Color("#ffd23a"), 0.28, 0.45)
	drop_material_gem = _material(Color("#4fe3ff"), 0.22, 0.25)
	drop_material_gem.emission_enabled = true
	drop_material_gem.emission = Color("#0a5a70")
	enemy_materials = [
		_material(Color("#75533b"), 0.8),
		_material(Color("#4d3a70"), 0.62),
		_material(Color("#6f7480"), 0.72)
	]


func _material(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _make_grass_material() -> ShaderMaterial:
	var cache_key := "world_pixel_grass"
	if material_cache.has(cache_key):
		return material_cache[cache_key] as ShaderMaterial
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 cell = floor(world_pos.xz * 1.15);
	float n = hash21(cell);
	float detail = hash21(floor(world_pos.xz * 8.0));
	vec3 dark_grass = vec3(0.13, 0.27, 0.10);
	vec3 mid_grass = vec3(0.19, 0.36, 0.13);
	vec3 light_grass = vec3(0.25, 0.43, 0.16);
	vec3 grass = mix(dark_grass, mid_grass, smoothstep(0.18, 0.70, n));
	grass = mix(grass, light_grass, step(0.86, n) * 0.55);
	if (detail > 0.972) {
		grass *= 0.70;
	} else if (detail < 0.025) {
		grass *= 1.10;
	}
	ALBEDO = grass;
	ROUGHNESS = 1.0;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material_cache[cache_key] = material
	return material

func _make_soil_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = world_pos.xz * 0.72;
	float coarse = noise21(p);
	float fine = noise21(p * 5.0);
	float strata = 0.5 + 0.5 * sin(world_pos.y * 10.0 + coarse * 2.2);
	vec3 soil_a = vec3(0.25, 0.12, 0.075);
	vec3 soil_b = vec3(0.43, 0.22, 0.12);
	vec3 soil = mix(soil_a, soil_b, smoothstep(0.18, 0.82, coarse));
	soil *= 0.88 + 0.17 * strata;
	soil = mix(soil, vec3(0.58, 0.38, 0.24), smoothstep(0.78, 0.96, fine) * 0.22);
	ALBEDO = soil;
	ROUGHNESS = 1.0;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _create_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#438fc9")
	sky_mat.sky_horizon_color = Color("#d8e5c7")
	sky_mat.ground_bottom_color = Color("#3e6845")
	sky_mat.ground_horizon_color = Color("#91b56d")
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#dce8d0")
	env.ambient_light_energy = 0.46
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color("#a9c4a0")
	env.fog_density = 0.00115
	world_environment = WorldEnvironment.new()
	world_environment.environment = env
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "WarmVoxelSun"
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("#fff0d0")
	sun.light_energy = 0.96
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)

	var fill := OmniLight3D.new()
	fill.name = "WorldFill"
	fill.position = Vector3(0, 24, 0)
	fill.light_color = Color("#dcecff")
	fill.light_energy = 0.10
	fill.omni_range = 110.0
	add_child(fill)

	var rim := DirectionalLight3D.new()
	rim.name = "WarmRim"
	rim.rotation_degrees = Vector3(-22, 145, 0)
	rim.light_color = Color("#ffd39a")
	rim.light_energy = 0.12
	rim.shadow_enabled = false
	add_child(rim)

func _make_cube_mesh(size: Vector3, face_materials: Array) -> ArrayMesh:
	var half := size * 0.5
	var faces: Array = [
		[Vector3(-half.x, half.y, -half.z), Vector3(-half.x, half.y, half.z), Vector3(half.x, half.y, half.z), Vector3(half.x, half.y, -half.z)],
		[Vector3(-half.x, -half.y, -half.z), Vector3(half.x, -half.y, -half.z), Vector3(half.x, -half.y, half.z), Vector3(-half.x, -half.y, half.z)],
		[Vector3(-half.x, -half.y, -half.z), Vector3(-half.x, -half.y, half.z), Vector3(-half.x, half.y, half.z), Vector3(-half.x, half.y, -half.z)],
		[Vector3(half.x, -half.y, -half.z), Vector3(half.x, half.y, -half.z), Vector3(half.x, half.y, half.z), Vector3(half.x, -half.y, half.z)],
		[Vector3(-half.x, -half.y, half.z), Vector3(half.x, -half.y, half.z), Vector3(half.x, half.y, half.z), Vector3(-half.x, half.y, half.z)],
		[Vector3(-half.x, -half.y, -half.z), Vector3(-half.x, half.y, -half.z), Vector3(half.x, half.y, -half.z), Vector3(half.x, -half.y, -half.z)]
	]
	var face_normals: Array[Vector3] = [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]
	var mesh := ArrayMesh.new()
	for i in range(6):
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(faces[i])
		var normals := PackedVector3Array()
		for _n in range(4):
			normals.append(face_normals[i])
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if i < face_materials.size() and face_materials[i] is Material:
			mesh.surface_set_material(i, face_materials[i] as Material)
	return mesh


func _add_ground_patch(center: Vector3, size: Vector3, grass_material: Material, soil_material: Material) -> void:
	var ground := MeshInstance3D.new()
	ground.name = "LivingWorldGround"
	ground.position = center
	ground.mesh = _make_cube_mesh(size, [
		grass_material, soil_material,
		soil_material, soil_material,
		soil_material, soil_material
	])
	world_root.add_child(ground)
	# Отдельная поверхность травы гарантирует сплошной зелёный верх при изометрическом ракурсе.
	var turf := MeshInstance3D.new()
	var turf_mesh := PlaneMesh.new()
	turf_mesh.size = Vector2(size.x * 0.995, size.z * 0.995)
	turf.mesh = turf_mesh
	turf.material_override = grass_material
	turf.position = center + Vector3(0.0, size.y * 0.5 + 0.025, 0.0)
	turf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(turf)


func _nature_prop(model_name: String, position_3d: Vector3, scale_value := 1.0, rotation_y := 0.0) -> void:
	var packed: PackedScene = nature_scene_cache.get(model_name) as PackedScene
	if packed == null:
		var resource_path := "res://assets/nature-kit/Models/GLTF format/%s.glb" % model_name
		var loaded := load(resource_path)
		if loaded is not PackedScene:
			return
		packed = loaded as PackedScene
		nature_scene_cache[model_name] = packed
	var prop := packed.instantiate() as Node3D
	if prop == null:
		return
	world_root.add_child(prop)
	prop.position = position_3d
	prop.rotation.y = rotation_y
	prop.scale = Vector3.ONE * scale_value


func _create_grass_ring(outer_size: float, inner_size: float, grass_material: Material) -> void:
	# Четыре горизонтальные плоскости точно образуют квадратное кольцо вокруг шахты.
	var outer := outer_size
	var inner := inner_size
	var span := outer - inner
	var ground_specs: Array = [
		[Vector3(0, 0.025, -(outer + inner) * 0.5), Vector2(outer * 2.0, span)],
		[Vector3(0, 0.025, (outer + inner) * 0.5), Vector2(outer * 2.0, span)],
		[Vector3(-(outer + inner) * 0.5, 0.025, 0), Vector2(span, inner * 2.0)],
		[Vector3((outer + inner) * 0.5, 0.025, 0), Vector2(span, inner * 2.0)]
	]
	for spec in ground_specs:
		var patch := MeshInstance3D.new()
		var patch_mesh := PlaneMesh.new()
		patch_mesh.size = spec[1]
		patch.mesh = patch_mesh
		patch.material_override = grass_material
		patch.position = spec[0]
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(patch)
	# Толстый земляной борт вокруг острова, с коричневым срезом на боковых гранях.
	var cliff_material := _make_soil_material()
	var wall_specs: Array = [
		[Vector3(0, -1.30, -outer), Vector3(outer * 2.0, 2.6, 1.25)],
		[Vector3(0, -1.30, outer), Vector3(outer * 2.0, 2.6, 1.25)],
		[Vector3(-outer, -1.30, 0), Vector3(1.25, 2.6, outer * 2.0)],
		[Vector3(outer, -1.30, 0), Vector3(1.25, 2.6, outer * 2.0)]
	]
	for spec in wall_specs:
		var wall := MeshInstance3D.new()
		var wall_mesh := BoxMesh.new()
		wall_mesh.size = spec[1]
		wall.mesh = wall_mesh
		wall.position = spec[0]
		wall.material_override = cliff_material
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(wall)


func _create_ocean_ring(inner_size: float, outer_size: float, water_material: Material) -> void:
	# Вода только СНАРУЖИ острова, чтобы она никогда не проступала через шахту.
	var span := outer_size - inner_size
	var water_y := -3.4
	var specs: Array = [
		[Vector3(0, water_y, -(outer_size + inner_size) * 0.5), Vector2(outer_size * 2.0, span)],
		[Vector3(0, water_y, (outer_size + inner_size) * 0.5), Vector2(outer_size * 2.0, span)],
		[Vector3(-(outer_size + inner_size) * 0.5, water_y, 0), Vector2(span, inner_size * 2.0)],
		[Vector3((outer_size + inner_size) * 0.5, water_y, 0), Vector2(span, inner_size * 2.0)]
	]
	for spec in specs:
		var ocean := MeshInstance3D.new()
		var ocean_mesh := PlaneMesh.new()
		ocean_mesh.size = spec[1]
		ocean.mesh = ocean_mesh
		ocean.material_override = water_material
		ocean.position = spec[0]
		ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(ocean)


func _spawn_hill(position_3d: Vector3, size_value: Vector3, color: Color) -> void:
	var hill := MeshInstance3D.new()
	var hill_mesh := SphereMesh.new()
	hill_mesh.radial_segments = 9
	hill_mesh.rings = 5
	hill_mesh.radius = 1.0
	hill_mesh.height = 1.9
	hill.mesh = hill_mesh
	hill.position = position_3d
	hill.scale = size_value
	hill.material_override = _material(color, 1.0)
	hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(hill)


func _spawn_stylized_tree(position_3d: Vector3, scale_value: float, variant: int) -> void:
	var tree := Node3D.new()
	tree.position = position_3d
	tree.rotation.y = rng.randf_range(0.0, TAU)
	tree.scale = Vector3.ONE * scale_value
	world_root.add_child(tree)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 1.55
	trunk.mesh = trunk_mesh
	trunk.position.y = 0.77
	trunk.material_override = _material(Color("#86512f"), 1.0)
	tree.add_child(trunk)
	var greens: Array[Color] = [Color("#4d8d3e"), Color("#65a845"), Color("#3c793b"), Color("#79b64b")]
	var main_green: Color = greens[variant % greens.size()]
	if variant % 3 == 0:
		for layer in range(3):
			var crown := MeshInstance3D.new()
			var crown_mesh := CylinderMesh.new()
			crown_mesh.top_radius = 0.0
			crown_mesh.bottom_radius = 0.82 - float(layer) * 0.12
			crown_mesh.height = 1.35
			crown.mesh = crown_mesh
			crown.position = Vector3(0, 1.55 + float(layer) * 0.62, 0)
			crown.material_override = _material(main_green.lightened(float(layer) * 0.06), 0.96)
			tree.add_child(crown)
	else:
		for leaf_index in range(4):
			var crown := MeshInstance3D.new()
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 0.76 if leaf_index == 0 else 0.58
			crown_mesh.height = crown_mesh.radius * 1.55
			crown_mesh.radial_segments = 7
			crown_mesh.rings = 4
			crown.mesh = crown_mesh
			var angle := TAU * float(leaf_index) / 3.0
			crown.position = Vector3(cos(angle) * 0.30, 2.0 + (0.22 if leaf_index > 0 else 0.0), sin(angle) * 0.30)
			crown.material_override = _material(main_green.lightened(0.04 * float(leaf_index)), 0.98)
			tree.add_child(crown)


func _spawn_stylized_rock(position_3d: Vector3, scale_value: float) -> void:
	var rock := MeshInstance3D.new()
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.60
	rock_mesh.height = 0.82
	rock_mesh.radial_segments = 6
	rock_mesh.rings = 3
	rock.mesh = rock_mesh
	rock.position = position_3d + Vector3(0, 0.24 * scale_value, 0)
	rock.scale = Vector3(1.25, 0.75, 1.0) * scale_value
	rock.material_override = _material(Color("#8c948d"), 1.0)
	world_root.add_child(rock)


func _spawn_stylized_flower(position_3d: Vector3, variant: int) -> void:
	var flower := Node3D.new()
	flower.position = position_3d
	flower.scale = Vector3.ONE * rng.randf_range(0.55, 0.85)
	world_root.add_child(flower)
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.025
	stem_mesh.bottom_radius = 0.035
	stem_mesh.height = 0.34
	stem.mesh = stem_mesh
	stem.position.y = 0.17
	stem.material_override = _material(Color("#477b36"), 1.0)
	flower.add_child(stem)
	var colors: Array[Color] = [Color("#f6d45d"), Color("#f17d61"), Color("#df8fd0"), Color("#f1ece0")]
	for petal in range(5):
		var node := MeshInstance3D.new()
		var mesh_petal := SphereMesh.new()
		mesh_petal.radius = 0.105
		mesh_petal.height = 0.11
		mesh_petal.radial_segments = 6
		mesh_petal.rings = 3
		node.mesh = mesh_petal
		var angle := TAU * float(petal) / 5.0
		node.position = Vector3(cos(angle) * 0.11, 0.38, sin(angle) * 0.11)
		node.material_override = _material(colors[variant % colors.size()], 0.85)
		flower.add_child(node)


func _spawn_voxel_tree(position_value: Vector3, scale_value: float, variant: int) -> void:
	var root := Node3D.new()
	root.name = "VoxelTree"
	root.position = position_value
	root.rotation.y = rng.randf_range(0.0, TAU)
	root.scale = Vector3.ONE * scale_value
	world_root.add_child(root)

	var trunk := _material(Color("#75502f"), 0.98)
	var trunk_light := _material(Color("#98683c"), 0.96)
	var palettes: Array[Array] = [
		[Color("#357944"), Color("#478e4d"), Color("#5aa054")],
		[Color("#2f6e43"), Color("#3f8550"), Color("#569b60")],
		[Color("#a75f36"), Color("#c27b3e"), Color("#d49a4b")]
	]
	var colors: Array = palettes[variant % palettes.size()]
	var leaf_a := _material(colors[0], 0.98)
	var leaf_b := _material(colors[1], 0.98)
	var leaf_c := _material(colors[2], 0.98)

	_capybara_box(root, "TreeTrunk", Vector3(0.58, 2.25, 0.58), Vector3(0.0, 1.12, 0.0), trunk)
	_capybara_box(root, "TreeBark", Vector3(0.12, 1.2, 0.60), Vector3(0.0, 1.1, 0.31), trunk_light)
	_capybara_box(root, "CanopyLower", Vector3(2.15, 1.18, 2.15), Vector3(0.0, 2.15, 0.0), leaf_a)
	_capybara_box(root, "CanopyMiddle", Vector3(1.72, 1.08, 1.72), Vector3(0.0, 2.92, 0.0), leaf_b)
	_capybara_box(root, "CanopyTop", Vector3(1.08, 0.90, 1.08), Vector3(0.0, 3.70, 0.0), leaf_c)
	_capybara_box(root, "CanopySide", Vector3(0.86, 0.82, 0.86), Vector3(0.88, 2.18, 0.10), leaf_b)
	_capybara_box(root, "CanopySide", Vector3(0.86, 0.82, 0.86), Vector3(-0.88, 2.18, -0.10), leaf_c)
	_capybara_box(root, "CanopySide", Vector3(0.86, 0.82, 0.86), Vector3(0.08, 2.18, 0.88), leaf_c)
	_capybara_box(root, "CanopySide", Vector3(0.86, 0.82, 0.86), Vector3(-0.08, 2.18, -0.88), leaf_b)


func _spawn_voxel_bush(position_value: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.name = "VoxelBush"
	root.position = position_value
	root.scale = Vector3.ONE * scale_value
	world_root.add_child(root)
	var dark := _material(Color("#35783c"), 1.0)
	var mid := _material(Color("#4c9448"), 1.0)
	var light := _material(Color("#67a853"), 1.0)
	_capybara_box(root, "BushCore", Vector3(0.95, 0.72, 0.95), Vector3(0.0, 0.38, 0.0), dark)
	_capybara_box(root, "BushLeaf", Vector3(0.82, 0.68, 0.82), Vector3(0.40, 0.55, 0.10), mid)
	_capybara_box(root, "BushLeaf", Vector3(0.75, 0.62, 0.75), Vector3(-0.38, 0.48, -0.15), light)


func _spawn_voxel_rock(position_value: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.name = "VoxelRock"
	root.position = position_value
	root.rotation.y = rng.randf_range(0.0, TAU)
	root.scale = Vector3.ONE * scale_value
	world_root.add_child(root)
	var rock_a := _material(Color("#777d7e"), 0.98)
	var rock_b := _material(Color("#929898"), 0.98)
	var rock_c := _material(Color("#626a6d"), 0.98)
	_capybara_box(root, "RockBase", Vector3(1.15, 0.66, 1.0), Vector3(0.0, 0.33, 0.0), rock_a)
	_capybara_box(root, "RockTop", Vector3(0.72, 0.58, 0.70), Vector3(0.12, 0.88, 0.05), rock_b)
	_capybara_box(root, "RockSide", Vector3(0.42, 0.40, 0.48), Vector3(-0.55, 0.55, 0.10), rock_c)


func _spawn_voxel_flower(position_value: Vector3, variant: int) -> void:
	var root := Node3D.new()
	root.name = "VoxelFlower"
	root.position = position_value
	root.rotation.y = rng.randf_range(0.0, TAU)
	root.scale = Vector3.ONE * rng.randf_range(0.65, 1.0)
	world_root.add_child(root)
	var stem := _material(Color("#3e7f39"), 1.0)
	var petals: Array[Color] = [Color("#f2c54b"), Color("#e56c58"), Color("#b78ad9"), Color("#e8e2d2")]
	var petal_mat := _material(petals[variant % petals.size()], 0.95)
	var center := _material(Color("#f7e28a"), 0.9)
	_capybara_box(root, "FlowerStem", Vector3(0.10, 0.42, 0.10), Vector3(0.0, 0.21, 0.0), stem)
	_capybara_box(root, "FlowerPetals", Vector3(0.34, 0.13, 0.34), Vector3(0.0, 0.48, 0.0), petal_mat)
	_capybara_box(root, "FlowerCenter", Vector3(0.13, 0.15, 0.13), Vector3(0.0, 0.55, 0.0), center)


func _create_island_environment() -> void:
	# Непрерывный мир с открытым квадратным проёмом под шахту.
	var grass := _make_grass_material()
	var half_pit := float(GRID_SIZE) * CELL_SIZE * 0.5 + 0.16
	var world_half := 350.0
	var outer_span := world_half - half_pit
	var ground_specs: Array[Dictionary] = [
		{"size": Vector2(outer_span, world_half * 2.0), "position": Vector3(-(half_pit + outer_span * 0.5), -0.055, 0.0)},
		{"size": Vector2(outer_span, world_half * 2.0), "position": Vector3(half_pit + outer_span * 0.5, -0.055, 0.0)},
		{"size": Vector2(half_pit * 2.0, outer_span), "position": Vector3(0.0, -0.055, -(half_pit + outer_span * 0.5))},
		{"size": Vector2(half_pit * 2.0, outer_span), "position": Vector3(0.0, -0.055, half_pit + outer_span * 0.5)}
	]
	for spec in ground_specs:
		var ground := MeshInstance3D.new()
		ground.name = "OpenWorldGround"
		var ground_mesh := PlaneMesh.new()
		ground_mesh.size = spec["size"]
		ground.mesh = ground_mesh
		ground.material_override = grass
		ground.position = spec["position"]
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(ground)

	# Первый пояс деревьев и кустов обрамляет шахту, не перекрывая её вход.
	for i in range(22):
		var angle := TAU * float(i) / 22.0 + rng.randf_range(-0.10, 0.10)
		var radius := rng.randf_range(10.8, 18.5)
		var pos := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		_spawn_voxel_tree(pos, rng.randf_range(0.88, 1.18), i % 3)
		if i % 2 == 0:
			_spawn_voxel_bush(pos + Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(-2.0, 2.0)), rng.randf_range(0.62, 0.88))

	# Второй пояс леса продолжает ландшафт далеко за пределы кадра.
	for i in range(38):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(22.0, 58.0)
		var pos := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		_spawn_voxel_tree(pos, rng.randf_range(1.0, 1.55), i % 3)
		if i % 3 == 0:
			_spawn_voxel_bush(pos + Vector3(rng.randf_range(-2.5, 2.5), 0.0, rng.randf_range(-2.5, 2.5)), rng.randf_range(0.75, 1.10))

	for i in range(24):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(9.0, 27.0)
		_spawn_voxel_rock(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius), rng.randf_range(0.55, 0.95))

	# Пиксельные цветы и высокие пучки травы заполняют промежутки.
	for i in range(46):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(9.0, 34.0)
		_spawn_voxel_flower(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius), i % 4)

	# Низкие холмы на горизонте дают ощущение большого пространства.
	for i in range(24):
		var angle := TAU * float(i) / 24.0 + rng.randf_range(-0.08, 0.08)
		var radius := rng.randf_range(76.0, 120.0)
		var height := rng.randf_range(6.0, 10.0)
		var hill_palette: Array[Color] = [Color("#496f43"), Color("#5b8050"), Color("#6b8f5c")]
		var hill_color: Color = hill_palette[rng.randi_range(0, hill_palette.size() - 1)]
		_spawn_hill(Vector3(cos(angle) * radius, -2.0, sin(angle) * radius), Vector3(rng.randf_range(12.0, 20.0), height, rng.randf_range(13.0, 22.0)), hill_color)

	# Маленький деревянный лагерь геологов в стороне от рабочего поля.
	var camp := Node3D.new()
	camp.name = "ProspectorCamp"
	camp.position = Vector3(-25.0, 0.0, 18.0)
	world_root.add_child(camp)
	var wood := _material(Color("#805331"), 0.98)
	var canvas := _material(Color("#d0b47d"), 1.0)
	var canvas_shadow := _material(Color("#a58a5d"), 1.0)
	var crate_mat := _material(Color("#94643a"), 0.96)
	_capybara_box(camp, "TentFloor", Vector3(3.2, 0.12, 2.8), Vector3(0.0, 0.08, 0.0), wood)
	var roof_left := _capybara_box(camp, "TentRoof", Vector3(1.9, 0.14, 2.8), Vector3(-0.48, 1.05, 0.0), canvas)
	roof_left.rotation.z = 0.62
	var roof_right := _capybara_box(camp, "TentRoof", Vector3(1.9, 0.14, 2.8), Vector3(0.48, 1.05, 0.0), canvas_shadow)
	roof_right.rotation.z = -0.62
	_capybara_box(camp, "TentBack", Vector3(0.12, 1.30, 2.6), Vector3(-1.10, 0.65, 0.0), canvas_shadow)
	_capybara_box(camp, "SupplyCrate", Vector3(0.9, 0.8, 0.9), Vector3(2.1, 0.4, 0.6), crate_mat)
	_capybara_box(camp, "SupplyCrateTop", Vector3(0.94, 0.12, 0.94), Vector3(2.1, 0.84, 0.6), wood)
	_capybara_box(camp, "FireWood", Vector3(0.95, 0.16, 0.22), Vector3(-3.0, 0.10, 0.0), wood)
	_capybara_box(camp, "FireWood", Vector3(0.95, 0.16, 0.22), Vector3(-3.0, 0.18, 0.0), wood)
	_capybara_box(camp, "CampFlame", Vector3(0.42, 0.62, 0.42), Vector3(-3.0, 0.48, 0.0), _material(Color("#f08a36"), 0.65, 0.0))
	var camp_light := OmniLight3D.new()
	camp_light.name = "CampfireGlow"
	camp_light.position = Vector3(-28.0, 1.0, 18.0)
	camp_light.light_color = Color("#ffab55")
	camp_light.light_energy = 0.35
	camp_light.omni_range = 7.0
	world_root.add_child(camp_light)

func _create_world_map() -> void:
	map_root = Node3D.new()
	map_root.name = "WorldMap"
	add_child(map_root)
	var ground_visual := MeshInstance3D.new()
	ground_visual.name = "WorldMapGroundVisual"
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(5000.0, 5000.0)
	ground_visual.mesh = ground_mesh
	ground_visual.material_override = _material(Color("#709b57"), 0.98)
	ground_visual.position.y = -0.30
	ground_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map_root.add_child(ground_visual)
	var ground_body := StaticBody3D.new()
	ground_body.name = "WorldMapGroundBody"
	ground_body.set_meta("world_map_ground", true)
	ground_body.collision_layer = 1
	ground_body.collision_mask = 0
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(5000.0, 0.20, 5000.0)
	ground_shape.shape = ground_box
	ground_body.position.y = -0.16
	ground_body.add_child(ground_shape)
	map_root.add_child(ground_body)
	_create_world_map_decoration()


func _create_world_map_decoration() -> void:
	var deco_rng := RandomNumberGenerator.new()
	deco_rng.seed = 6122026
	var grass_colors: Array[Color] = [
		Color("#5a8350"), Color("#668d55"), Color("#77945d"),
		Color("#4f784d"), Color("#829d68")
	]
	var leaf_colors: Array[Color] = [
		Color("#497a43"), Color("#3e7045"), Color("#5c8e4c"),
		Color("#6d9652"), Color("#426f55")
	]
	var rock_colors: Array[Color] = [
		Color("#65706a"), Color("#7d8177"), Color("#8b877c"),
		Color("#5c665f")
	]
	var trunk_material := _material(Color("#64462e"), 0.98)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color("#4f9fbd", 0.78)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.24
	water_material.metallic = 0.08
	water_material.emission_enabled = true
	water_material.emission = Color("#2b6d86")
	water_material.emission_energy_multiplier = 0.20

	# Distant hills form soft natural landmarks across the otherwise open map.
	for hill_index in range(34):
		var position := _random_world_decoration_position(deco_rng, 260.0)
		var hill := MeshInstance3D.new()
		hill.name = "WorldMapHill_%02d" % hill_index
		var hill_mesh := SphereMesh.new()
		hill_mesh.radial_segments = 8
		hill_mesh.rings = 4
		hill.mesh = hill_mesh
		var width := deco_rng.randf_range(30.0, 88.0)
		var height := deco_rng.randf_range(7.0, 23.0)
		hill.scale = Vector3(width, height, deco_rng.randf_range(28.0, 78.0))
		hill.position = Vector3(position.x, -0.30 + height * 0.32, position.y)
		hill.material_override = _material(grass_colors[deco_rng.randi_range(0, grass_colors.size() - 1)], 0.98)
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		map_root.add_child(hill)

	# Small lakes break up the green expanses; they are decorative, not dig targets.
	for lake_index in range(11):
		var position := _random_world_decoration_position(deco_rng, 230.0)
		var lake := MeshInstance3D.new()
		lake.name = "WorldMapLake_%02d" % lake_index
		var lake_mesh := PlaneMesh.new()
		lake_mesh.size = Vector2(deco_rng.randf_range(42.0, 95.0), deco_rng.randf_range(30.0, 72.0))
		lake.mesh = lake_mesh
		lake.position = Vector3(position.x, -0.265, position.y)
		lake.rotation.y = deco_rng.randf_range(0.0, TAU)
		lake.material_override = water_material
		lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		map_root.add_child(lake)

	# Pine-like low-poly tree clusters provide recognizable landmarks.
	for cluster_index in range(26):
		var cluster_position := _random_world_decoration_position(deco_rng, 245.0)
		var tree_count := deco_rng.randi_range(3, 5)
		for tree_index in range(tree_count):
			var tree_root := Node3D.new()
			tree_root.name = "WorldMapPine_%02d_%02d" % [cluster_index, tree_index]
			tree_root.position = Vector3(
				cluster_position.x + deco_rng.randf_range(-42.0, 42.0),
				-0.30,
				cluster_position.y + deco_rng.randf_range(-42.0, 42.0)
			)
			tree_root.rotation.y = deco_rng.randf_range(0.0, TAU)
			var tree_scale := deco_rng.randf_range(0.72, 1.48)
			tree_root.scale = Vector3.ONE * tree_scale
			var trunk := MeshInstance3D.new()
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.20
			trunk_mesh.bottom_radius = 0.34
			trunk_mesh.height = 2.6
			trunk_mesh.radial_segments = 6
			trunk.mesh = trunk_mesh
			trunk.material_override = trunk_material
			trunk.position.y = 1.2
			trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tree_root.add_child(trunk)
			var foliage_material := _material(leaf_colors[deco_rng.randi_range(0, leaf_colors.size() - 1)], 0.94)
			for layer in range(3):
				var foliage := MeshInstance3D.new()
				var foliage_mesh := CylinderMesh.new()
				foliage_mesh.top_radius = 0.05
				foliage_mesh.bottom_radius = 1.60 - float(layer) * 0.22
				foliage_mesh.height = 2.8 - float(layer) * 0.14
				foliage_mesh.radial_segments = 6
				foliage.mesh = foliage_mesh
				foliage.material_override = foliage_material
				foliage.position.y = 2.15 + float(layer) * 0.95
				foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tree_root.add_child(foliage)
			map_root.add_child(tree_root)

	# Scattered stone outcrops add silhouette variation and make navigation easier.
	for rock_index in range(32):
		var position := _random_world_decoration_position(deco_rng, 220.0)
		var rock := MeshInstance3D.new()
		rock.name = "WorldMapOutcrop_%02d" % rock_index
		var rock_mesh := SphereMesh.new()
		rock_mesh.radial_segments = 7
		rock_mesh.rings = 4
		rock.mesh = rock_mesh
		var scale_x := deco_rng.randf_range(8.0, 19.0)
		var scale_y := deco_rng.randf_range(4.0, 10.0)
		rock.scale = Vector3(scale_x, scale_y, deco_rng.randf_range(7.0, 17.0))
		rock.position = Vector3(position.x, -0.30 + scale_y * 0.25, position.y)
		rock.rotation.y = deco_rng.randf_range(0.0, TAU)
		rock.material_override = _material(rock_colors[deco_rng.randi_range(0, rock_colors.size() - 1)], 0.98)
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		map_root.add_child(rock)


func _random_world_decoration_position(deco_rng: RandomNumberGenerator, keepout: float) -> Vector2:
	for attempt in range(80):
		var candidate := Vector2(deco_rng.randf_range(-2200.0, 2200.0), deco_rng.randf_range(-2200.0, 2200.0))
		var blocked := false
		for site_value in state.get("mine_sites", []):
			if not site_value is Dictionary:
				continue
			var site: Dictionary = site_value
			var existing := Vector2(float(site.get("x", 0.0)), float(site.get("z", 0.0)))
			if candidate.distance_to(existing) < keepout:
				blocked = true
				break
		if not blocked:
			return candidate
	return Vector2(deco_rng.randf_range(600.0, 1800.0), deco_rng.randf_range(-1800.0, 1800.0))


func _site_economy_rates(site: Dictionary) -> Dictionary:
	var levels: Dictionary = site.get("site_buildings", {})
	var geology := _mine_geology_data(str(site.get("geology", "balanced")))
	var depth := float(maxi(0, int(site.get("max_depth", 0))))
	var richness := clampf(float(site.get("richness", 1.0)), 0.75, 1.5)
	var refinery_level := int(levels.get("refinery", 0))
	var shared_coin_mult := (1.0 + 0.5 * float(state.get("rebirths", 0))) * _relic_bonus("coin")
	shared_coin_mult *= 1.0 + 0.15 * float(_skill_level("geo"))
	shared_coin_mult *= 1.0 + 0.10 * float(_skill_level("luck"))
	shared_coin_mult *= 1.0 + 0.12 * float(_skill_level("rich"))
	shared_coin_mult *= 1.0 + 0.08 * float(_base_level("warehouse"))
	if _is_fever():
		shared_coin_mult *= 3.0
	var incident_id := str(site.get("incident_id", ""))
	var incident_ore_mult := 0.62 if incident_id == "flood" else 1.0
	var ore_rate := float(levels.get("extractor", 0)) * (2.0 + depth * 0.035) * richness * float(geology.get("ore_mult", 1.0)) * incident_ore_mult
	var smelt_rate := float(levels.get("smelter", 0)) * (1.6 + depth * 0.020)
	var sell_rate := float(levels.get("trade_route", 0)) * (1.4 + depth * 0.014)
	var capacity := 80 + int(levels.get("warehouse", 0)) * 180
	return {
		"ore_per_min": ore_rate,
		"smelt_per_min": smelt_rate,
		"sell_per_min": sell_rate,
		"capacity": capacity,
		"price": (6.0 + depth * 0.09) * richness * float(geology.get("coin_mult", 1.0)) * (1.0 + 0.07 * float(refinery_level)) * shared_coin_mult
	}


func _trade_network_bonus() -> float:
	var linked_sites := 0
	for site_value in state.get("mine_sites", []):
		if not site_value is Dictionary:
			continue
		var levels: Dictionary = (site_value as Dictionary).get("site_buildings", {})
		if int(levels.get("trade_route", 0)) > 0:
			linked_sites += 1
	return 1.0 + minf(0.70, float(maxi(0, linked_sites - 1)) * 0.08)


func _tick_site_economy(site: Dictionary, elapsed: float) -> int:
	if elapsed <= 0.0:
		return 0
	var rates := _site_economy_rates(site)
	var capacity := float(rates["capacity"])
	var ore_stock := clampf(float(site.get("ore_stock", 0.0)), 0.0, capacity)
	var ingot_stock := clampf(float(site.get("ingot_stock", 0.0)), 0.0, capacity)
	ore_stock = minf(capacity, ore_stock + float(rates["ore_per_min"]) * elapsed / 60.0)
	var refined := minf(ore_stock, float(rates["smelt_per_min"]) * elapsed / 60.0)
	refined = minf(refined, maxf(0.0, capacity - ingot_stock))
	ore_stock -= refined
	ingot_stock += refined
	var sold := minf(ingot_stock, float(rates["sell_per_min"]) * elapsed / 60.0)
	ingot_stock -= sold
	var contract_completed := false
	contract_completed = _progress_site_contract_on_site(site, "smelt", refined) or contract_completed
	contract_completed = _progress_site_contract_on_site(site, "sell", sold) or contract_completed
	var market_value := float(rates["price"]) * _trade_network_bonus()
	var boost_time := maxf(0.0, float(site.get("market_boost_time_left", 0.0)))
	if boost_time > 0.0:
		var boosted_seconds := minf(elapsed, boost_time)
		var boost_mult := clampf(float(site.get("market_boost_mult", 1.0)), 1.0, 2.5)
		var boosted_fraction := boosted_seconds / elapsed
		market_value *= lerpf(1.0, boost_mult, boosted_fraction)
	var remainder := clampf(float(site.get("economy_coin_remainder", 0.0)), 0.0, 0.999999)
	var raw_coins := sold * market_value + remainder
	var earned := maxi(0, int(floor(raw_coins)))
	site["economy_coin_remainder"] = raw_coins - float(earned)
	site["ore_stock"] = ore_stock
	site["ingot_stock"] = ingot_stock
	site["economy_total_coins"] = maxi(0, int(site.get("economy_total_coins", 0))) + earned
	if contract_completed and str(site.get("id", "")) == str(state.get("active_mine_id", "")):
		_notify_site_contract_completed(site)
	elif str(site.get("id", "")) == str(state.get("active_mine_id", "")):
		_refresh_site_contract_ui()
	return earned


func _update_mine_economy(delta: float) -> void:
	economy_tick_timer += delta
	if economy_tick_timer < 1.0:
		return
	var elapsed := minf(economy_tick_timer, 4.0)
	economy_tick_timer = maxf(0.0, economy_tick_timer - elapsed)
	var sites: Array = state.get("mine_sites", [])
	var earned_total := 0
	var now := Time.get_unix_time_from_system()
	for index in range(sites.size()):
		if not sites[index] is Dictionary:
			continue
		var site: Dictionary = sites[index]
		earned_total += _tick_site_economy(site, elapsed)
		site["economy_last_unix"] = now
		sites[index] = site
	state["mine_sites"] = sites
	if earned_total > 0:
		state["coins"] = int(state.get("coins", 0)) + earned_total
		if status_timer <= 0.0 and earned_total >= 25:
			status_label.text = "🚚 Торговая сеть принесла %s монет." % _format_number(earned_total)
			status_timer = 1.6


func _apply_offline_site_economy() -> void:
	var sites: Array = state.get("mine_sites", [])
	var now := Time.get_unix_time_from_system()
	var earned_total := 0
	for index in range(sites.size()):
		if not sites[index] is Dictionary:
			continue
		var site: Dictionary = sites[index]
		var last_tick := float(site.get("economy_last_unix", now))
		var elapsed := clampf(now - last_tick, 0.0, 4.0 * 60.0 * 60.0)
		if not str(site.get("incident_id", "")).is_empty():
			site["incident_time_left"] = maxf(0.0, float(site.get("incident_time_left", 0.0)) - elapsed)
			if float(site["incident_time_left"]) <= 0.0:
				_clear_site_incident_data(site)
				site["incident_cooldown"] = rng.randf_range(115.0, 175.0)
		else:
			site["incident_cooldown"] = maxf(0.0, float(site.get("incident_cooldown", 130.0)) - elapsed)
		if elapsed > 1.0:
			earned_total += _tick_site_economy(site, elapsed)
		site["economy_last_unix"] = now
		site["market_boost_time_left"] = maxf(0.0, float(site.get("market_boost_time_left", 0.0)) - elapsed)
		site["gem_boost_time_left"] = maxf(0.0, float(site.get("gem_boost_time_left", 0.0)) - elapsed)
		site["event_enemy_boost_time_left"] = maxf(0.0, float(site.get("event_enemy_boost_time_left", 0.0)) - elapsed)
		if not str(site.get("active_event_id", "")).is_empty():
			site["event_time_left"] = maxf(0.0, float(site.get("event_time_left", 0.0)) - elapsed)
			if float(site["event_time_left"]) <= 0.0:
				site["active_event_id"] = ""
				site["event_cooldown"] = 95.0
		else:
			site["event_cooldown"] = maxf(0.0, float(site.get("event_cooldown", 90.0)) - elapsed)
		sites[index] = site
	state["mine_sites"] = sites
	if earned_total > 0:
		state["coins"] = int(state.get("coins", 0)) + earned_total
	state["offline_economy_reward"] = earned_total
	state["global_max_depth"] = maxi(int(state.get("global_max_depth", 0)), int(state.get("max_depth", 0)))


func _add_site_ore_from_block(block_hp: float, depth: int) -> float:
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return 0.0
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	var rates := _site_economy_rates(site)
	var extractor_level := int((site.get("site_buildings", {}) as Dictionary).get("extractor", 0))
	var geology := _mine_geology_data(str(site.get("geology", "balanced")))
	var richness := clampf(float(site.get("richness", 1.0)), 0.75, 1.5)
	var gained := (0.35 + block_hp * 0.008 + float(depth) * 0.006) * richness
	gained *= (1.0 + 0.15 * float(extractor_level)) * float(geology.get("ore_mult", 1.0))
	var capacity := float(rates["capacity"])
	var old_stock := clampf(float(site.get("ore_stock", 0.0)), 0.0, capacity)
	var stored := minf(gained, maxf(0.0, capacity - old_stock))
	site["ore_stock"] = old_stock + stored
	sites[index] = site
	state["mine_sites"] = sites
	return stored


func _sell_site_ingots(manual: bool = false) -> int:
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return 0
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	var amount := maxf(0.0, float(site.get("ingot_stock", 0.0)))
	if amount < 0.01:
		return 0
	var rates := _site_economy_rates(site)
	var multiplier := _trade_network_bonus()
	if float(site.get("market_boost_time_left", 0.0)) > 0.0:
		multiplier *= clampf(float(site.get("market_boost_mult", 1.0)), 1.0, 2.5)
	if manual:
		multiplier *= 1.12
	var raw := amount * float(rates["price"]) * multiplier + float(site.get("economy_coin_remainder", 0.0))
	var earned := maxi(1, int(floor(raw)))
	site["ingot_stock"] = 0.0
	site["economy_coin_remainder"] = raw - float(earned)
	site["economy_total_coins"] = maxi(0, int(site.get("economy_total_coins", 0))) + earned
	var contract_completed := _progress_site_contract_on_site(site, "sell", amount) if manual else false
	sites[index] = site
	state["mine_sites"] = sites
	state["coins"] = int(state.get("coins", 0)) + earned
	if contract_completed:
		_notify_site_contract_completed(site)
	if manual:
		_play_sfx("economy_trade")
		_spawn_floater(player.position + Vector3(0.0, 2.4, 0.0), "+%s 💰" % _format_number(earned), Color("#ffe08a"))
		_trigger_camera_shake(0.045, 0.16)
		status_label.text = "Торговый маршрут продал слитки за %s монет." % _format_number(earned)
		status_timer = 2.4
	_refresh_ui()
	_save_game()
	return earned


func _site_event_spec(geology_id: String) -> Dictionary:
	return (GEOLOGY_EVENTS.get(geology_id, GEOLOGY_EVENTS["balanced"]) as Dictionary).duplicate(true)


func _trigger_geology_event(site_id: String = "") -> bool:
	var target_id := site_id if not site_id.is_empty() else str(state.get("active_mine_id", "mine_1"))
	var index := _find_mine_site_index(target_id)
	if index < 0:
		return false
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	if not str(site.get("active_event_id", "")).is_empty():
		return false
	var geology_id := str(site.get("geology", "balanced"))
	var spec := _site_event_spec(geology_id)
	var depth := maxi(0, int(site.get("max_depth", 0)))
	var coins := 400 + depth * 22
	var gems := 0
	var blueprints := 0
	match geology_id:
		"gold":
			coins = 700 + depth * 34
		"crystal":
			coins = 220 + depth * 12
			gems = 2 + int(depth / 120)
		"ancient":
			coins = 600 + depth * 27
			gems = 1
			blueprints = 1
		"abyss":
			coins = 950 + depth * 40
			gems = 2 + int(depth / 100)
	site["active_event_id"] = str(spec["id"])
	site["event_time_left"] = 90.0
	site["event_reward_coins"] = coins
	site["event_reward_gems"] = gems
	site["event_reward_blueprints"] = blueprints
	sites[index] = site
	state["mine_sites"] = sites
	if target_id == str(state.get("active_mine_id", "mine_1")):
		status_label.text = "%s %s! Событие продлится 90 секунд." % [str(spec["icon"]), str(spec["title"])]
		status_timer = 3.5
		_play_sfx("event_sting")
		_trigger_camera_shake(0.055, 0.30)
		_spawn_floater(player.position + Vector3(0.0, 2.8, 0.0), str(spec["title"]), Color("#ffe08a"))
	_refresh_mine_event_ui()
	_save_game()
	return true


func _update_mine_events(delta: float) -> void:
	mine_event_tick_timer += delta
	if mine_event_tick_timer < 0.5:
		return
	var elapsed := minf(mine_event_tick_timer, 2.0)
	mine_event_tick_timer = maxf(0.0, mine_event_tick_timer - elapsed)
	var sites: Array = state.get("mine_sites", [])
	var active_changed := false
	for index in range(sites.size()):
		if not sites[index] is Dictionary:
			continue
		var site: Dictionary = sites[index]
		var event_id := str(site.get("active_event_id", ""))
		if not event_id.is_empty():
			var time_left := maxf(0.0, float(site.get("event_time_left", 0.0)) - elapsed)
			site["event_time_left"] = time_left
			if time_left <= 0.0:
				site["active_event_id"] = ""
				site["event_cooldown"] = rng.randf_range(95.0, 145.0)
				if str(site.get("id", "")) == str(state.get("active_mine_id", "")):
					active_changed = true
		else:
			site["event_cooldown"] = maxf(0.0, float(site.get("event_cooldown", 90.0)) - elapsed)
			if float(site["event_cooldown"]) <= 0.0 and int(site.get("max_depth", 0)) >= 12:
				var geology_id := str(site.get("geology", "balanced"))
				var spec := _site_event_spec(geology_id)
				var depth := int(site.get("max_depth", 0))
				var coins := 400 + depth * 22
				var gems := 0
				var blueprints := 0
				match geology_id:
					"gold":
						coins = 700 + depth * 34
					"crystal":
						coins = 220 + depth * 12
						gems = 2 + int(depth / 120)
					"ancient":
						coins = 600 + depth * 27
						gems = 1
						blueprints = 1
					"abyss":
						coins = 950 + depth * 40
						gems = 2 + int(depth / 100)
				site["active_event_id"] = str(spec["id"])
				site["event_time_left"] = 90.0
				site["event_reward_coins"] = coins
				site["event_reward_gems"] = gems
				site["event_reward_blueprints"] = blueprints
				if str(site.get("id", "")) == str(state.get("active_mine_id", "")):
					active_changed = true
		site["market_boost_time_left"] = maxf(0.0, float(site.get("market_boost_time_left", 0.0)) - elapsed)
		site["gem_boost_time_left"] = maxf(0.0, float(site.get("gem_boost_time_left", 0.0)) - elapsed)
		site["event_enemy_boost_time_left"] = maxf(0.0, float(site.get("event_enemy_boost_time_left", 0.0)) - elapsed)
		sites[index] = site
	state["mine_sites"] = sites
	if active_changed:
		_refresh_mine_event_ui()
		_save_game()


func _claim_current_mine_event() -> void:
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	var event_id := str(site.get("active_event_id", ""))
	if event_id.is_empty() or float(site.get("event_time_left", 0.0)) <= 0.0:
		return
	var coins := maxi(0, int(site.get("event_reward_coins", 0)))
	var gems := maxi(0, int(site.get("event_reward_gems", 0)))
	var blueprints := maxi(0, int(site.get("event_reward_blueprints", 0)))
	site["active_event_id"] = ""
	site["event_time_left"] = 0.0
	site["event_cooldown"] = rng.randf_range(95.0, 145.0)
	match event_id:
		"caravan":
			site["market_boost_time_left"] = 24.0
			site["market_boost_mult"] = 1.25
		"gold_rush":
			site["market_boost_time_left"] = 38.0
			site["market_boost_mult"] = 1.75
		"crystal_resonance":
			site["gem_boost_time_left"] = 35.0
		"rift_surge":
			site["market_boost_time_left"] = 28.0
			site["market_boost_mult"] = 1.45
			site["event_enemy_boost_time_left"] = 25.0
	sites[index] = site
	state["mine_sites"] = sites
	state["coins"] = int(state.get("coins", 0)) + coins
	state["gems"] = int(state.get("gems", 0)) + gems
	state["forge_blueprints"] = int(state.get("forge_blueprints", 0)) + blueprints
	var spec := _site_event_spec(str(site.get("geology", "balanced")))
	status_label.text = "%s %s: +%s монет, +%d 💎, +%d 📜" % [
		str(spec["icon"]), str(spec["title"]), _format_number(coins), gems, blueprints
	]
	status_timer = 4.0
	_play_sfx("event_sting")
	_trigger_camera_shake(0.08, 0.24)
	_spawn_coin_pickup_burst(player.position + Vector3(0.0, 1.0, 0.0), false, 3)
	_refresh_mine_event_ui()
	_refresh_ui()
	_save_game()


func _refresh_mine_event_ui() -> void:
	if event_panel == null:
		return
	var site := _get_active_mine()
	var event_id := str(site.get("active_event_id", ""))
	if event_id.is_empty() or float(site.get("event_time_left", 0.0)) <= 0.0:
		event_panel.visible = false
		return
	var spec := _site_event_spec(str(site.get("geology", "balanced")))
	event_panel.visible = true
	event_title_label.text = "%s %s" % [str(spec["icon"]), str(spec["title"])]
	event_detail_label.text = "%s\nНаграда: %s 💰 · %d 💎 · %d 📜 · %.0f сек." % [
		str(spec["description"]),
		_format_number(int(site.get("event_reward_coins", 0))),
		int(site.get("event_reward_gems", 0)),
		int(site.get("event_reward_blueprints", 0)),
		float(site.get("event_time_left", 0.0))
	]
	event_claim_button.text = "ЗАБРАТЬ НАГРАДУ"
	event_claim_button.disabled = false


func _site_incident_spec(incident_id: String) -> Dictionary:
	var specs := {
		"gold_vein": {"title": "Золотая жила", "description": "В породе обнаружен богатый золотой пласт. Пробури блоки, пока жила не истощилась.", "icon": "✨"},
		"cave_in": {"title": "Обвал штрека", "description": "Камни завалили проход. Работа замедлена: расчисти завал или дождись, пока он осыплется.", "icon": "🪨"},
		"flood": {"title": "Подземный паводок", "description": "Вода затопила нижние выработки. Экстрактор работает медленнее, пока насосы не откачают воду.", "icon": "💧"},
		"ancient_cache": {"title": "Древний тайник", "description": "За осыпавшейся стеной найден запечатанный тайник старых геологов. Забери содержимое, пока след не исчез.", "icon": "🏺"}
	}
	return (specs.get(incident_id, {}) as Dictionary).duplicate(true)


func _clear_site_incident_data(site: Dictionary) -> void:
	site["incident_id"] = ""
	site["incident_time_left"] = 0.0
	site["incident_progress"] = 0.0
	site["incident_target"] = 0.0
	site["incident_reward_coins"] = 0
	site["incident_reward_gems"] = 0
	site["incident_reward_blueprints"] = 0
	site["incident_clear_cost"] = 0


func _ensure_site_incident(site: Dictionary) -> void:
	var incident_id := str(site.get("incident_id", ""))
	var valid_ids := ["gold_vein", "cave_in", "flood", "ancient_cache"]
	if not incident_id.is_empty() and not valid_ids.has(incident_id):
		_clear_site_incident_data(site)
		incident_id = ""
	site["incident_id"] = incident_id
	site["incident_time_left"] = clampf(float(site.get("incident_time_left", 0.0)), 0.0, 120.0)
	site["incident_cooldown"] = clampf(float(site.get("incident_cooldown", 130.0)), 0.0, 3600.0)
	site["incident_progress"] = maxf(0.0, float(site.get("incident_progress", 0.0)))
	site["incident_target"] = clampf(float(site.get("incident_target", 0.0)), 0.0, 100.0)
	site["incident_reward_coins"] = maxi(0, int(site.get("incident_reward_coins", 0)))
	site["incident_reward_gems"] = clampi(int(site.get("incident_reward_gems", 0)), 0, 20)
	site["incident_reward_blueprints"] = clampi(int(site.get("incident_reward_blueprints", 0)), 0, 5)
	site["incident_clear_cost"] = maxi(0, int(site.get("incident_clear_cost", 0)))
	if incident_id.is_empty():
		_clear_site_incident_data(site)


func _setup_site_incident(site: Dictionary, incident_id: String) -> void:
	var depth := maxi(0, int(site.get("max_depth", 0)))
	_clear_site_incident_data(site)
	site["incident_id"] = incident_id
	match incident_id:
		"gold_vein":
			site["incident_time_left"] = 58.0
			site["incident_target"] = float(6 + mini(6, int(depth / 100)))
			site["incident_reward_coins"] = 1400 + depth * 95
			site["incident_reward_gems"] = 1 if depth >= 100 else 0
		"cave_in":
			site["incident_time_left"] = 48.0
			site["incident_clear_cost"] = 900 + depth * 36
		"flood":
			site["incident_time_left"] = 58.0
			site["incident_clear_cost"] = 750 + depth * 29
		"ancient_cache":
			site["incident_time_left"] = 68.0
			site["incident_reward_coins"] = 1900 + depth * 115
			site["incident_reward_gems"] = 1 + int(depth / 180)
			site["incident_reward_blueprints"] = 1 if depth >= 140 else 0
	site["incident_cooldown"] = 0.0


func _trigger_mine_incident(site_id: String = "", forced_id: String = "") -> bool:
	var target_id := site_id if not site_id.is_empty() else str(state.get("active_mine_id", "mine_1"))
	var index := _find_mine_site_index(target_id)
	if index < 0:
		return false
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	if not str(site.get("incident_id", "")).is_empty() or int(site.get("max_depth", 0)) < 20:
		return false
	var incident_id := forced_id
	var valid_ids := ["gold_vein", "cave_in", "flood", "ancient_cache"]
	if not valid_ids.has(incident_id):
		var roll := rng.randf()
		incident_id = "gold_vein" if roll < 0.34 else ("cave_in" if roll < 0.62 else ("flood" if roll < 0.84 else "ancient_cache"))
	_setup_site_incident(site, incident_id)
	sites[index] = site
	state["mine_sites"] = sites
	if target_id == str(state.get("active_mine_id", "")):
		var spec := _site_incident_spec(incident_id)
		status_label.text = "%s %s!" % [str(spec.get("icon", "⚠️")), str(spec.get("title", "Происшествие"))]
		status_timer = 3.0
		_play_sfx("event_sting")
		_trigger_camera_shake(0.05, 0.24)
		_refresh_mine_incident_ui()
	_save_game()
	return true


func _update_mine_incidents(delta: float) -> void:
	mine_incident_tick_timer += delta
	if mine_incident_tick_timer < 0.5:
		return
	var elapsed := minf(mine_incident_tick_timer, 2.0)
	mine_incident_tick_timer = maxf(0.0, mine_incident_tick_timer - elapsed)
	var sites: Array = state.get("mine_sites", [])
	var active_changed := false
	var active_started := false
	for index in range(sites.size()):
		if not sites[index] is Dictionary:
			continue
		var site: Dictionary = sites[index]
		var incident_id := str(site.get("incident_id", ""))
		if not incident_id.is_empty():
			site["incident_time_left"] = maxf(0.0, float(site.get("incident_time_left", 0.0)) - elapsed)
			if float(site["incident_time_left"]) <= 0.0:
				_clear_site_incident_data(site)
				site["incident_cooldown"] = rng.randf_range(115.0, 175.0)
				if str(site.get("id", "")) == str(state.get("active_mine_id", "")):
					active_changed = true
		else:
			site["incident_cooldown"] = maxf(0.0, float(site.get("incident_cooldown", 130.0)) - elapsed)
			if float(site["incident_cooldown"]) <= 0.0 and int(site.get("max_depth", 0)) >= 20:
				var roll := rng.randf()
				var next_id := "gold_vein" if roll < 0.34 else ("cave_in" if roll < 0.62 else ("flood" if roll < 0.84 else "ancient_cache"))
				_setup_site_incident(site, next_id)
				if str(site.get("id", "")) == str(state.get("active_mine_id", "")):
					active_changed = true
					active_started = true
		sites[index] = site
	state["mine_sites"] = sites
	if active_changed:
		if active_started:
			var active_site := _get_active_mine()
			var spec := _site_incident_spec(str(active_site.get("incident_id", "")))
			status_label.text = "%s %s!" % [str(spec.get("icon", "⚠️")), str(spec.get("title", "Происшествие"))]
			status_timer = 3.0
			_play_sfx("event_sting")
			_trigger_camera_shake(0.05, 0.24)
			_spawn_floater(player.position + Vector3(0.0, 2.3, 0.0), str(spec.get("title", "Происшествие")), Color("#ffe1a2"))
		_refresh_mine_incident_ui()
		_refresh_ui()
		_save_game()
	elif is_instance_valid(incident_panel) and incident_panel.visible:
		_refresh_mine_incident_ui()


func _progress_mine_incident_from_block() -> void:
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	if str(site.get("incident_id", "")) != "gold_vein":
		return
	var before := float(site.get("incident_progress", 0.0))
	var target := maxf(1.0, float(site.get("incident_target", 1.0)))
	var after := minf(target, before + 1.0)
	site["incident_progress"] = after
	sites[index] = site
	state["mine_sites"] = sites
	if before < target and after >= target:
		status_label.text = "✨ Золотая жила вскрыта! Забери добычу в панели происшествия."
		status_timer = 3.5
		_play_sfx("coin_combo")
		_spawn_floater(player.position + Vector3(0.0, 2.4, 0.0), "ЖИЛА ОБНАРУЖЕНА!", Color("#ffe08a"))
		_trigger_camera_shake(0.065, 0.2)
	_refresh_mine_incident_ui()


func _refresh_mine_incident_ui() -> void:
	if not is_instance_valid(incident_panel):
		return
	var site := _get_active_mine()
	var incident_id := str(site.get("incident_id", ""))
	if incident_id.is_empty():
		incident_panel.visible = false
		return
	var spec := _site_incident_spec(incident_id)
	incident_panel.visible = true
	incident_title_label.text = "%s %s" % [str(spec.get("icon", "⚠️")), str(spec.get("title", "Происшествие"))]
	var time_left := float(site.get("incident_time_left", 0.0))
	match incident_id:
		"gold_vein":
			incident_detail_label.text = "%s\nБлоки: %.0f / %.0f · Осталось %.0f сек.\nБлоки дают +75%% монет." % [
				str(spec.get("description", "")), float(site.get("incident_progress", 0.0)),
				float(site.get("incident_target", 0.0)), time_left
			]
			var ready := float(site.get("incident_progress", 0.0)) >= float(site.get("incident_target", 1.0))
			incident_action_button.text = "СОБРАТЬ ЖИЛУ" if ready else "ДОБЫЧА НЕ ЗАВЕРШЕНА"
			incident_action_button.disabled = not ready
		"cave_in":
			var cost := int(site.get("incident_clear_cost", 0))
			incident_detail_label.text = "%s\nРабочая скорость −28%% · Осталось %.0f сек.\nРасчистка: %s монет." % [str(spec.get("description", "")), time_left, _format_number(cost)]
			incident_action_button.text = "РАСЧИСТИТЬ · %s 💰" % _format_number(cost)
			incident_action_button.disabled = int(state.get("coins", 0)) < cost
		"flood":
			var cost := int(site.get("incident_clear_cost", 0))
			incident_detail_label.text = "%s\nДобыча экстрактора −38%% · Осталось %.0f сек.\nОткачка: %s монет." % [str(spec.get("description", "")), time_left, _format_number(cost)]
			incident_action_button.text = "ОТКАЧАТЬ · %s 💰" % _format_number(cost)
			incident_action_button.disabled = int(state.get("coins", 0)) < cost
		"ancient_cache":
			incident_detail_label.text = "%s\nНаграда: %s 💰 · %d 💎 · %d 📜\nТайник исчезнет через %.0f сек." % [
				str(spec.get("description", "")), _format_number(int(site.get("incident_reward_coins", 0))),
				int(site.get("incident_reward_gems", 0)), int(site.get("incident_reward_blueprints", 0)), time_left
			]
			incident_action_button.text = "ОТКРЫТЬ ТАЙНИК"
			incident_action_button.disabled = false


func _resolve_mine_incident() -> void:
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	var incident_id := str(site.get("incident_id", ""))
	if incident_id.is_empty() or float(site.get("incident_time_left", 0.0)) <= 0.0:
		return
	var coins := maxi(0, int(site.get("incident_reward_coins", 0)))
	var gems := maxi(0, int(site.get("incident_reward_gems", 0)))
	var blueprints := maxi(0, int(site.get("incident_reward_blueprints", 0)))
	match incident_id:
		"gold_vein":
			if float(site.get("incident_progress", 0.0)) + 0.001 < float(site.get("incident_target", 1.0)):
				return
			state["coins"] = int(state.get("coins", 0)) + coins
			state["gems"] = int(state.get("gems", 0)) + gems
			status_label.text = "✨ Жила исчерпана: +%s монет, +%d 💎" % [_format_number(coins), gems]
		"ancient_cache":
			state["coins"] = int(state.get("coins", 0)) + coins
			state["gems"] = int(state.get("gems", 0)) + gems
			state["forge_blueprints"] = int(state.get("forge_blueprints", 0)) + blueprints
			status_label.text = "🏺 Тайник открыт: +%s монет, +%d 💎, +%d 📜" % [_format_number(coins), gems, blueprints]
		"cave_in", "flood":
			var clear_cost := maxi(0, int(site.get("incident_clear_cost", 0)))
			if int(state.get("coins", 0)) < clear_cost:
				return
			state["coins"] = int(state.get("coins", 0)) - clear_cost
			status_label.text = "🛠 Проход восстановлен. Бригада снова работает в полную силу."
	_clear_site_incident_data(site)
	site["incident_cooldown"] = rng.randf_range(115.0, 175.0)
	sites[index] = site
	state["mine_sites"] = sites
	status_timer = 4.0
	_play_sfx("event_sting")
	_trigger_camera_shake(0.075, 0.24)
	if is_instance_valid(player) and (incident_id == "gold_vein" or incident_id == "ancient_cache"):
		_spawn_coin_pickup_burst(player.position + Vector3(0.0, 1.0, 0.0), gems > 0, 4)
		_spawn_floater(player.position + Vector3(0.0, 2.2, 0.0), "+%s 💰" % _format_number(coins), Color("#ffe08a"))
	_refresh_mine_incident_ui()
	_refresh_ui()
	_save_game()


func _site_contract_description(kind: String, target: int) -> String:
	match kind:
		"excavate":
			return "Пробури ещё %d блоков на этой площадке." % target
		"smelt":
			return "Переплавь %d единиц руды в слитки." % target
		"sell":
			return "Отправь торговцам %d слитков с этой шахты." % target
		"collect":
			return "Собери кликом %d монетных или кристальных находок." % target
	return "Выполни задачу шахты."


func _roll_site_contract(site: Dictionary, previous_kind: String = "") -> void:
	var kinds: Array[String] = ["excavate", "smelt", "sell", "collect"]
	var pick_index := rng.randi_range(0, kinds.size() - 1)
	if kinds.size() > 1 and kinds[pick_index] == previous_kind:
		pick_index = (pick_index + 1 + rng.randi_range(0, kinds.size() - 2)) % kinds.size()
	var kind := kinds[pick_index]
	var depth := maxi(0, int(site.get("max_depth", 0)))
	var cycle := maxi(0, int(site.get("contract_cycle", 0)))
	var streak := maxi(0, int(site.get("contract_streak", 0)))
	var target := 0
	match kind:
		"excavate":
			target = 18 + mini(32, int(depth / 20.0)) + mini(12, cycle)
		"smelt":
			target = 12 + mini(24, int(depth / 30.0)) + mini(10, cycle)
		"sell":
			target = 10 + mini(20, int(depth / 35.0)) + mini(10, cycle)
		"collect":
			target = 8 + mini(18, int(depth / 40.0)) + mini(10, cycle)
	var base_reward := 500 + depth * 24 + target * (70 + depth * 0.9)
	var streak_multiplier := 1.0 + float(mini(streak, 8)) * 0.04
	site["contract_kind"] = kind
	site["contract_progress"] = 0.0
	site["contract_target"] = float(target)
	site["contract_reward_coins"] = maxi(100, int(round(float(base_reward) * streak_multiplier)))
	site["contract_reward_gems"] = 1 if depth >= 80 and cycle % 3 == 2 else 0
	site["contract_complete"] = false
	site["contract_cycle"] = cycle
	site["contract_streak"] = streak


func _ensure_site_contract(site: Dictionary) -> void:
	var kind := str(site.get("contract_kind", ""))
	var kinds: Array[String] = ["excavate", "smelt", "sell", "collect"]
	if not kinds.has(kind) or float(site.get("contract_target", 0.0)) <= 0.0:
		site["contract_cycle"] = maxi(0, int(site.get("contract_cycle", 0)))
		site["contract_streak"] = maxi(0, int(site.get("contract_streak", 0)))
		_roll_site_contract(site, kind)
		return
	var target := clampf(float(site.get("contract_target", 1.0)), 1.0, 1000.0)
	var progress := clampf(float(site.get("contract_progress", 0.0)), 0.0, target)
	site["contract_target"] = target
	site["contract_progress"] = progress
	site["contract_reward_coins"] = maxi(0, int(site.get("contract_reward_coins", 0)))
	site["contract_reward_gems"] = clampi(int(site.get("contract_reward_gems", 0)), 0, 10)
	site["contract_complete"] = bool(site.get("contract_complete", false)) or progress >= target
	site["contract_cycle"] = maxi(0, int(site.get("contract_cycle", 0)))
	site["contract_streak"] = maxi(0, int(site.get("contract_streak", 0)))


func _progress_site_contract_on_site(site: Dictionary, kind: String, amount: float) -> bool:
	if amount <= 0.0 or str(site.get("contract_kind", "")) != kind or bool(site.get("contract_complete", false)):
		return false
	var target := maxf(1.0, float(site.get("contract_target", 1.0)))
	var before := maxf(0.0, float(site.get("contract_progress", 0.0)))
	var after := minf(target, before + amount)
	site["contract_progress"] = after
	if after + 0.0001 >= target:
		site["contract_complete"] = true
		return true
	return false


func _progress_active_site_contract(kind: String, amount: float) -> void:
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	var completed := _progress_site_contract_on_site(site, kind, amount)
	sites[index] = site
	state["mine_sites"] = sites
	if completed:
		_notify_site_contract_completed(site)
	else:
		_refresh_site_contract_ui()


func _notify_site_contract_completed(site: Dictionary) -> void:
	if str(site.get("id", "")) != str(state.get("active_mine_id", "")):
		return
	if is_instance_valid(status_label):
		status_label.text = "📜 Контракт выполнен! Забери награду в разделе «ШАХТА»."
		status_timer = 3.6
	if is_instance_valid(player):
		_spawn_floater(player.position + Vector3(0.0, 2.5, 0.0), "КОНТРАКТ ГОТОВ!", Color("#ffe08a"))
	_play_sfx("event_sting")
	_trigger_camera_shake(0.055, 0.22)
	_refresh_site_contract_ui()
	_save_game()


func _refresh_site_contract_ui() -> void:
	if not is_instance_valid(site_contract_label) or not is_instance_valid(site_contract_button):
		return
	var site := _get_active_mine()
	if site.is_empty():
		site_contract_label.text = "Площадка не выбрана."
		site_contract_button.disabled = true
		return
	_ensure_site_contract(site)
	var kind := str(site.get("contract_kind", "excavate"))
	var target := maxi(1, int(round(float(site.get("contract_target", 1.0)))))
	var progress := minf(float(target), maxf(0.0, float(site.get("contract_progress", 0.0))))
	var complete := bool(site.get("contract_complete", false))
	var gems := maxi(0, int(site.get("contract_reward_gems", 0)))
	site_contract_label.text = "%s\nПрогресс: %.0f / %d\nНаграда: %s 💰%s\nСерия контрактов: %d · бонус к награде +%d%%" % [
		_site_contract_description(kind, target),
		progress,
		target,
		_format_number(int(site.get("contract_reward_coins", 0))),
		(" · %d 💎" % gems) if gems > 0 else "",
		int(site.get("contract_streak", 0)),
		mini(32, int(site.get("contract_streak", 0)) * 4)
	]
	site_contract_button.text = "ЗАБРАТЬ НАГРАДУ" if complete else "КОНТРАКТ В РАБОТЕ"
	site_contract_button.disabled = not complete


func _claim_site_contract() -> void:
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	_ensure_site_contract(site)
	var target := maxf(1.0, float(site.get("contract_target", 1.0)))
	if not bool(site.get("contract_complete", false)) or float(site.get("contract_progress", 0.0)) + 0.0001 < target:
		return
	var old_kind := str(site.get("contract_kind", ""))
	var coins := maxi(0, int(site.get("contract_reward_coins", 0)))
	var gems := maxi(0, int(site.get("contract_reward_gems", 0)))
	state["coins"] = int(state.get("coins", 0)) + coins
	state["gems"] = int(state.get("gems", 0)) + gems
	site["contract_cycle"] = maxi(0, int(site.get("contract_cycle", 0))) + 1
	site["contract_streak"] = mini(999, int(site.get("contract_streak", 0)) + 1)
	_roll_site_contract(site, old_kind)
	sites[index] = site
	state["mine_sites"] = sites
	if is_instance_valid(status_label):
		status_label.text = "📜 Контракт закрыт: +%s монет, +%d 💎. Следующая задача уже готова." % [_format_number(coins), gems]
		status_timer = 4.0
	_play_sfx("event_sting")
	_trigger_camera_shake(0.075, 0.25)
	if is_instance_valid(player):
		_spawn_coin_pickup_burst(player.position + Vector3(0.0, 1.0, 0.0), gems > 0, 4)
		_spawn_floater(player.position + Vector3(0.0, 2.2, 0.0), "+%s 💰" % _format_number(coins), Color("#ffe08a"))
	_refresh_ui()
	_refresh_site_contract_ui()
	_save_game()


func _make_mine_site(site_id: String, site_name: String, world_x: float, world_z: float, columns: Array, depth: int) -> Dictionary:
	var safe_columns := columns.duplicate()
	while safe_columns.size() < GRID_SIZE * GRID_SIZE:
		safe_columns.append(0)
	var site := {
		"id": site_id,
		"name": site_name,
		"x": world_x,
		"z": world_z,
		"richness": 1.0,
		"geology": "balanced",
		"site_buildings": {},
		"ore_stock": 0.0,
		"ingot_stock": 0.0,
		"economy_total_coins": 0,
		"economy_coin_remainder": 0.0,
		"economy_timer": 0.0,
		"economy_last_unix": Time.get_unix_time_from_system(),
		"active_event_id": "",
		"event_time_left": 0.0,
		"event_cooldown": rng.randf_range(70.0, 110.0),
		"event_reward_coins": 0,
		"event_reward_gems": 0,
		"event_reward_blueprints": 0,
		"market_boost_time_left": 0.0,
		"market_boost_mult": 1.0,
		"gem_boost_time_left": 0.0,
	"event_enemy_boost_time_left": 0.0,
	"incident_id": "",
	"incident_time_left": 0.0,
	"incident_cooldown": rng.randf_range(115.0, 175.0),
	"incident_progress": 0.0,
	"incident_target": 0.0,
	"incident_reward_coins": 0,
	"incident_reward_gems": 0,
	"incident_reward_blueprints": 0,
	"incident_clear_cost": 0,
	"column_depths": safe_columns.slice(0, GRID_SIZE * GRID_SIZE),
		"max_depth": clampi(depth, 0, MAX_DEPTH),
		"goal_index": 0,
		"secret_room_next_depth": 30,
		"secret_room_pending": [],
		"secret_rooms_opened": 0
	}
	_roll_site_contract(site)
	return site


func _mine_geology_data(geology_id: String) -> Dictionary:
	for geology in MINE_GEOLOGIES:
		if str(geology["id"]) == geology_id:
			return geology
	return MINE_GEOLOGIES[0]


func _find_mine_site_index(site_id: String) -> int:
	var sites: Array = state.get("mine_sites", [])
	for index in range(sites.size()):
		if sites[index] is Dictionary and str((sites[index] as Dictionary).get("id", "")) == site_id:
			return index
	return -1


func _get_active_mine() -> Dictionary:
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return {}
	return (state["mine_sites"][index] as Dictionary).duplicate(true)


func _apply_active_mine_transform() -> void:
	if not is_instance_valid(world_root):
		return
	var site := _get_active_mine()
	if site.is_empty():
		world_root.position = Vector3.ZERO
		return
	world_root.position = Vector3(float(site.get("x", 0.0)), 0.0, float(site.get("z", 0.0)))


func _store_active_mine() -> void:
	if not state.has("mine_sites") or not state["mine_sites"] is Array:
		return
	var sites: Array = state["mine_sites"]
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return
	var site: Dictionary = sites[index]
	var local_depth := maxi(int(site.get("max_depth", 0)), _deepest_column())
	site["column_depths"] = column_depths.duplicate()
	site["max_depth"] = clampi(local_depth, 0, MAX_DEPTH)
	site["goal_index"] = int(state.get("goal_index", 0))
	site["secret_room_next_depth"] = int(state.get("secret_room_next_depth", 30))
	site["secret_room_pending"] = (state.get("secret_room_pending", []) as Array).duplicate(true)
	site["secret_rooms_opened"] = int(state.get("secret_rooms_opened", 0))
	sites[index] = site
	state["mine_sites"] = sites
	state["max_depth"] = int(site["max_depth"])
	state["global_max_depth"] = maxi(int(state.get("global_max_depth", 0)), int(site["max_depth"]))


func _global_max_depth() -> int:
	return maxi(int(state.get("global_max_depth", 0)), int(state.get("max_depth", 0)))


func _refresh_mine_map_markers() -> void:
	if not is_instance_valid(map_root):
		return
	for child in map_root.get_children():
		if child.name.begins_with("MineMarker_"):
			child.queue_free()
	var sites: Array = state.get("mine_sites", [])
	for site_value in sites:
		if not site_value is Dictionary:
			continue
		var site: Dictionary = site_value
		if str(site.get("id", "")) == str(state.get("active_mine_id", "")):
			continue
		var marker := Area3D.new()
		marker.name = "MineMarker_%s" % str(site.get("id", "unknown"))
		marker.position = Vector3(float(site.get("x", 0.0)), 0.0, float(site.get("z", 0.0)))
		marker.collision_layer = 4
		marker.collision_mask = 0
		marker.input_ray_pickable = true
		marker.set_meta("mine_site_id", str(site.get("id", "")))
		var marker_shape := CollisionShape3D.new()
		var marker_box := BoxShape3D.new()
		marker_box.size = Vector3(20.0, 5.5, 20.0)
		marker_shape.shape = marker_box
		marker_shape.position.y = 2.4
		marker.add_child(marker_shape)
		var platform := MeshInstance3D.new()
		var platform_mesh := CylinderMesh.new()
		platform_mesh.top_radius = 8.8
		platform_mesh.bottom_radius = 9.6
		platform_mesh.height = 0.42
		platform_mesh.radial_segments = 12
		platform.mesh = platform_mesh
		platform.position.y = 0.12
		platform.material_override = _material(Color("#526f45"), 0.92)
		marker.add_child(platform)
		var center_marker := MeshInstance3D.new()
		var center_mesh := CylinderMesh.new()
		center_mesh.top_radius = 2.3
		center_mesh.bottom_radius = 2.8
		center_mesh.height = 0.38
		center_mesh.radial_segments = 8
		center_marker.mesh = center_mesh
		center_marker.position.y = 0.46
		center_marker.material_override = _material(Color("#3b304a"), 0.68, 0.1)
		marker.add_child(center_marker)
		var post_material := _material(Color("#c99d55"), 0.56, 0.12)
		var wood_material := _material(Color("#68442c"), 0.92)
		for side in [-1.0, 1.0]:
			_capybara_box(marker, "MarkerPost", Vector3(0.38, 2.8, 0.38), Vector3(side * 6.5, 1.4, 6.6), post_material)
		_capybara_box(marker, "MarkerBeam", Vector3(2.4, 0.28, 0.32), Vector3(0.0, 2.75, 6.6), wood_material)
		var label := Label3D.new()
		var geology_data := _mine_geology_data(str(site.get("geology", "balanced")))
		label.text = "%s\n%s\n%d м · ×%.2f" % [
			str(site.get("name", "Шахта")),
			str(geology_data["name"]),
			int(site.get("max_depth", 0)),
			float(site.get("richness", 1.0)) * float(geology_data["coin_mult"])
		]
		label.font_size = 30
		label.pixel_size = 0.012
		label.outline_size = 7
		label.outline_modulate = Color("#171b20")
		label.modulate = Color("#fff0c4")
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position.y = 4.2
		marker.add_child(label)
		map_root.add_child(marker)


func _load_mine_site(site_id: String) -> void:
	if site_id == str(state.get("active_mine_id", "mine_1")):
		camera_focus_world = Vector2.ZERO
		_update_camera(0.4)
		return
	var site_index := _find_mine_site_index(site_id)
	if site_index < 0:
		return
	_store_active_mine()
	for enemy in enemies:
		var enemy_node := enemy.get("node") as Node3D
		if is_instance_valid(enemy_node):
			enemy_node.queue_free()
	enemies.clear()
	for drop in drops:
		var drop_node := drop.get("node") as Node3D
		if is_instance_valid(drop_node):
			drop_node.queue_free()
	drops.clear()
	for room_node in secret_room_nodes.values():
		if is_instance_valid(room_node):
			(room_node as Node3D).queue_free()
	secret_room_nodes.clear()
	for block_value in blocks.values():
		var old_block_node := (block_value as Dictionary).get("node") as Node3D
		if is_instance_valid(old_block_node):
			old_block_node.queue_free()
	blocks.clear()
	generated_layers.clear()
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[site_index]
	state["active_mine_id"] = site_id
	var saved_columns: Array = site.get("column_depths", [])
	for column_index in range(column_depths.size()):
		column_depths[column_index] = clampi(int(saved_columns[column_index]) if column_index < saved_columns.size() else 0, 0, MAX_DEPTH)
	state["max_depth"] = maxi(int(site.get("max_depth", 0)), _deepest_column())
	state["goal_index"] = maxi(0, int(site.get("goal_index", 0)))
	state["secret_room_next_depth"] = maxi(30, int(site.get("secret_room_next_depth", 30)))
	state["secret_room_pending"] = (site.get("secret_room_pending", []) as Array).duplicate(true)
	state["secret_rooms_opened"] = int(site.get("secret_rooms_opened", 0))
	state["global_max_depth"] = maxi(int(state.get("global_max_depth", 0)), int(state["max_depth"]))
	world_root.position = Vector3(float(site.get("x", 0.0)), 0.0, float(site.get("z", 0.0)))
	_refresh_base_building_nodes()
	_refresh_site_building_nodes()
	for worker in workers:
		var worker_node := worker.get("node") as Node3D
		if is_instance_valid(worker_node):
			var cell := _shallow_column()
			worker["target"] = cell
			worker_node.position = _floor_position(cell.x, cell.y)
			worker["timer"] = rng.randf_range(0.0, 0.4)
	player.position = _floor_position(4, 4)
	player_target = player.position
	target_cell = Vector2i(4, 4)
	is_player_mining = false
	is_player_moving = false
	enemy_timer = 0.0
	enemy_ambush_cooldown = 4.0
	_rebuild_mine_from_save()
	_restore_secret_rooms()
	camera_focus_world = Vector2.ZERO
	camera_auto_follow = camera_view_mode == "underground"
	camera_auto_zoom = camera_view_mode == "underground"
	camera_last_cutaway_edge = -1
	_refresh_cutaway_visibility()
	_refresh_mine_map_markers()
	_refresh_average_depth()
	_update_camera(0.5)
	_play_sfx("site_switch")
	var geology_data := _mine_geology_data(str(site.get("geology", "balanced")))
	status_label.text = "%s · %s · глубина %d м" % [str(site.get("name", "Шахта")), str(geology_data["name"]), int(state["max_depth"])]
	status_timer = 3.0
	_refresh_ui()
	_save_game()


func _cycle_mine_site(direction: int) -> void:
	var sites: Array = state.get("mine_sites", [])
	if sites.size() <= 1:
		return
	var current_index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if current_index < 0:
		current_index = 0
	var next_index := posmod(current_index + direction, sites.size())
	_load_mine_site(str((sites[next_index] as Dictionary).get("id", "")))


func _mine_site_cost() -> int:
	var site_count := (state.get("mine_sites", []) as Array).size()
	return int(round(2500.0 * pow(1.62, float(maxi(0, site_count - 1)))))


func _world_site_position_valid(position_3d: Vector3) -> bool:
	if absf(position_3d.x) > 2250.0 or absf(position_3d.z) > 2250.0:
		return false
	var candidate := Vector2(position_3d.x, position_3d.z)
	for site_value in state.get("mine_sites", []):
		if not site_value is Dictionary:
			continue
		var site: Dictionary = site_value
		var existing := Vector2(float(site.get("x", 0.0)), float(site.get("z", 0.0)))
		if candidate.distance_to(existing) < 135.0:
			return false
	return true


func _start_new_mine_placement() -> void:
	var cost := _mine_site_cost()
	if (state.get("mine_sites", []) as Array).size() >= 24:
		status_label.text = "Достигнут лимит площадок на карте: 24."
		status_timer = 2.5
		return
	if int(state["coins"]) < cost:
		status_label.text = "Для новой шахты нужно %s монет." % _format_number(cost)
		status_timer = 2.5
		return
	if mine_placement_mode:
		mine_placement_mode = false
		status_label.text = "Размещение новой шахты отменено."
	else:
		if camera_view_mode != "surface":
			_toggle_camera_view()
		mine_placement_mode = true
		status_label.text = "РЕЖИМ РАЗМЕЩЕНИЯ: кликни по свободной земле на карте. Стоимость: %s монет." % _format_number(cost)
	status_timer = 4.0
	_refresh_mine_controls()


func _create_new_mine_at(world_position: Vector3) -> void:
	var snapped_position := Vector3(roundf(world_position.x / 4.0) * 4.0, 0.0, roundf(world_position.z / 4.0) * 4.0)
	if not _world_site_position_valid(snapped_position):
		status_label.text = "Место занято или слишком близко к другой шахте. Перетащи карту в сторону и попробуй снова."
		status_timer = 3.0
		return
	var cost := _mine_site_cost()
	if int(state["coins"]) < cost:
		mine_placement_mode = false
		status_label.text = "Не хватает монет для новой шахты."
		_refresh_mine_controls()
		return
	var site_index := (state.get("mine_sites", []) as Array).size() + 1
	var site_id := "mine_%d_%d" % [site_index, Time.get_ticks_msec()]
	var site_name := "Шахта №%d" % site_index
	var columns: Array = []
	columns.resize(GRID_SIZE * GRID_SIZE)
	for index in range(columns.size()):
		columns[index] = 0
	var new_site := _make_mine_site(site_id, site_name, snapped_position.x, snapped_position.z, columns, 0)
	new_site["richness"] = rng.randf_range(0.92, 1.28)
	var geology_pick: Dictionary = MINE_GEOLOGIES[rng.randi_range(1, MINE_GEOLOGIES.size() - 1)]
	new_site["geology"] = str(geology_pick["id"])
	var sites: Array = state.get("mine_sites", [])
	sites.append(new_site)
	state["mine_sites"] = sites
	state["coins"] = int(state["coins"]) - cost
	mine_placement_mode = false
	_load_mine_site(site_id)
	status_label.text = "Открыта %s: %s · добыча ×%.2f" % [str(geology_pick["name"]), site_name, float(new_site["richness"]) * float(geology_pick["coin_mult"])]
	status_timer = 4.0
	_play_sfx("site_create")
	_refresh_ui()
	_save_game()


func _refresh_mine_controls() -> void:
	if camera_view_button != null:
		camera_view_button.text = "⬇ ПОД ЗЕМЛЮ" if camera_view_mode == "surface" else "⬆ ПОВЕРХНОСТЬ"
	var sites: Array = state.get("mine_sites", [])
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if mine_prev_button != null:
		mine_prev_button.disabled = sites.size() <= 1
		mine_prev_button.text = "◀ %d/%d" % [index + 1, sites.size()] if sites.size() > 1 else "◀ ШАХТА"
	if mine_next_button != null:
		mine_next_button.disabled = sites.size() <= 1
		mine_next_button.text = "%d/%d ▶" % [index + 1, sites.size()] if sites.size() > 1 else "ШАХТА ▶"
	if mine_new_button != null:
		mine_new_button.text = "КЛИКНИ ПО КАРТЕ" if mine_placement_mode else "+ ЯМА · %s" % _format_number(_mine_site_cost())
		mine_new_button.tooltip_text = "Создать отдельную шахту на свободной площадке"


func _toggle_camera_view() -> void:
	mine_placement_mode = false
	camera_dragging = false
	camera_pan_dragging = false
	camera_left_pan_dragging = false
	camera_left_pan_moved = false
	if camera_view_mode == "surface":
		camera_view_mode = "underground"
		camera_pitch = 0.62
		camera_auto_follow = true
		camera_auto_zoom = true
		camera_cutaway_enabled = true
		camera_focus_world = Vector2.ZERO
		camera_distance = maxf(26.0, float(_visual_depth_units(_deepest_column())) * 1.02 + 15.0)
		status_label.text = "Камера опущена к капибарам."
	else:
		camera_view_mode = "surface"
		camera_pitch = 0.88
		camera_focus_depth = 0.0
		camera_auto_follow = false
		camera_auto_zoom = false
		camera_cutaway_enabled = false
		camera_distance = 72.0
		camera_focus_world = Vector2.ZERO
		status_label.text = "Обзор поверхности: видны шахта и постройки площадки."
	camera_last_cutaway_edge = -1
	_refresh_cutaway_visibility()
	_refresh_mine_controls()
	_play_sfx("surface_whoosh")
	status_timer = 2.4


func _pan_camera_by_keys(keycode: int) -> void:
	camera_auto_follow = false
	var move := Vector2.ZERO
	if keycode in [KEY_W, KEY_UP]:
		move.y -= 1.0
	elif keycode in [KEY_S, KEY_DOWN]:
		move.y += 1.0
	elif keycode in [KEY_A, KEY_LEFT]:
		move.x -= 1.0
	elif keycode in [KEY_D, KEY_RIGHT]:
		move.x += 1.0
	if move == Vector2.ZERO:
		return
	move = move.normalized() * maxf(1.2, camera_distance * 0.075)
	var camera_right := Vector2(cos(camera_angle), -sin(camera_angle))
	var camera_forward := Vector2(sin(camera_angle), cos(camera_angle))
	camera_focus_world += camera_right * move.x + camera_forward * move.y
	camera_focus_world.x = clampf(camera_focus_world.x, -4500.0, 4500.0)
	camera_focus_world.y = clampf(camera_focus_world.y, -4500.0, 4500.0)


func _create_camera() -> void:
	camera = Camera3D.new()
	camera.name = "MineCamera"
	camera.current = true
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 45.0
	camera.near = 0.05
	camera.far = 900.0
	camera_auto_follow = true
	camera_auto_zoom = true
	camera_cutaway_enabled = true
	add_child(camera)
	camera.make_current()

func _create_player() -> void:
	player = _make_capybara(true, 0.78, Color("#a8703a"), Color("#ffc928"), "pick")
	player.name = "PlayerCapybara"
	world_root.add_child(player)
	player_arm = player.get_meta("arm") as Node3D
	player_body = player.get_meta("body") as MeshInstance3D
	player.position = _floor_position(4, 4)
	player_target = player.position
	player_hp_label = Label3D.new()
	player_hp_label.name = "PlayerHealthLabel"
	player_hp_label.text = "♥ %d / %d" % [int(player_hp), int(player_max_hp)]
	player_hp_label.font_size = 26
	player_hp_label.pixel_size = 0.009
	player_hp_label.outline_size = 6
	player_hp_label.outline_modulate = Color("#21191b")
	player_hp_label.modulate = Color("#ffaaa0")
	player_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	player_hp_label.no_depth_test = true
	player_hp_label.position = Vector3(0.0, 2.15, 0.0)
	player.add_child(player_hp_label)


func _capybara_box(parent: Node3D, box_name: String, size_value: Vector3, local_position: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = box_name
	var box := BoxMesh.new()
	box.size = size_value
	part.mesh = box
	part.position = local_position
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(part)
	return part


func _make_capybara(with_tool: bool, scale_value: float, body_color: Color, hat_color: Color, tool_type: String) -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * scale_value
	var body_mat := _material(body_color, 0.92)
	var head_mat := _material(body_color.lightened(0.055), 0.92)
	var dark_mat := _material(body_color.darkened(0.38), 0.96)
	var muzzle_mat := _material(Color("#d9b18a"), 0.94)
	var eye_mat := _material(Color("#211a17"), 0.28)
	var hat_mat := _material(hat_color, 0.78)
	var trim_mat := _material(hat_color.lightened(0.24), 0.82)

	# Кубическая капибара в стиле самого voxel-мира: большой корпус, тупая мордочка и короткие лапы.
	var body := _capybara_box(root, "CapybaraBodyMotion", Vector3(1.02, 0.68, 0.76), Vector3(0.0, 0.58, 0.0), body_mat)
	root.set_meta("body", body)
	_capybara_box(root, "Head", Vector3(0.59, 0.56, 0.58), Vector3(0.42, 0.83, 0.0), head_mat)
	_capybara_box(root, "Muzzle", Vector3(0.35, 0.25, 0.37), Vector3(0.77, 0.70, 0.0), muzzle_mat)
	_capybara_box(root, "Nose", Vector3(0.11, 0.085, 0.18), Vector3(0.985, 0.755, 0.0), eye_mat)

	for side in [-1.0, 1.0]:
		_capybara_box(root, "Eye", Vector3(0.075, 0.075, 0.045), Vector3(0.625, 0.925, side * 0.309), eye_mat)
		_capybara_box(root, "Ear", Vector3(0.16, 0.17, 0.16), Vector3(0.27, 1.15, side * 0.205), dark_mat)
		_capybara_box(root, "EarInner", Vector3(0.075, 0.085, 0.045), Vector3(0.285, 1.155, side * 0.292), muzzle_mat)

	for x_side in [-1.0, 1.0]:
		for z_side in [-1.0, 1.0]:
			_capybara_box(root, "Leg", Vector3(0.19, 0.38, 0.19), Vector3(x_side * 0.34, 0.23, z_side * 0.245), dark_mat)
	_capybara_box(root, "Tail", Vector3(0.18, 0.14, 0.16), Vector3(-0.59, 0.60, 0.0), dark_mat)

	# У каждой профессии свой цвет каски; у шахтёров есть заметный фонарь.
	_capybara_box(root, "HelmetBrim", Vector3(0.69, 0.10, 0.64), Vector3(0.32, 1.145, 0.0), hat_mat)
	_capybara_box(root, "HelmetTop", Vector3(0.46, 0.30, 0.46), Vector3(0.32, 1.325, 0.0), hat_mat)
	_capybara_box(root, "HelmetBand", Vector3(0.48, 0.075, 0.48), Vector3(0.32, 1.245, 0.0), trim_mat)
	if tool_type in ["pick", "hammer", "drill"]:
		_capybara_box(root, "HelmetLamp", Vector3(0.16, 0.13, 0.14), Vector3(0.59, 1.33, 0.0), _material(Color("#ffe36c"), 0.32, 0.05))

	var arm := Node3D.new()
	arm.name = "ToolArm"
	arm.position = Vector3(0.41, 0.73, -0.34)
	root.add_child(arm)
	if with_tool:
		var handle := _capybara_box(arm, "ToolHandle", Vector3(0.095, 0.62, 0.095), Vector3(0.0, 0.22, 0.0), _material(Color("#80502d"), 0.92))
		handle.rotation.z = -0.55
		var metal := _material(Color("#bbc8d1"), 0.42, 0.18)
		if tool_type == "drill":
			_capybara_box(arm, "DrillBody", Vector3(0.30, 0.28, 0.28), Vector3(0.12, 0.43, 0.0), _material(Color("#4c9bcd"), 0.55, 0.12))
			_capybara_box(arm, "DrillBit", Vector3(0.40, 0.09, 0.09), Vector3(0.43, 0.43, 0.0), metal)
		elif tool_type == "hammer":
			_capybara_box(arm, "HammerHead", Vector3(0.48, 0.16, 0.20), Vector3(0.08, 0.52, 0.0), metal)
		elif tool_type in ["pick", "axe"]:
			_capybara_box(arm, "PickHead", Vector3(0.48, 0.12, 0.16), Vector3(0.08, 0.51, 0.0), metal)
			_capybara_box(arm, "PickSpike", Vector3(0.13, 0.30, 0.15), Vector3(0.31, 0.51, 0.0), metal)
		elif tool_type == "dynamite":
			for bundle in range(2):
				var charge := _capybara_box(arm, "DynamiteStick_%d" % bundle, Vector3(0.17, 0.48, 0.17), Vector3(0.12 + float(bundle) * 0.18, 0.48, -0.02), _material(Color("#c83b37"), 0.75))
				charge.rotation.z = -0.18
				_capybara_box(arm, "DynamiteBand_%d" % bundle, Vector3(0.18, 0.06, 0.18), charge.position + Vector3(0.0, 0.11, 0.0), _material(Color("#f2d9a2"), 0.85))
			_capybara_box(arm, "FuseGlow", Vector3(0.10, 0.10, 0.10), Vector3(0.34, 0.78, 0.0), _material(Color("#ffe18a"), 0.2, 0.0))
		elif tool_type in ["lantern", "staff", "scepter"]:
			_capybara_box(arm, "ToolCrystal", Vector3(0.22, 0.24, 0.22), Vector3(0.08, 0.52, 0.0), _material(Color("#73e6e7") if tool_type != "scepter" else Color("#ffd35e"), 0.25, 0.22))
		elif tool_type in ["compass", "detector"]:
			_capybara_box(arm, "ToolDial", Vector3(0.24, 0.24, 0.11), Vector3(0.08, 0.48, 0.0), _material(Color("#c9a653"), 0.35, 0.38))
			_capybara_box(arm, "ToolNeedle", Vector3(0.04, 0.16, 0.05), Vector3(0.08, 0.50, 0.065), _material(Color("#e84c45"), 0.42))
		elif tool_type == "wrench":
			_capybara_box(arm, "WrenchHead", Vector3(0.42, 0.13, 0.13), Vector3(0.06, 0.49, 0.0), metal)
		elif tool_type == "flag":
			_capybara_box(arm, "FlagPole", Vector3(0.06, 0.80, 0.06), Vector3(0.06, 0.38, 0.0), _material(Color("#80502d"), 0.9))
			_capybara_box(arm, "Flag", Vector3(0.34, 0.22, 0.055), Vector3(0.23, 0.58, 0.0), _material(Color("#e84d4d"), 0.84))
		else:
			_capybara_box(arm, "ToolHead", Vector3(0.38, 0.20, 0.15), Vector3(0.07, 0.48, 0.0), metal)
	root.set_meta("arm", arm)
	_refresh_capybara_quality_details(root)
	return root

func _grid_to_world(value: int) -> float:
	return (float(value) - float(GRID_SIZE - 1) * 0.5) * CELL_SIZE


func _column_index(x: int, z: int) -> int:
	return z * GRID_SIZE + x


func _visual_depth_units(depth: int) -> float:
	if depth <= 8:
		return float(depth)
	# Логический прогресс не меняется, но глубокие ярусы визуально уплотняются.
	return 8.0 + floor(log(float(maxi(1, depth - 7))) * 1.5)


func _floor_y(x: int, z: int) -> float:
	return -_visual_depth_units(column_depths[_column_index(x, z)]) * LAYER_HEIGHT

func _floor_position(x: int, z: int) -> Vector3:
	return Vector3(_grid_to_world(x), _floor_y(x, z) + 0.04, _grid_to_world(z))


func _biome_index(depth: int) -> int:
	for i in range(BIOMES.size()):
		if depth < int(BIOMES[i]["end"]):
			return i
	return 1 + int(float(depth - 240) / 40.0) % 7


func _relic_bonus(kind: String) -> float:
	var result := 1.0
	var relic_flags: Array = state["relics"]
	for i in range(mini(relic_flags.size(), RELICS.size())):
		if bool(relic_flags[i]):
			var relic: Dictionary = RELICS[i]
			if str(relic["kind"]) == kind or str(relic["kind"]) == "all":
				result *= float(relic["mult"])
	return result


func _skill_level(id: String) -> int:
	return int((state["skills"] as Dictionary).get(id, 0))


func _worker_count(id: String) -> int:
	return int((state["worker_counts"] as Dictionary).get(id, 0))


func _total_workers() -> int:
	var total := 0
	for count in (state["worker_counts"] as Dictionary).values():
		total += int(count)
	return total


func _worker_upgrade_level(id: String) -> int:
	return int((state["worker_levels"] as Dictionary).get(id, 0))


func _tap_power() -> float:
	var strength := 3.0 + 1.5 * float(_skill_level("pick"))
	strength *= 1.0 + 0.10 * float(_skill_level("stamina"))
	strength *= 1.0 + 0.12 * float(_forge_level("reinforced_pick"))
	strength *= 1.0 + 0.20 * float(_forge_level("abyssal_pick"))
	strength *= 1.0 + 0.07 * float(_base_level("workshop"))
	return strength * _relic_bonus("power") * (3.0 if _is_giant() else 1.0)

func _worker_damage_multiplier() -> float:
	var multiplier := 1.0 + 0.12 * float(_skill_level("auto"))
	multiplier *= 1.0 + 0.12 * float(_skill_level("drill"))
	multiplier *= 1.0 + 0.08 * float(_base_level("barracks"))
	multiplier *= 1.0 + 0.08 * float(_forge_level("crystal_core"))
	multiplier *= 1.0 + 0.20 * float(_forge_level("abyssal_pick"))
	return multiplier * _relic_bonus("power") * (3.0 if _is_giant() else 1.0)

func _speed_multiplier() -> float:
	var multiplier := 1.0 + 0.10 * float(_skill_level("spd"))
	multiplier *= 1.0 + 0.08 * float(_skill_level("team"))
	multiplier *= 1.0 + 0.05 * float(_site_building_level("lift"))
	var active_site := _get_active_mine()
	match str(active_site.get("incident_id", "")):
		"cave_in":
			multiplier *= 0.72
		"flood":
			multiplier *= 0.82
	return multiplier * _relic_bonus("speed")


func _coin_multiplier() -> float:
	var multiplier := (1.0 + 0.5 * float(state["rebirths"])) * _relic_bonus("coin")
	multiplier *= 1.0 + 0.15 * float(_skill_level("geo"))
	multiplier *= 1.0 + 0.10 * float(_skill_level("luck"))
	multiplier *= 1.0 + 0.12 * float(_skill_level("rich"))
	multiplier *= 1.0 + 0.08 * float(_base_level("warehouse"))
	multiplier *= 1.0 + 0.07 * float(_site_building_level("refinery"))
	var active_site := _get_active_mine()
	if float(active_site.get("market_boost_time_left", 0.0)) > 0.0:
		multiplier *= clampf(float(active_site.get("market_boost_mult", 1.0)), 1.0, 2.5)
	if _is_fever():
		multiplier *= 3.0
	return multiplier


func _gem_chance() -> float:
	var chance := 0.03 * (1.0 + 0.25 * float(_skill_level("gemn")))
	chance += 0.02 * float(_skill_level("treasure"))
	chance += 0.01 * float(_base_level("laboratory"))
	chance += 0.015 * float(_forge_level("lucky_compass"))
	var active_site := _get_active_mine()
	var geology := _mine_geology_data(str(active_site.get("geology", "balanced")))
	chance += float(geology.get("gem_bonus", 0.0))
	chance += 0.008 * float(_site_building_level("survey"))
	if float(active_site.get("gem_boost_time_left", 0.0)) > 0.0:
		chance += 0.12
	return minf(0.75, chance * _relic_bonus("luck"))

func _is_giant() -> bool:
	return float(state.get("giant_time", 0.0)) > 0.0


func _is_fever() -> bool:
	return float(state.get("fever_time", 0.0)) > 0.0


func _get_relic_index(depth: int) -> int:
	if depth <= 0 or depth % RELIC_STEP != 0:
		return -1
	var index := int(depth / RELIC_STEP) - 1
	if index < 0 or index >= RELICS.size():
		return -1
	if bool((state["relics"] as Array)[index]):
		return -1
	return index


func _block_data(x: int, depth: int, z: int, ring: bool) -> Dictionary:
	var biome := _biome_index(depth)
	var kind := "terrain"
	var relic_index := -1
	if depth == 0:
		kind = "grass"
	elif not ring:
		relic_index = _get_relic_index(depth)
		if relic_index >= 0 and x == 1 + ((int(depth / RELIC_STEP) * 3) % 7) and z == 1 + ((int(depth / RELIC_STEP) * 5) % 7):
			kind = "relic"
		elif depth >= 3 and rng.randf() < _gem_chance():
			kind = "gem"
	var multiplier := float(BIOMES[biome]["hp"])
	if kind == "gem":
		multiplier = 3.0
	elif kind == "relic":
		multiplier = 6.0
	elif kind == "grass":
		multiplier = 1.0
	var max_hp: float = ceil(6.0 * pow(HP_GROWTH, float(depth)) * multiplier)
	if ring:
		max_hp = 999999999.0
	return {
		"x": x, "depth": depth, "z": z, "kind": kind,
		"biome": biome, "relic_index": relic_index, "ring": ring,
		"hp": max_hp, "max_hp": max_hp,
		"node": null
	}


func _ensure_layer(depth: int) -> void:
	if depth < 0 or depth > MAX_DEPTH + 8 or generated_layers.has(depth):
		return
	generated_layers[depth] = true
	for z in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var key := Vector3i(x, depth, z)
			blocks[key] = _block_data(x, depth, z, x == 0 or z == 0 or x == GRID_SIZE - 1 or z == GRID_SIZE - 1)


func _is_block_exposed(key: Vector3i) -> bool:
	for direction in DIRECTIONS:
		var neighbour := key + direction
		if neighbour.y < 0 or not blocks.has(neighbour):
			return true
	return false


func _block_color(block: Dictionary) -> Color:
	var kind := str(block["kind"])
	if kind == "grass":
		return Color("#65a64b")
	if kind == "gem":
		return Color("#6de9f1")
	if kind == "relic":
		return Color("#e8b63e")
	var biome := int(block["biome"])
	return BIOMES[biome]["color"] as Color


func _block_material(block: Dictionary) -> StandardMaterial3D:
	var kind := str(block["kind"])
	var biome := int(block["biome"])
	var cache_key := "%s_%d" % [kind, biome]
	if material_cache.has(cache_key):
		return material_cache[cache_key] as StandardMaterial3D
	var color := _block_color(block)
	var material := _material(color, 0.9, 0.0)
	if kind == "gem":
		material.emission_enabled = true
		material.emission = Color("#145969")
		material.metallic = 0.22
	elif kind == "relic":
		material.metallic = 0.42
		material.emission_enabled = true
		material.emission = Color("#5a3b0e")
	else:
		material.albedo_color = color.darkened(rng.randf_range(0.0, 0.07))
	material_cache[cache_key] = material
	return material


func _voxel_face_material(kind: String, biome: int, face: int, variation: int) -> StandardMaterial3D:
	var cache_key := "%s_%d_%d_%d" % [kind, biome, face, variation]
	if voxel_material_cache.has(cache_key):
		return voxel_material_cache[cache_key] as StandardMaterial3D

	var base := BIOMES[clampi(biome, 0, BIOMES.size() - 1)]["color"] as Color
	var accent := BIOMES[clampi(biome, 0, BIOMES.size() - 1)]["accent"] as Color
	if kind == "grass":
		base = Color("#8f5c36") if face != 0 else Color("#74b94a")
	elif kind == "gem":
		base = Color("#344b73") if face != 0 else Color("#3d879b")
		accent = Color("#6af2f5")
	elif kind == "relic":
		base = Color("#9a6d29")
		accent = Color("#ffe07a")

	if face == 0:
		base = base.lightened(0.08)
	elif face == 1:
		base = base.darkened(0.38)
	elif face == 2:
		base = base.darkened(0.20)
	elif face == 3:
		base = base.darkened(0.11)
	elif face == 4:
		base = base.darkened(0.04)
	else:
		base = base.darkened(0.16)

	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = abs(hash(cache_key)) + 991
	var texture_resolution := 16 if graphics_quality == "low" else (64 if graphics_quality == "realistic" else 32)
	var image := Image.create(texture_resolution, texture_resolution, false, Image.FORMAT_RGBA8)
	for y in range(texture_resolution):
		for x in range(texture_resolution):
			var pixel := base * local_rng.randf_range(0.94, 1.07)
			if kind == "grass" and face >= 2 and y < 6:
				pixel = Color("#5c9840") * local_rng.randf_range(0.82, 1.16)
				if y >= 4 and local_rng.randf() < 0.26:
					pixel = Color("#3f7c31")
			elif kind == "grass" and face >= 2 and y >= 6:
				pixel = Color("#98613a") * local_rng.randf_range(0.86, 1.12)
			elif kind == "gem":
				if (x + y * 2 + variation * 5) % 17 < 2 or local_rng.randf() < 0.025:
					pixel = accent.lightened(local_rng.randf_range(0.0, 0.25))
			elif kind == "relic":
				if (x + y + variation * 3) % 13 < 2:
					pixel = accent
			elif biome == 4:
				if (x * 3 + y + variation * 7) % 29 < 2:
					pixel = accent
			elif biome in [3, 5, 6, 7]:
				if local_rng.randf() < 0.065:
					pixel = accent.lightened(local_rng.randf_range(0.0, 0.16))
			elif local_rng.randf() < 0.022:
				pixel = pixel.lightened(0.16)
			if y % 8 == 0 and face >= 2 and kind != "grass" and local_rng.randf() < 0.35:
				pixel = pixel.darkened(0.12)
			if graphics_quality == "realistic" and kind != "grass" and kind != "gem":
				var grain := absf(sin(float(x) * 0.21 + sin(float(y) * 0.16 + float(variation)) * 2.0))
				if grain > 0.985:
					pixel = pixel.darkened(0.30)
				elif local_rng.randf() < 0.018:
					pixel = pixel.lightened(0.13)
			image.set_pixel(x, y, pixel)

	var texture := ImageTexture.create_from_image(image)
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.roughness = 0.96 if graphics_quality != "realistic" else 0.88
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if graphics_quality != "realistic" else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if graphics_quality == "realistic":
		var normal_image := image.duplicate()
		normal_image.bump_map_to_normal_map(3.0)
		material.normal_texture = ImageTexture.create_from_image(normal_image)
		material.normal_enabled = true
		material.normal_scale = 0.28
	material_cache["voxel_" + cache_key] = material
	voxel_material_cache[cache_key] = material
	return material


func _block_face_materials(block: Dictionary) -> Array:
	var kind := str(block["kind"])
	var biome := int(block["biome"])
	var variation: int = abs(int(block["x"]) * 17 + int(block["z"]) * 31 + int(block["depth"]) * 7) % 4
	return [
		_voxel_face_material(kind, biome, 0, variation),
		_voxel_face_material(kind, biome, 1, variation),
		_voxel_face_material(kind, biome, 2, variation),
		_voxel_face_material(kind, biome, 3, variation),
		_voxel_face_material(kind, biome, 4, variation),
		_voxel_face_material(kind, biome, 5, variation)
	]

func _block_sprite_texture(block: Dictionary) -> Texture2D:
	var kind := str(block["kind"])
	var biome := int(block["biome"])
	var tile_index := 1
	if kind == "grass":
		tile_index = 10
	elif kind == "gem":
		var ore_tiles: Array[int] = [31, 32, 33, 34, 35, 36]
		tile_index = ore_tiles[(biome + int(block["x"]) + int(block["z"])) % ore_tiles.size()]
	elif kind == "relic":
		tile_index = 18
	else:
		var biome_tiles: Array[int] = [8, 22, 29, 24, 37, 21, 30, 28]
		tile_index = biome_tiles[clampi(biome, 0, biome_tiles.size() - 1)]
	var cache_key := str(tile_index)
	if block_sprite_cache.has(cache_key):
		return block_sprite_cache[cache_key] as Texture2D
	var texture_path := "res://assets/isometric-blocks/PNG/Voxel tiles/voxelTile_%02d.png" % tile_index
	var texture := load(texture_path) as Texture2D
	block_sprite_cache[cache_key] = texture
	return texture


func _create_block_node(key: Vector3i, block: Dictionary) -> void:
	if block["node"] != null or not _is_block_exposed(key):
		return
	var body := StaticBody3D.new()
	body.name = "VoxelBlock_%d_%d_%d" % [key.x, key.y, key.z]
	body.position = Vector3(_grid_to_world(key.x), -_visual_depth_units(key.y) * LAYER_HEIGHT - LAYER_HEIGHT * 0.5, _grid_to_world(key.z))
	body.set_meta("block_x", key.x)
	body.set_meta("block_depth", key.y)
	body.set_meta("block_z", key.z)

	var block_size := Vector3(CELL_SIZE * 0.985, LAYER_HEIGHT * 0.985, CELL_SIZE * 0.985)
	var face_materials := _block_face_materials(block)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "VoxelBlockMesh"
	var cube := BoxMesh.new()
	cube.size = block_size
	mesh_instance.mesh = cube
	mesh_instance.material_override = face_materials[2] as Material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	body.add_child(mesh_instance)

	# Отдельная верхняя грань даёт чёткую травяную/минеральную кромку без плоских billboard-спрайтов.
	var top_cap := MeshInstance3D.new()
	top_cap.name = "VoxelBlockTop"
	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(block_size.x, 0.055, block_size.z)
	top_cap.mesh = cap_mesh
	top_cap.position.y = block_size.y * 0.5 + 0.012
	top_cap.material_override = face_materials[0] as Material
	top_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(top_cap)

	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = block_size
	collider.shape = shape
	body.add_child(collider)
	var hidden_by_cutaway := _is_cutaway_block(key)
	body.visible = not hidden_by_cutaway
	collider.disabled = hidden_by_cutaway
	world_root.add_child(body)
	block["node"] = body

func _refresh_block_node(key: Vector3i) -> void:
	if not blocks.has(key):
		return
	var block: Dictionary = blocks[key]
	var should_show := _is_block_exposed(key)
	var old_node: Node3D = block["node"]
	if should_show and not is_instance_valid(old_node):
		block["node"] = null
		_create_block_node(key, block)
	elif not should_show and is_instance_valid(old_node):
		old_node.queue_free()
		block["node"] = null


func _rebuild_mine_from_save() -> void:
	blocks.clear()
	generated_layers.clear()
	var deepest := 0
	for value in column_depths:
		deepest = maxi(deepest, value)
	for depth in range(deepest + 8):
		_ensure_layer(depth)
	# Срезаем сохранённые колонны без повторной выдачи награды.
	for z in range(DIG_MIN, DIG_MAX + 1):
		for x in range(DIG_MIN, DIG_MAX + 1):
			var depth := column_depths[_column_index(x, z)]
			for y in range(depth):
				blocks.erase(Vector3i(x, y, z))
	for key_variant in blocks.keys():
		_refresh_block_node(key_variant as Vector3i)
	player.position = _floor_position(4, 4)
	player_target = player.position
	_update_camera(1.0)


func _refresh_neighbours(key: Vector3i) -> void:
	for direction in DIRECTIONS:
		_refresh_block_node(key + direction)


func _top_block(x: int, z: int) -> Dictionary:
	var depth := column_depths[_column_index(x, z)]
	var key := Vector3i(x, depth, z)
	if not blocks.has(key):
		_ensure_layer(depth)
	return blocks.get(key, {})


func _refresh_average_depth() -> void:
	var total := 0
	var count := 0
	for z in range(DIG_MIN, DIG_MAX + 1):
		for x in range(DIG_MIN, DIG_MAX + 1):
			total += column_depths[_column_index(x, z)]
			count += 1
	current_average_depth = float(total) / float(maxi(1, count))


func _make_music_track(theme: String) -> AudioStreamWAV:
	var sample_rate := 22050
	var bpm := 112.0
	var melody: Array[float] = [523.25, 659.25, 783.99, 659.25, 587.33, 659.25, 880.0, 783.99]
	var roots: Array[float] = [130.81, 110.0, 174.61, 98.0]
	match theme:
		"mines":
			bpm = 116.0
			melody = [587.33, 698.46, 880.0, 698.46, 659.25, 783.99, 987.77, 783.99]
			roots = [146.83, 123.47, 196.0, 110.0]
		"deep":
			bpm = 92.0
			melody = [392.0, 466.16, 587.33, 466.16, 349.23, 440.0, 523.25, 440.0]
			roots = [98.0, 110.0, 82.41, 92.5]
		"combat":
			bpm = 128.0
			melody = [659.25, 783.99, 987.77, 1174.66, 987.77, 880.0, 783.99, 659.25]
			roots = [110.0, 130.81, 146.83, 123.47]
	var beat_duration := 60.0 / bpm
	var beat_count := 16
	var duration := beat_duration * float(beat_count)
	var sample_count := int(sample_rate * duration)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var beat := int(floor(t / beat_duration))
		var beat_age := t - float(beat) * beat_duration
		var eighth := int(floor(t / (beat_duration * 0.5)))
		var note_age := t - float(eighth) * beat_duration * 0.5
		var note_frequency := melody[eighth % melody.size()]
		var bar := int(floor(float(beat) / 4.0))
		var root := roots[bar % roots.size()]
		var pluck_envelope := exp(-note_age * 6.0) * clampf(note_age * 65.0, 0.0, 1.0)
		var pluck := (sin(TAU * note_frequency * note_age) + 0.20 * sin(TAU * note_frequency * 2.0 * note_age)) * pluck_envelope * 0.20
		var bass_envelope := exp(-beat_age * 3.4)
		var bass := sin(TAU * root * beat_age) * bass_envelope * 0.15
		var chord := (sin(TAU * root * 2.0 * t) + 0.35 * sin(TAU * root * 3.0 * t)) * 0.025
		var kick := 0.0
		if beat % 4 == 0 or beat % 4 == 2:
			kick = sin(TAU * (70.0 - 28.0 * beat_age) * beat_age) * exp(-beat_age * 25.0) * 0.12
		var snare := 0.0
		if theme == "combat" and (beat % 4 == 1 or beat % 4 == 3):
			var noise := sin(TAU * 913.0 * t) * sin(TAU * 1777.0 * t)
			snare = noise * exp(-beat_age * 26.0) * 0.035
		var fade := minf(1.0, (duration - t) / 0.12)
		var value := (pluck + bass + chord + kick + snare) * fade * 0.78
		pcm.encode_s16(i * 2, int(clampf(value, -0.92, 0.92) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	return stream


func _create_music() -> void:
	music_tracks.clear()
	for theme in ["surface", "mines", "deep", "combat"]:
		music_tracks[theme] = _make_music_track(theme)
	current_music_theme = "combat" if not enemies.is_empty() else ("deep" if int(state.get("max_depth", 0)) >= 120 else ("mines" if int(state.get("max_depth", 0)) >= 20 else "surface"))
	music_player = AudioStreamPlayer.new()
	music_player.name = "ContextualMineMusic"
	music_player.stream = music_tracks[current_music_theme] as AudioStreamWAV
	music_player.volume_db = -15.0
	add_child(music_player)
	if music_enabled:
		music_player.play()
	if music_button != null:
		music_button.text = "♫ МУЗЫКА: ВКЛ" if music_enabled else "♫ МУЗЫКА: ВЫКЛ"


func _update_music_context(delta: float) -> void:
	if not music_enabled or not is_instance_valid(music_player):
		return
	var depth := int(state.get("max_depth", 0))
	var desired := "surface"
	if not enemies.is_empty():
		desired = "combat"
	elif depth >= 120:
		desired = "deep"
	elif depth >= 20:
		desired = "mines"
	if desired == current_music_theme:
		music_event_timer = 0.0
		return
	if desired != music_event_theme:
		music_event_theme = desired
		music_event_timer = 0.0
	music_event_timer += delta
	if music_event_timer >= 0.65 and music_tracks.has(desired):
		current_music_theme = desired
		music_player.stream = music_tracks[desired] as AudioStreamWAV
		music_player.play()
		music_event_timer = 0.0


func _make_sfx(frequency: float, duration: float, noise_amount: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var sample_count := maxi(1, int(sample_rate * duration))
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var progress := t / duration
		var envelope := pow(maxf(0.0, 1.0 - progress), 2.5)
		var pitch_curve := lerpf(1.38, 0.58, progress) if noise_amount > 0.35 else (1.0 + 0.10 * sin(PI * progress))
		var glide := frequency * pitch_curve
		var tone := sin(TAU * glide * t)
		var harmonic := sin(TAU * glide * 2.015 * t + 0.12) * 0.24
		var upper_harmonic := sin(TAU * glide * 3.97 * t) * 0.075
		var detuned := sin(TAU * glide * 1.007 * t) * 0.08
		var soft_noise := sin(TAU * 1193.0 * t) * sin(TAU * 1739.0 * t)
		var grit := sin(TAU * (frequency * 0.37 + 37.0) * t) * soft_noise
		var transient := exp(-progress * 75.0) * sin(TAU * glide * 0.5 * t)
		var value := (tone + harmonic + upper_harmonic + detuned + transient * 0.22) * (1.0 - noise_amount * 0.48)
		value += (soft_noise * 0.72 + grit * 0.45) * noise_amount
		value *= envelope * 0.22
		pcm.encode_s16(i * 2, int(clampf(value, -0.90, 0.90) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream


func _create_sfx_library() -> void:
	sfx_streams = {
		"pick_hit": _make_sfx(480.0, 0.07, 0.08),
		"capybara_attack": _make_sfx(720.0, 0.065, 0.04),
		"block_break": _make_sfx(260.0, 0.15, 0.30),
		"coin": _make_sfx(1180.0, 0.11, 0.03),
		"coin_pickup": _make_sfx(1420.0, 0.16, 0.015),
		"coin_combo": _make_sfx(1760.0, 0.22, 0.025),
		"economy_smelt": _make_sfx(380.0, 0.18, 0.32),
		"economy_trade": _make_sfx(920.0, 0.24, 0.16),
		"event_sting": _make_sfx(980.0, 0.42, 0.20),
		"explosion": _make_sfx(92.0, 0.30, 0.58),
		"enemy_hit": _make_sfx(185.0, 0.10, 0.42),
		"enemy_attack": _make_sfx(118.0, 0.16, 0.55),
		"enemy_down": _make_sfx(78.0, 0.36, 0.72),
		"capybara_battle": _make_sfx(660.0, 0.12, 0.15),
		"site_switch": _make_sfx(420.0, 0.20, 0.22),
		"site_create": _make_sfx(880.0, 0.34, 0.30),
		"surface_whoosh": _make_sfx(260.0, 0.27, 0.62),
		"block_shatter": _make_sfx(340.0, 0.20, 0.66)
	}
	sfx_players.clear()
	for index in range(6):
		var player_sfx := AudioStreamPlayer.new()
		player_sfx.name = "SFXPlayer_%d" % index
		player_sfx.volume_db = -17.0
		add_child(player_sfx)
		sfx_players.append(player_sfx)


func _play_sfx(sound_id: String) -> void:
	if not sfx_streams.has(sound_id) or sfx_players.is_empty():
		return
	var now := Time.get_ticks_msec()
	var cooldown := 90
	if sound_id in ["explosion", "enemy_attack", "block_break"]:
		cooldown = 180
	var next_allowed := int(sfx_cooldowns.get(sound_id, 0))
	if now < next_allowed:
		return
	sfx_cooldowns[sound_id] = now + cooldown
	var player_sfx := sfx_players[sfx_player_index]
	sfx_player_index = (sfx_player_index + 1) % sfx_players.size()
	player_sfx.stream = sfx_streams[sound_id] as AudioStreamWAV
	player_sfx.play()


func _toggle_music() -> void:
	music_enabled = not music_enabled
	if is_instance_valid(music_player):
		if music_enabled:
			music_player.play()
		else:
			music_player.stop()
	if music_button != null:
		music_button.text = "♫ МУЗЫКА: ВКЛ" if music_enabled else "♫ МУЗЫКА: ВЫКЛ"


func _create_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	canvas_root = Control.new()
	canvas_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas_root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(canvas_root)

	var top := _make_panel(canvas_root, Vector2(18, 16), Vector2(790, 68), Color("#1e2b45"), Color("#607b9e"))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 14)
	top.add_child(stats)
	ui_labels["coins"] = _make_stat(stats, "МОНЕТЫ", "30", Color("#ffd45e"))
	ui_labels["depth"] = _make_stat(stats, "ГЛУБИНА", "0 м", Color("#c7d4ff"))
	ui_labels["gems"] = _make_stat(stats, "САМОЦВЕТЫ", "0", Color("#6fe4ef"))
	ui_labels["relics"] = _make_stat(stats, "РЕЛИКВИИ", "0 / 8", Color("#d7a7ff"))
	ui_labels["rebirths"] = _make_stat(stats, "РЕБЁРСЫ", "0", Color("#ffd1a8"))
	music_button = _make_button("♫ МУЗЫКА", true)
	music_button.custom_minimum_size = Vector2(92, 38)
	music_button.pressed.connect(_toggle_music)
	stats.add_child(music_button)

	var goal_box := _make_panel(canvas_root, Vector2(830, 16), Vector2(230, 68), Color("#4b3c22"), Color("#e7bd58"))
	var goal_column := VBoxContainer.new()
	goal_column.add_theme_constant_override("separation", 1)
	goal_box.add_child(goal_column)
	var goal_caption := Label.new()
	goal_caption.text = "ТЕКУЩАЯ ЦЕЛЬ"
	goal_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_caption.add_theme_color_override("font_color", Color("#f5d47b"))
	goal_caption.add_theme_font_size_override("font_size", 11)
	goal_column.add_child(goal_caption)
	var goal_label := Label.new()
	goal_label.text = "КОПАЙ ДО 25 М"
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label.add_theme_color_override("font_color", Color("#fff4cd"))
	goal_label.add_theme_font_size_override("font_size", 20)
	goal_column.add_child(goal_label)
	ui_labels["goal"] = goal_label
	var hp_label := Label.new()
	hp_label.text = "♥ 120 / 120"
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.add_theme_color_override("font_color", Color("#ffaaa0"))
	hp_label.add_theme_font_size_override("font_size", 11)
	goal_column.add_child(hp_label)
	ui_labels["player_hp"] = hp_label
	var biome_label := Label.new()
	biome_label.text = "🌱 Луга"
	biome_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	biome_label.add_theme_color_override("font_color", Color("#c0d5df"))
	biome_label.position = Vector2(500, 92)
	biome_label.size = Vector2(240, 26)
	biome_label.add_theme_font_size_override("font_size", 14)
	canvas_root.add_child(biome_label)
	ui_labels["biome"] = biome_label

	event_panel = PanelContainer.new()
	event_panel.name = "GeologyEventPanel"
	event_panel.position = Vector2(500.0, 126.0)
	event_panel.size = Vector2(350.0, 112.0)
	event_panel.custom_minimum_size = Vector2(350.0, 112.0)
	event_panel.add_theme_stylebox_override("panel", _panel_style(Color("#30294a"), Color("#e1b85e"), 2, 10))
	canvas_root.add_child(event_panel)
	var event_margin := MarginContainer.new()
	for margin_name in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		event_margin.add_theme_constant_override(margin_name, 9)
	event_panel.add_child(event_margin)
	var event_column := VBoxContainer.new()
	event_column.add_theme_constant_override("separation", 3)
	event_margin.add_child(event_column)
	event_title_label = Label.new()
	event_title_label.add_theme_color_override("font_color", Color("#ffe08a"))
	event_title_label.add_theme_font_size_override("font_size", 14)
	event_column.add_child(event_title_label)
	event_detail_label = Label.new()
	event_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_detail_label.add_theme_color_override("font_color", Color("#e3ddf5"))
	event_detail_label.add_theme_font_size_override("font_size", 10)
	event_column.add_child(event_detail_label)
	event_claim_button = _make_button("ЗАБРАТЬ НАГРАДУ", true)
	event_claim_button.pressed.connect(_claim_current_mine_event)
	event_column.add_child(event_claim_button)
	event_panel.visible = false

	incident_panel = PanelContainer.new()
	incident_panel.name = "MineIncidentPanel"
	incident_panel.position = Vector2(500.0, 246.0)
	incident_panel.size = Vector2(350.0, 124.0)
	incident_panel.custom_minimum_size = Vector2(350.0, 124.0)
	incident_panel.add_theme_stylebox_override("panel", _panel_style(Color("#3a3025"), Color("#d58e52"), 2, 10))
	canvas_root.add_child(incident_panel)
	var incident_margin := MarginContainer.new()
	for margin_name in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		incident_margin.add_theme_constant_override(margin_name, 9)
	incident_panel.add_child(incident_margin)
	var incident_column := VBoxContainer.new()
	incident_column.add_theme_constant_override("separation", 3)
	incident_margin.add_child(incident_column)
	incident_title_label = Label.new()
	incident_title_label.add_theme_color_override("font_color", Color("#ffe1a2"))
	incident_title_label.add_theme_font_size_override("font_size", 14)
	incident_column.add_child(incident_title_label)
	incident_detail_label = Label.new()
	incident_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	incident_detail_label.add_theme_color_override("font_color", Color("#f0dfca"))
	incident_detail_label.add_theme_font_size_override("font_size", 10)
	incident_column.add_child(incident_detail_label)
	incident_action_button = _make_button("ДЕЙСТВИЕ", true)
	incident_action_button.pressed.connect(_resolve_mine_incident)
	incident_column.add_child(incident_action_button)
	incident_panel.visible = false

	var side := PanelContainer.new()
	side.name = "SidePanel"
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_top = 0.0
	side.anchor_bottom = 1.0
	side.offset_left = -430
	side.offset_right = -14
	side.offset_top = 16
	side.offset_bottom = -112
	side.custom_minimum_size.x = 416
	side.add_theme_stylebox_override("panel", _panel_style(Color("#1d2943"), Color("#5e789d"), 2, 10))
	canvas_root.add_child(side)
	var side_margin := MarginContainer.new()
	for margin_name in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		side_margin.add_theme_constant_override(margin_name, 8)
	side.add_child(side_margin)
	var side_column := VBoxContainer.new()
	side_column.add_theme_constant_override("separation", 8)
	side_margin.add_child(side_column)
	side_title = Label.new()
	side_title.text = "ЛАВКА КАПИБАР"
	side_title.add_theme_color_override("font_color", Color("#ffe38a"))
	side_title.add_theme_font_size_override("font_size", 19)
	side_column.add_child(side_title)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 7)
	side_column.add_child(tab_row)
	skills_tab_button = _make_button("НАВЫКИ", true)
	skills_tab_button.pressed.connect(_show_tab.bind("skills"))
	tab_row.add_child(skills_tab_button)
	workers_tab_button = _make_button("КАПИБАРЫ", true)
	workers_tab_button.pressed.connect(_show_tab.bind("workers"))
	tab_row.add_child(workers_tab_button)
	site_tab_button = _make_button("ШАХТА", true)
	site_tab_button.pressed.connect(_show_tab.bind("site"))
	tab_row.add_child(site_tab_button)
	var secondary_tab_row := HBoxContainer.new()
	secondary_tab_row.add_theme_constant_override("separation", 7)
	side_column.add_child(secondary_tab_row)
	forge_tab_button = _make_button("КУЗНИЦА", true)
	forge_tab_button.pressed.connect(_show_tab.bind("forge"))
	secondary_tab_row.add_child(forge_tab_button)
	expedition_tab_button = _make_button("ПОХОДЫ", true)
	expedition_tab_button.pressed.connect(_show_tab.bind("expeditions"))
	secondary_tab_row.add_child(expedition_tab_button)
	base_tab_button = _make_button("БАЗА", true)
	base_tab_button.pressed.connect(_show_tab.bind("base"))
	secondary_tab_row.add_child(base_tab_button)
	var line := HSeparator.new()
	side_column.add_child(line)
	skill_scroll = ScrollContainer.new()
	skill_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skill_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_column.add_child(skill_scroll)
	skill_page = VBoxContainer.new()
	skill_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_page.add_theme_constant_override("separation", 7)
	skill_scroll.add_child(skill_page)
	worker_scroll = ScrollContainer.new()
	worker_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	worker_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_column.add_child(worker_scroll)
	worker_page = VBoxContainer.new()
	worker_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	worker_page.add_theme_constant_override("separation", 8)
	worker_scroll.add_child(worker_page)
	forge_scroll = ScrollContainer.new()
	forge_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	forge_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_column.add_child(forge_scroll)
	forge_page = VBoxContainer.new()
	forge_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forge_page.add_theme_constant_override("separation", 8)
	forge_scroll.add_child(forge_page)
	expedition_scroll = ScrollContainer.new()
	expedition_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	expedition_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_column.add_child(expedition_scroll)
	expedition_page = VBoxContainer.new()
	expedition_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	expedition_page.add_theme_constant_override("separation", 8)
	expedition_scroll.add_child(expedition_page)
	base_scroll = ScrollContainer.new()
	base_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	base_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_column.add_child(base_scroll)
	base_page = VBoxContainer.new()
	base_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_page.add_theme_constant_override("separation", 8)
	base_scroll.add_child(base_page)
	site_scroll = ScrollContainer.new()
	site_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	site_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_column.add_child(site_scroll)
	site_page = VBoxContainer.new()
	site_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	site_page.add_theme_constant_override("separation", 8)
	site_scroll.add_child(site_page)
	_build_skill_page()
	_build_worker_page()
	_build_forge_page()
	_build_expedition_page()
	_build_base_page()
	_build_site_page()
	_show_tab("workers")

	var action_panel := PanelContainer.new()
	action_panel.name = "BottomActionPanel"
	action_panel.anchor_left = 0.0
	action_panel.anchor_right = 0.0
	action_panel.anchor_top = 1.0
	action_panel.anchor_bottom = 1.0
	action_panel.offset_left = 260 if OS.has_feature("android") else 18
	action_panel.offset_right = 1146
	action_panel.offset_top = -88
	action_panel.offset_bottom = -14
	action_panel.add_theme_stylebox_override("panel", _panel_style(Color("#30285b"), Color("#9b83d4"), 2, 10))
	canvas_root.add_child(action_panel)
	var action_margin := MarginContainer.new()
	for margin_name in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		action_margin.add_theme_constant_override(margin_name, 8)
	action_panel.add_child(action_margin)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 9)
	action_margin.add_child(action_row)
	var giant_button := _make_button("🦫 ГИГАНТ", false)
	giant_button.pressed.connect(_activate_giant)
	action_row.add_child(giant_button)
	ui_buttons["giant"] = giant_button
	var fever_button := _make_button("🤑 ЛИХОРАДКА", false)
	fever_button.pressed.connect(_activate_fever)
	action_row.add_child(fever_button)
	ui_buttons["fever"] = fever_button
	var rebirth_button := _make_button("♻️ РЕБЁРС", false)
	rebirth_button.pressed.connect(_do_rebirth)
	action_row.add_child(rebirth_button)
	ui_buttons["rebirth"] = rebirth_button
	var reset_button := _make_button("↺ НОВАЯ ЯМА", false)
	reset_button.pressed.connect(_confirm_reset)
	action_row.add_child(reset_button)
	ui_buttons["reset"] = reset_button
	camera_view_button = _make_button("⬆ ПОВЕРХНОСТЬ", true)
	camera_view_button.pressed.connect(_toggle_camera_view)
	action_row.add_child(camera_view_button)
	mine_prev_button = _make_button("◀ ШАХТА", true)
	mine_prev_button.pressed.connect(_cycle_mine_site.bind(-1))
	action_row.add_child(mine_prev_button)
	mine_next_button = _make_button("ШАХТА ▶", true)
	mine_next_button.pressed.connect(_cycle_mine_site.bind(1))
	action_row.add_child(mine_next_button)
	mine_new_button = _make_button("+ НОВАЯ ЯМА", true)
	mine_new_button.pressed.connect(_start_new_mine_placement)
	action_row.add_child(mine_new_button)
	ui_buttons["view"] = camera_view_button
	ui_buttons["mine_prev"] = mine_prev_button
	ui_buttons["mine_next"] = mine_next_button
	ui_buttons["mine_new"] = mine_new_button

	status_label = Label.new()
	status_label.text = "Кликай по блокам, чтобы отправить капибару добывать!"
	status_label.position = Vector2(22, 132)
	status_label.size = Vector2(470, 28)
	status_label.add_theme_color_override("font_color", Color("#fff4c9"))
	status_label.add_theme_font_size_override("font_size", 13)
	canvas_root.add_child(status_label)
	var hint := Label.new()
	hint.text = "ЛКМ — добывать  ·  ПКМ — вращать  ·  СКМ — высота  ·  Колесо — зум  ·  PgUp/PgDn — разрез  ·  Home — автообзор"
	if OS.has_feature("android") or OS.has_feature("ios"):
		hint.text = "Коснись блока — добыча  ·  Проведи пальцем — вращение  ·  Кнопки слева — камера и кирка"
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 18
	hint.offset_right = -444
	hint.offset_top = -108
	hint.offset_bottom = -88
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Color("#b6bfdc"))
	hint.add_theme_font_size_override("font_size", 11)
	canvas_root.add_child(hint)
	_create_mobile_controls()
	confirmation_dialog = ConfirmationDialog.new()
	confirmation_dialog.title = "Новая шахта"
	confirmation_dialog.dialog_text = "Полностью сбросить прогресс? Это действие нельзя отменить."
	confirmation_dialog.confirmed.connect(_reset_pit)
	canvas_root.add_child(confirmation_dialog)


func _make_panel(parent: Control, pos: Vector2, size: Vector2, bg: Color, border: Color) -> MarginContainer:
	var panel := PanelContainer.new()
	panel.position = pos
	panel.size = size
	panel.custom_minimum_size = size
	panel.add_theme_stylebox_override("panel", _panel_style(bg, border, 2, 12))
	parent.add_child(panel)
	var margin := MarginContainer.new()
	for margin_name in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(margin_name, 12)
	panel.add_child(margin)
	return margin


func _panel_style(bg: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_blend = true
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0, 0, 0, 0.3)
	style.shadow_size = 9
	return style


func _make_stat(parent: HBoxContainer, title: String, value: String, tint: Color) -> Label:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	parent.add_child(column)
	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_color_override("font_color", Color("#9ca6cf"))
	title_label.add_theme_font_size_override("font_size", 10)
	column.add_child(title_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_color_override("font_color", tint)
	value_label.add_theme_font_size_override("font_size", 20)
	column.add_child(value_label)
	return value_label


func _button_texture_style(texture: Texture2D, tint: Color) -> StyleBox:
	if texture == null:
		return _panel_style(Color("#f0ca65"), Color("#fff1b0"), 1, 7)
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.modulate_color = tint
	style.texture_margin_left = 10.0
	style.texture_margin_right = 10.0
	style.texture_margin_top = 9.0
	style.texture_margin_bottom = 9.0
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	return style


func _make_button(text_value: String, compact: bool) -> Button:
	var button := Button.new()
	button.text = text_value
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 38 if compact else 46)
	button.add_theme_font_size_override("font_size", 12 if compact else 13)
	button.add_theme_color_override("font_color", Color("#f4e9d1"))
	button.add_theme_color_override("font_hover_color", Color("#ffe29a"))
	button.add_theme_color_override("font_pressed_color", Color("#ffffff"))
	button.add_theme_color_override("font_disabled_color", Color("#8f9ab0"))

	var normal := _panel_style(Color("#263754"), Color("#657da1"), 2, 8)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.22)
	normal.shadow_size = 3
	normal.content_margin_left = 9
	normal.content_margin_right = 9
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#344b6b")
	hover.border_color = Color("#e2c16b")
	hover.shadow_size = 5

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#18243b")
	pressed.border_color = Color("#efcf7a")

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("#242d42")
	disabled.border_color = Color("#3e4a61")

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", normal)
	return button

func _make_card(parent: VBoxContainer, title_text: String, detail_text: String) -> HBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_style(Color("#293a58"), Color("#607999"), 1, 8))
	parent.add_child(card)
	var margin := MarginContainer.new()
	for margin_name in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(margin_name, 8)
	card.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	margin.add_child(row)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(labels)
	var title := Label.new()
	title.text = title_text
	title.add_theme_color_override("font_color", Color("#ffe39b"))
	title.add_theme_font_size_override("font_size", 13)
	labels.add_child(title)
	var detail := Label.new()
	detail.text = detail_text
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_color_override("font_color", Color("#ded7ff"))
	detail.add_theme_font_size_override("font_size", 10)
	labels.add_child(detail)
	return row


func _build_skill_page() -> void:
	for child in skill_page.get_children():
		child.queue_free()
	skill_buttons.clear()
	var header := Label.new()
	header.text = "МОНЕТЫ — развитие добычи"
	header.add_theme_color_override("font_color", Color("#ffd45e"))
	header.add_theme_font_size_override("font_size", 13)
	skill_page.add_child(header)
	for skill in SKILLS:
		var id := str(skill["id"])
		if id == "thunder":
			var gem_header := Label.new()
			gem_header.text = "САМОЦВЕТЫ — особые способности"
			gem_header.add_theme_color_override("font_color", Color("#6fe4ef"))
			gem_header.add_theme_font_size_override("font_size", 13)
			skill_page.add_child(gem_header)
		var row := _make_card(skill_page, "%s %s" % [str(skill["icon"]), str(skill["name"])], str(skill["desc"]))
		var right := VBoxContainer.new()
		right.custom_minimum_size.x = 92
		row.add_child(right)
		var level_label := Label.new()
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_label.add_theme_color_override("font_color", Color("#cbd2f0"))
		level_label.add_theme_font_size_override("font_size", 10)
		right.add_child(level_label)
		var buy_button := _make_button("КУПИТЬ", true)
		buy_button.custom_minimum_size.x = 90
		buy_button.pressed.connect(_buy_skill.bind(id))
		right.add_child(buy_button)
		skill_buttons[id] = {"button": buy_button, "level": level_label}


func _build_worker_page() -> void:
	for child in worker_page.get_children():
		child.queue_free()
	worker_hire_buttons.clear()
	worker_upgrade_buttons.clear()
	var intro := Label.new()
	intro.text = "У каждой нанятой капибары свой характер. Трудолюбивые работают быстрее, силачи бьют сильнее, удачливые повышают доход. Резервная бригада тоже учитывает характеры."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("#b8c3e2"))
	worker_page.add_child(intro)
	for worker_type in WORKER_TYPES:
		var id := str(worker_type["id"])
		var row := _make_card(worker_page, "%s %s" % [str(worker_type["icon"]), str(worker_type["name"])], "Базовый урон %.1f · скорость %.2f" % [float(worker_type["damage"]), float(worker_type["rate"])])
		var right := VBoxContainer.new()
		right.custom_minimum_size.x = 112
		row.add_child(right)
		var count_label := Label.new()
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count_label.add_theme_color_override("font_color", Color("#d4d9ef"))
		count_label.add_theme_font_size_override("font_size", 10)
		right.add_child(count_label)
		var hire := _make_button("НАНЯТЬ", true)
		hire.custom_minimum_size.x = 108
		hire.pressed.connect(_hire_worker.bind(id))
		right.add_child(hire)
		var upgrade := _make_button("УЛУЧШИТЬ", true)
		upgrade.custom_minimum_size.x = 108
		upgrade.pressed.connect(_upgrade_worker.bind(id))
		right.add_child(upgrade)
		worker_hire_buttons[id] = {"button": hire, "count": count_label}
		worker_upgrade_buttons[id] = upgrade
	var max_label := Label.new()
	max_label.text = "Всего в бригаде: %d · На площадке: %d / %d" % [_total_workers(), workers.size(), MAX_VISIBLE_WORKERS]
	max_label.name = "WorkerLimitLabel"
	max_label.add_theme_color_override("font_color", Color("#ffd45e"))
	worker_page.add_child(max_label)


func _build_forge_page() -> void:
	for child in forge_page.get_children():
		child.queue_free()
	forge_buttons.clear()
	var intro := Label.new()
	intro.text = "Куй постоянные улучшения. Рецепты усиливают кирку, бригаду и поиск редких жил. Чертежи можно найти в тайных комнатах и экспедициях."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("#b8c3e2"))
	forge_page.add_child(intro)
	var blueprint_label := Label.new()
	blueprint_label.name = "ForgeBlueprintLabel"
	blueprint_label.add_theme_color_override("font_color", Color("#e6c4ff"))
	forge_page.add_child(blueprint_label)
	for recipe in FORGE_RECIPES:
		var id := str(recipe["id"])
		var row := _make_card(forge_page, "%s %s" % [str(recipe["icon"]), str(recipe["name"])], str(recipe["desc"]))
		var right := VBoxContainer.new()
		right.custom_minimum_size.x = 112
		row.add_child(right)
		var level_label := Label.new()
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_label.add_theme_color_override("font_color", Color("#d4d9ef"))
		level_label.add_theme_font_size_override("font_size", 10)
		right.add_child(level_label)
		var cost_label := Label.new()
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.add_theme_color_override("font_color", Color("#b8c3e2"))
		cost_label.add_theme_font_size_override("font_size", 9)
		right.add_child(cost_label)
		var craft := _make_button("КОВАТЬ", true)
		craft.custom_minimum_size.x = 108
		craft.pressed.connect(_craft_forge_item.bind(id))
		right.add_child(craft)
		forge_buttons[id] = {"button": craft, "level": level_label, "cost": cost_label}


func _build_expedition_page() -> void:
	for child in expedition_page.get_children():
		child.queue_free()
	var intro := Label.new()
	intro.text = "Отправь группу капибар в случайную часть подземелья. Они вернутся с монетами, самоцветами и иногда с редкими чертежами. Чем больше бригада, тем ценнее добыча."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("#b8c3e2"))
	expedition_page.add_child(intro)
	var reward_hint := Label.new()
	reward_hint.text = "Риск: команда будет занята около 45 секунд. Награда зависит от размера бригады и глубины шахты."
	reward_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_hint.add_theme_color_override("font_color", Color("#d4b97b"))
	expedition_page.add_child(reward_hint)
	expedition_status_label = Label.new()
	expedition_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	expedition_status_label.add_theme_color_override("font_color", Color("#d5e8ff"))
	expedition_page.add_child(expedition_status_label)
	expedition_button = _make_button("ОТПРАВИТЬ ЭКСПЕДИЦИЮ", false)
	expedition_button.pressed.connect(_start_expedition)
	expedition_page.add_child(expedition_button)
	var stats := Label.new()
	stats.name = "ExpeditionStats"
	stats.add_theme_color_override("font_color", Color("#b8c3e2"))
	expedition_page.add_child(stats)


func _show_tab(tab: String) -> void:
	active_tab = tab
	var show_skills := tab == "skills"
	var show_workers := tab == "workers"
	var show_forge := tab == "forge"
	var show_expeditions := tab == "expeditions"
	var show_base := tab == "base"
	var show_site := tab == "site"
	skill_scroll.visible = show_skills
	worker_scroll.visible = show_workers
	forge_scroll.visible = show_forge
	expedition_scroll.visible = show_expeditions
	base_scroll.visible = show_base
	site_scroll.visible = show_site
	side_title.text = "НАВЫКИ И МАГИЯ" if show_skills else ("БРИГАДА КАПИБАР" if show_workers else ("КУЗНИЦА" if show_forge else ("ЭКСПЕДИЦИИ" if show_expeditions else ("ИНФРАСТРУКТУРА ШАХТЫ" if show_site else "ПОСЕЛЕНИЕ КАПИБАР"))))
	skills_tab_button.disabled = show_skills
	workers_tab_button.disabled = show_workers
	forge_tab_button.disabled = show_forge
	expedition_tab_button.disabled = show_expeditions
	base_tab_button.disabled = show_base
	site_tab_button.disabled = show_site
	_refresh_ui()

func _skill_cost(skill: Dictionary) -> int:
	return int(ceil(float(skill["base"]) * pow(float(skill["growth"]), float(_skill_level(str(skill["id"]))))))


func _worker_hire_cost(worker_type: Dictionary) -> int:
	var level := _worker_count(str(worker_type["id"]))
	var discount := pow(0.97, float(_skill_level("disc")))
	return int(ceil(float(worker_type["base"]) * pow(1.22, float(level)) * discount))


func _worker_upgrade_cost(worker_type: Dictionary) -> int:
	return int(ceil(float(worker_type["base"]) * 4.0 * pow(1.6, float(_worker_upgrade_level(str(worker_type["id"]))))))


func _goal_depth() -> int:
	var index := int(state["goal_index"])
	if index < GOALS.size():
		return GOALS[index]
	return GOALS[GOALS.size() - 1] + (index - GOALS.size() + 1) * 100


func _refresh_ui() -> void:
	if ui_labels.is_empty():
		return
	var relic_count := 0
	for flag in state["relics"]:
		if bool(flag):
			relic_count += 1
	ui_labels["coins"].text = _format_number(int(state["coins"]))
	ui_labels["depth"].text = "%d м" % int(state["max_depth"])
	ui_labels["gems"].text = _format_number(int(state["gems"]))
	ui_labels["relics"].text = "%d / 8" % relic_count
	ui_labels["rebirths"].text = str(state["rebirths"])
	if ui_labels.has("player_hp"):
		ui_labels["player_hp"].text = "%d / %d" % [int(round(player_hp)), int(round(player_max_hp))]
	var target := _goal_depth()
	ui_labels["goal"].text = "ЦЕЛЬ %d М  ·  %d%%" % [target, int(clampf(float(state["max_depth"]) / float(target) * 100.0, 0.0, 100.0))]
	ui_labels["biome"].text = str(BIOMES[_biome_index(int(current_average_depth))]["name"])
	for skill in SKILLS:
		var id := str(skill["id"])
		var widgets: Dictionary = skill_buttons.get(id, {})
		if widgets.is_empty():
			continue
		var level := _skill_level(id)
		var max_level := int(skill["max"])
		var cost := _skill_cost(skill)
		var button: Button = widgets["button"]
		button.text = "МАКС" if level >= max_level else "%s %s" % ["💰" if skill["currency"] == "coins" else "💎", _format_number(cost)]
		button.disabled = level >= max_level or int(state[str(skill["currency"])]) < cost
		(widgets["level"] as Label).text = "%d / %d" % [level, max_level]
	for worker_type in WORKER_TYPES:
		var id := str(worker_type["id"])
		var count := _worker_count(id)
		var hire_cost := _worker_hire_cost(worker_type)
		var upgrade_cost := _worker_upgrade_cost(worker_type)
		var hire_widgets: Dictionary = worker_hire_buttons.get(id, {})
		if not hire_widgets.is_empty():
			(hire_widgets["count"] as Label).text = "×%d · ур.%d\n%s" % [count, _worker_upgrade_level(id) + 1, _worker_trait_summary(id)]
			var hire_button: Button = hire_widgets["button"]
			hire_button.text = "НАЙМ · %s" % _format_number(hire_cost)
			hire_button.disabled = int(state["coins"]) < hire_cost
		var upgrade_button: Button = worker_upgrade_buttons.get(id) as Button
		upgrade_button.text = "УЛУЧШ. · %s" % _format_number(upgrade_cost)
		upgrade_button.disabled = count <= 0 or int(state["coins"]) < upgrade_cost
	if worker_page != null and worker_page.has_node("WorkerLimitLabel"):
		(worker_page.get_node("WorkerLimitLabel") as Label).text = "Всего в бригаде: %d · На площадке: %d / %d" % [_total_workers(), workers.size(), MAX_VISIBLE_WORKERS]
	for recipe in FORGE_RECIPES:
		var id := str(recipe["id"])
		var widgets: Dictionary = forge_buttons.get(id, {})
		if widgets.is_empty():
			continue
		var level := _forge_level(id)
		var cost := _forge_cost(recipe)
		var price_text := "💰 %s\n💎 %d" % [_format_number(int(cost["coins"])), int(cost["gems"])]
		if int(recipe["blueprints"]) > 0 and level == 0:
			price_text += "\n📜 %d" % int(recipe["blueprints"])
		(widgets["level"] as Label).text = "УР. %d" % level
		(widgets["cost"] as Label).text = price_text
		var forge_button: Button = widgets["button"]
		forge_button.text = "МАКС" if level >= 10 else "КОВАТЬ"
		forge_button.disabled = level >= 10 or int(state["coins"]) < int(cost["coins"]) or int(state["gems"]) < int(cost["gems"]) or (level == 0 and int(recipe["blueprints"]) > int(state.get("forge_blueprints", 0)))
	if forge_page != null and forge_page.has_node("ForgeBlueprintLabel"):
		(forge_page.get_node("ForgeBlueprintLabel") as Label).text = "Чертежи: %d 📜" % int(state.get("forge_blueprints", 0))
	if expedition_status_label != null:
		if bool(state.get("expedition_active", false)):
			expedition_status_label.text = "Экспедиция в пути… Осталось %.0f сек.\nСила группы: %d" % [float(state["expedition_time"]), int(state["expedition_power"])]
		else:
			expedition_status_label.text = "Готовы к походу: %d капибар. Стоимость: %s монет." % [_total_workers(), _format_number(_expedition_cost())]
	if expedition_button != null:
		expedition_button.disabled = bool(state.get("expedition_active", false)) or _total_workers() < 3 or int(state["coins"]) < _expedition_cost()
		expedition_button.text = "В ЭКСПЕДИЦИИ…" if bool(state.get("expedition_active", false)) else "ОТПРАВИТЬ · %s 💰" % _format_number(_expedition_cost())
	if expedition_page != null and expedition_page.has_node("ExpeditionStats"):
		(expedition_page.get_node("ExpeditionStats") as Label).text = "Завершено экспедиций: %d" % int(state.get("expedition_runs", 0))
	_refresh_base_building_ui()
	_refresh_site_building_ui()
	# _show_tab() может обновить навыки до того, как нижняя панель действий создана.
	if ui_buttons.has("giant") and ui_buttons.has("fever") and ui_buttons.has("rebirth"):
		ui_buttons["giant"].disabled = _skill_level("giant") <= 0 or _is_giant() or float(state["giant_cd"]) > 0.0
		ui_buttons["fever"].disabled = _skill_level("fever") <= 0 or _is_fever() or float(state["fever_cd"]) > 0.0
		ui_buttons["rebirth"].disabled = _global_max_depth() < REBIRTH_DEPTH or int(state["gems"]) < _rebirth_cost()
		ui_buttons["giant"].text = "🦫 %.0f С" % float(state["giant_time"]) if _is_giant() else ("🦫 %.0f С" % float(state["giant_cd"]) if float(state["giant_cd"]) > 0.0 else "🦫 ГИГАНТ")
		ui_buttons["fever"].text = "🤑 %.0f С" % float(state["fever_time"]) if _is_fever() else ("🤑 %.0f С" % float(state["fever_cd"]) if float(state["fever_cd"]) > 0.0 else "🤑 ЛИХОРАДКА")
		ui_buttons["rebirth"].text = "♻️ РЕБЁРС · %d 💎" % _rebirth_cost()
	_refresh_mine_controls()
	_refresh_mine_event_ui()
	_refresh_mine_incident_ui()


func _format_number(value: int) -> String:
	if value >= 1000000000:
		return "%.1fB" % (float(value) / 1000000000.0)
	if value >= 1000000:
		return "%.1fM" % (float(value) / 1000000.0)
	if value >= 10000:
		return "%.1fK" % (float(value) / 1000.0)
	return str(value)


func _input(event: InputEvent) -> void:
	if not gameplay_started:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _is_over_ui(touch.position):
				return
			touch_active = true
			touch_dragging = false
			touch_start_position = touch.position
			touch_last_position = touch.position
			get_viewport().set_input_as_handled()
		else:
			if touch_active:
				if not touch_dragging:
					_handle_world_click(touch.position)
				touch_active = false
				touch_dragging = false
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if touch_active:
			var movement := drag.position - touch_start_position
			if not touch_dragging and movement.length() > 16.0:
				touch_dragging = true
			if touch_dragging:
				var delta_touch := drag.position - touch_last_position
				camera_angle -= delta_touch.x * 0.006
				camera_pitch = clampf(camera_pitch + delta_touch.y * 0.0035, 0.32, 1.32)
				touch_last_position = drag.position
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			camera_dragging = mouse_event.pressed
			last_mouse = mouse_event.position
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_MIDDLE:
			camera_pan_dragging = mouse_event.pressed
			last_mouse = mouse_event.position
			if mouse_event.pressed:
				camera_auto_follow = false
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_event.pressed:
			camera_auto_zoom = false
			camera_distance = clampf(camera_distance - 1.6, 10.0, 180.0)
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_event.pressed:
			camera_auto_zoom = false
			camera_distance = clampf(camera_distance + 1.6, 10.0, 180.0)
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if camera_view_mode == "surface":
				if mouse_event.pressed:
					if _is_over_ui(mouse_event.position):
						return
					camera_left_pan_dragging = true
					camera_left_pan_moved = false
					camera_left_pan_start = mouse_event.position
					last_mouse = mouse_event.position
					camera_auto_follow = false
					camera_auto_zoom = false
				else:
					if camera_left_pan_dragging:
						camera_left_pan_dragging = false
						if not camera_left_pan_moved:
							_handle_world_click(mouse_event.position)
						camera_left_pan_moved = false
				get_viewport().set_input_as_handled()
			else:
				if mouse_event.pressed:
					if _is_over_ui(mouse_event.position):
						return
					_handle_world_click(mouse_event.position)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var delta_mouse := motion.position - last_mouse
		if camera_dragging:
			camera_angle -= delta_mouse.x * 0.006
			camera_pitch = clampf(camera_pitch + delta_mouse.y * 0.0035, 0.32, 1.32)
			last_mouse = motion.position
		elif camera_pan_dragging or camera_left_pan_dragging:
			if camera_left_pan_dragging and motion.position.distance_to(camera_left_pan_start) > 4.0:
				camera_left_pan_moved = true
			camera_auto_follow = false
			var pan_scale := camera_distance * 0.0022
			var camera_right := Vector3(cos(camera_angle), 0.0, -sin(camera_angle))
			var camera_forward := Vector3(sin(camera_angle), 0.0, cos(camera_angle))
			var world_pan := -camera_right * delta_mouse.x * pan_scale + camera_forward * delta_mouse.y * pan_scale
			camera_focus_world += Vector2(world_pan.x, world_pan.z)
			camera_focus_world.x = clampf(camera_focus_world.x, -4500.0, 4500.0)
			camera_focus_world.y = clampf(camera_focus_world.y, -4500.0, 4500.0)
			if camera_view_mode == "underground":
				camera_focus_depth = clampf(
					camera_focus_depth + delta_mouse.y * camera_distance * 0.0024,
					-2.0,
					float(_visual_depth_units(_deepest_column())) + 6.0
				)
			last_mouse = motion.position
	elif event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_SPACE:
			_mine_random_column()
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_PAGEUP:
			camera_auto_follow = false
			camera_focus_depth = maxf(-2.0, camera_focus_depth - 1.5)
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_PAGEDOWN:
			camera_auto_follow = false
			camera_focus_depth = minf(float(_visual_depth_units(_deepest_column())) + 6.0, camera_focus_depth + 1.5)
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_HOME:
			camera_view_mode = "underground"
			camera_focus_world = Vector2.ZERO
			camera_auto_follow = true
			camera_auto_zoom = true
			camera_cutaway_enabled = true
			camera_last_cutaway_edge = -1
			_refresh_cutaway_visibility()
			_refresh_mine_controls()
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_V:
			_toggle_camera_view()
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_N:
			_start_new_mine_placement()
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_TAB:
			_cycle_mine_site(1)
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_C:
			camera_cutaway_enabled = not camera_cutaway_enabled
			camera_last_cutaway_edge = -1
			_refresh_cutaway_visibility()
			status_label.text = "Вертикальный разрез: %s" % ("включён" if camera_cutaway_enabled else "выключен")
			status_timer = 2.0
			get_viewport().set_input_as_handled()
		elif key_event.keycode in [KEY_W, KEY_UP, KEY_S, KEY_DOWN, KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
			if camera_view_mode == "surface" or key_event.shift_pressed:
				_pan_camera_by_keys(key_event.keycode)
			else:
				_move_target_by_key(key_event.keycode)
			get_viewport().set_input_as_handled()

func _is_over_ui(position: Vector2) -> bool:
	var viewport_size := get_viewport().get_visible_rect().size
	if is_instance_valid(mobile_controls_root) and mobile_controls_root.visible and mobile_controls_root.get_global_rect().has_point(position):
		return true
	if is_instance_valid(event_panel) and event_panel.visible and event_panel.get_global_rect().has_point(position):
		return true
	return position.x > viewport_size.x - 440.0 or position.y > viewport_size.y - 112.0 or (position.y < 112.0 and position.x < 1100.0)


func _move_target_by_key(keycode: int) -> void:
	var direction := Vector2i.ZERO
	if keycode in [KEY_W, KEY_UP]:
		direction.y = -1
	elif keycode in [KEY_S, KEY_DOWN]:
		direction.y = 1
	elif keycode in [KEY_A, KEY_LEFT]:
		direction.x = -1
	elif keycode in [KEY_D, KEY_RIGHT]:
		direction.x = 1
	target_cell.x = clampi(target_cell.x + direction.x, DIG_MIN, DIG_MAX)
	target_cell.y = clampi(target_cell.y + direction.y, DIG_MIN, DIG_MAX)
	_select_target(target_cell.x, target_cell.y, true)


func _handle_world_click(mouse_position: Vector2) -> void:
	var ray_origin := camera.project_ray_origin(mouse_position)
	var ray_direction := camera.project_ray_normal(mouse_position)
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * 900.0)
	query.collide_with_areas = true
	query.collision_mask = 0xFFFFFFFF
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit["collider"]
	if collider is Node and (collider as Node).has_meta("mine_drop_id"):
		_collect_drop_by_id(int((collider as Node).get_meta("mine_drop_id")), true)
		return
	if collider is Node and (collider as Node).has_meta("mine_site_id"):
		_load_mine_site(str((collider as Node).get_meta("mine_site_id")))
		return
	if collider is Node and (collider as Node).has_meta("secret_room_id"):
		_open_secret_room(int((collider as Node).get_meta("secret_room_id")))
	elif collider is Node and (collider as Node).has_meta("enemy_id"):
		_damage_enemy(int((collider as Node).get_meta("enemy_id")), int(round(_tap_power() * 4.0)))
	elif collider is Node and (collider as Node).has_meta("block_x"):
		var x := int((collider as Node).get_meta("block_x"))
		var z := int((collider as Node).get_meta("block_z"))
		if x >= DIG_MIN and x <= DIG_MAX and z >= DIG_MIN and z <= DIG_MAX:
			_select_target(x, z, true)
	elif collider is Node and (collider as Node).has_meta("world_map_ground"):
		var world_position: Vector3 = hit["position"]
		if mine_placement_mode:
			_create_new_mine_at(world_position)
		else:
			camera_auto_follow = false
			camera_auto_zoom = false
			camera_view_mode = "surface"
			camera_focus_depth = 0.0
			camera_focus_world = Vector2(
				world_position.x - world_root.position.x,
				world_position.z - world_root.position.z
			)
			_refresh_mine_controls()


func _mine_random_column() -> void:
	var x := rng.randi_range(DIG_MIN, DIG_MAX)
	var z := rng.randi_range(DIG_MIN, DIG_MAX)
	_select_target(x, z, true)


func _select_target(x: int, z: int, immediate_hit: bool) -> void:
	target_cell = Vector2i(x, z)
	var block := _top_block(x, z)
	if block.is_empty() or bool(block["ring"]):
		return
	player_target = _floor_position(x, z)
	is_player_moving = true
	is_player_mining = true
	player_mine_timer = 0.0
	status_label.text = "Капибара добывает колонну %d / %d" % [x, z]
	if immediate_hit:
		_player_hit_current()


func _player_hit_current() -> void:
	var block := _top_block(target_cell.x, target_cell.y)
	if block.is_empty() or bool(block["ring"]):
		return
	var damage := _tap_power()
	var crit_chance := 0.05 * float(_skill_level("crit"))
	if rng.randf() < crit_chance:
		damage *= 5.0
		_spawn_floater(_floor_position(target_cell.x, target_cell.y) + Vector3(0, 1.9, 0), "КРИТ! ×5", Color("#ffe45e"))
	_damage_block(Vector3i(target_cell.x, int(block["depth"]), target_cell.y), damage)
	_play_sfx("pick_hit")
	if rng.randf() < 0.04 * float(_skill_level("echo")):
		var follow_up := _top_block(target_cell.x, target_cell.y)
		if not follow_up.is_empty():
			_damage_block(Vector3i(target_cell.x, int(follow_up["depth"]), target_cell.y), damage * 0.65, true)


func _process(delta: float) -> void:
	if not gameplay_started:
		return
	_update_abilities(delta)
	_update_player(delta)
	_update_player_health(delta)
	_update_workers(delta)
	_update_virtual_workers(delta)
	_update_mine_economy(delta)
	_update_mine_events(delta)
	_update_mine_incidents(delta)
	_update_coin_combo(delta)
	_update_drops(delta)
	_update_enemies(delta)
	_update_capybara_combat(delta)
	_update_music_context(delta)
	_update_special_skills(delta)
	_update_camera(delta)
	_update_floaters(delta)
	_update_bolts(delta)
	_update_spawning(delta)
	_update_expedition(delta)
	autosave_timer += delta
	ui_timer += delta
	if ui_timer >= 0.25:
		ui_timer = 0.0
		_refresh_average_depth()
		_refresh_ui()
	if autosave_timer >= 4.0:
		autosave_timer = 0.0
		_save_game()
	if status_timer > 0.0:
		status_timer -= delta
	_update_animations()


func _update_abilities(delta: float) -> void:
	state["giant_time"] = maxf(0.0, float(state["giant_time"]) - delta)
	state["fever_time"] = maxf(0.0, float(state["fever_time"]) - delta)
	state["giant_cd"] = maxf(0.0, float(state["giant_cd"]) - delta)
	state["fever_cd"] = maxf(0.0, float(state["fever_cd"]) - delta)
	if is_instance_valid(player):
		var scale_value := 1.0 + (0.75 if _is_giant() else 0.0) + (0.035 * sin(Time.get_ticks_msec() * 0.01) if _is_giant() else 0.0)
		player.scale = Vector3.ONE * scale_value


func _update_player(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if is_player_moving:
		var desired := _floor_position(target_cell.x, target_cell.y)
		player_target = desired
		var before := player.position
		player.position = player.position.move_toward(player_target, 5.0 * delta)
		var movement := player.position - before
		if movement.length() > 0.001:
			player.rotation.y = atan2(-movement.z, movement.x)
		if player.position.distance_to(player_target) <= 0.08:
			player.position = player_target
			is_player_moving = false
	if is_player_mining:
		var floor_position := _floor_position(target_cell.x, target_cell.y)
		if not is_player_moving:
			player.position.y = lerpf(player.position.y, floor_position.y, clampf(delta * 12.0, 0.0, 1.0))
		player_mine_timer += delta
		var interval := maxf(0.12, 0.52 / _speed_multiplier())
		while player_mine_timer >= interval:
			player_mine_timer -= interval
			if _top_block(target_cell.x, target_cell.y).is_empty():
				is_player_mining = false
				break
			_player_hit_current()
	if is_instance_valid(player_arm):
		var activity := 0.75 if is_player_mining else 0.05
		player_arm.rotation.z = -0.48 + sin(Time.get_ticks_msec() * 0.014) * activity
	if is_instance_valid(player_body):
		var player_time := Time.get_ticks_msec() * 0.001
		player_body.position.y = 0.58 + (0.05 * sin(player_time * 10.0) if is_player_mining else 0.022 * sin(player_time * 2.1))
		player_body.rotation.z = -0.08 * sin(player_time * 10.0) if is_player_mining else 0.0
	for child in player.get_children():
		if child is MeshInstance3D and str(child.name) == "Leg":
			(child as MeshInstance3D).rotation.z = sin(Time.get_ticks_msec() * 0.012 + float(child.get_index())) * (0.24 if is_player_moving or is_player_mining else 0.02)


func _create_secret_room_node(room: Dictionary) -> void:
	var room_id := int(room["id"])
	if secret_room_nodes.has(room_id) and is_instance_valid(secret_room_nodes[room_id]):
		return
	var x := int(room["x"])
	var z := int(room["z"])
	var root := StaticBody3D.new()
	root.name = "SecretRoomChest_%d" % room_id
	root.set_meta("secret_room_id", room_id)
	# Chest floats a little above irregular voxel terraces so it is readable from the cutaway camera.
	# Светящийся маркер висит над открытым проёмом; это точка входа в комнату,
	# а не сундук, спрятанный за непрозрачной стеной глубокой колонны.
	root.position = Vector3(_grid_to_world(x), 0.92, _grid_to_world(z))
	root.scale = Vector3.ONE * 1.45
	var wood := _material(Color("#80512f"), 0.82)
	var gold := _material(Color("#f5c94f"), 0.25, 0.62)
	gold.emission_enabled = true
	gold.emission = Color("#6b4410")
	var dark_gold := _material(Color("#a97928"), 0.38, 0.5)
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.84
	base_mesh.bottom_radius = 0.96
	base_mesh.height = 0.16
	base_mesh.radial_segments = 8
	base.mesh = base_mesh
	base.position.y = 0.08
	base.material_override = _material(Color("#d5a33c"), 0.42, 0.35)
	root.add_child(base)
	_capybara_box(root, "ChestBody", Vector3(1.08, 0.62, 0.84), Vector3(0.0, 0.47, 0.0), wood)
	_capybara_box(root, "ChestLid", Vector3(1.18, 0.24, 0.94), Vector3(0.0, 0.88, 0.0), gold)
	_capybara_box(root, "ChestBand", Vector3(0.18, 0.86, 0.98), Vector3(0.0, 0.57, 0.0), dark_gold)
	_capybara_box(root, "ChestLock", Vector3(0.22, 0.27, 0.12), Vector3(0.0, 0.61, 0.50), gold)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.28, 1.12, 1.12)
	shape.shape = box
	shape.position.y = 0.62
	root.add_child(shape)
	var label := Label3D.new()
	label.text = "✨ ТАЙНЫЙ СУНДУК"
	label.font_size = 34
	label.pixel_size = 0.010
	label.outline_size = 7
	label.outline_modulate = Color("#1d1422")
	label.modulate = Color("#ffe38a")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position.y = 2.05
	root.add_child(label)
	var glow := OmniLight3D.new()
	glow.position.y = 1.15
	glow.light_color = Color("#ffd56a")
	glow.light_energy = 0.48
	glow.omni_range = 5.0
	root.add_child(glow)
	world_root.add_child(root)
	secret_room_nodes[room_id] = root

func _spawn_secret_room(depth: int, x: int, z: int) -> void:
	var room_id := depth * 10000 + x * 100 + z
	var pending: Array = state.get("secret_room_pending", [])
	for existing in pending:
		if existing is Dictionary and int((existing as Dictionary).get("id", -1)) == room_id:
			return
	var room := {
		"id": room_id,
		"depth": depth,
		"x": x,
		"z": z,
		"floor_y": -_visual_depth_units(depth) * LAYER_HEIGHT,
		"coins": 220 + depth * 48,
		"gems": 1 + int(depth >= 90) + int(depth >= 180),
		"blueprint": rng.randf() < 0.35
	}
	pending.append(room)
	state["secret_room_pending"] = pending
	_create_secret_room_node(room)
	status_label.text = "✨ Найдена тайная комната на глубине %d м! Найди золотой сундук." % depth
	status_timer = 5.0


func _restore_secret_rooms() -> void:
	secret_room_nodes.clear()
	var pending: Array = state.get("secret_room_pending", [])
	for room in pending:
		if room is Dictionary:
			_create_secret_room_node(room)


func _open_secret_room(room_id: int) -> void:
	var pending: Array = state.get("secret_room_pending", [])
	for index in range(pending.size() - 1, -1, -1):
		var room_value: Variant = pending[index]
		if not room_value is Dictionary or int((room_value as Dictionary).get("id", -1)) != room_id:
			continue
		var room: Dictionary = room_value
		state["coins"] = int(state["coins"]) + int(room.get("coins", 0))
		state["gems"] = int(state["gems"]) + int(room.get("gems", 0))
		var blueprint_text := ""
		if bool(room.get("blueprint", false)):
			state["forge_blueprints"] = int(state.get("forge_blueprints", 0)) + 1
			blueprint_text = " и чертёж кузницы"
		state["secret_rooms_opened"] = int(state.get("secret_rooms_opened", 0)) + 1
		pending.remove_at(index)
		state["secret_room_pending"] = pending
		var chest: Node3D = secret_room_nodes.get(room_id) as Node3D
		if is_instance_valid(chest):
			chest.queue_free()
		secret_room_nodes.erase(room_id)
		status_label.text = "🎁 Тайная комната открыта! +%s монет, +%d 💎%s" % [
			_format_number(int(room.get("coins", 0))), int(room.get("gems", 0)), blueprint_text
		]
		status_timer = 5.0
		_refresh_ui()
		_save_game()
		return


func _damage_block(key: Vector3i, amount: float, quiet := false) -> void:
	if not blocks.has(key):
		return
	var block: Dictionary = blocks[key]
	if bool(block["ring"]):
		return
	block["hp"] = float(block["hp"]) - amount
	if not quiet:
		_spawn_floater(Vector3(_grid_to_world(key.x), -_visual_depth_units(key.y) * LAYER_HEIGHT + 0.25, _grid_to_world(key.z)), "%.1f" % amount, Color("#ffffff"))
	var node: Node3D = block["node"]
	if is_instance_valid(node):
		var mesh_instance := node.get_child(0) as MeshInstance3D
		if mesh_instance != null:
			var damage_ratio := 1.0 - clampf(float(block["hp"]) / maxf(1.0, float(block["max_hp"])), 0.0, 1.0)
			mesh_instance.scale = Vector3.ONE * (1.0 + damage_ratio * 0.08)
	if float(block["hp"]) <= 0.0:
		_break_block(key, block)


func _spawn_block_burst(position_3d: Vector3, tint: Color, strength: float = 1.0) -> void:
	if block_burst_count >= 8 or not is_instance_valid(world_root):
		return
	block_burst_count += 1
	var burst := CPUParticles3D.new()
	burst.name = "BlockBreakBurst"
	burst.amount = clampi(int(round(12.0 * strength)), 10, 30)
	burst.lifetime = 0.58 + minf(0.18, strength * 0.08)
	burst.one_shot = true
	burst.explosiveness = 0.96
	burst.emitting = true
	burst.direction = Vector3.UP
	burst.spread = 180.0
	burst.initial_velocity_min = 1.6 * strength
	burst.initial_velocity_max = 4.4 * strength
	burst.gravity = Vector3(0.0, -11.0, 0.0)
	burst.damping_min = 0.6
	burst.damping_max = 1.6
	burst.scale_amount_min = 0.35
	burst.scale_amount_max = 0.95
	var chunk_mesh := BoxMesh.new()
	chunk_mesh.size = Vector3.ONE * 0.14
	var chunk_material := StandardMaterial3D.new()
	chunk_material.albedo_color = tint
	chunk_material.roughness = 0.94
	chunk_mesh.material = chunk_material
	burst.mesh = chunk_mesh
	burst.position = position_3d
	world_root.add_child(burst)
	var cleanup_timer := Timer.new()
	cleanup_timer.one_shot = true
	cleanup_timer.wait_time = burst.lifetime + 0.2
	cleanup_timer.timeout.connect(_cleanup_block_burst.bind(burst))
	burst.add_child(cleanup_timer)
	cleanup_timer.start()


func _cleanup_block_burst(burst: CPUParticles3D) -> void:
	if is_instance_valid(burst):
		burst.queue_free()
	block_burst_count = maxi(0, block_burst_count - 1)


func _cleanup_block_fragment(piece: MeshInstance3D) -> void:
	if is_instance_valid(piece):
		piece.queue_free()
	block_fragment_count = maxi(0, block_fragment_count - 1)


func _cleanup_explosion_effect(effect_root: Node3D) -> void:
	if is_instance_valid(effect_root):
		effect_root.queue_free()
	explosion_effect_count = maxi(0, explosion_effect_count - 1)


func _cleanup_combat_sparks(sparks: CPUParticles3D) -> void:
	if is_instance_valid(sparks):
		sparks.queue_free()
	combat_spark_count = maxi(0, combat_spark_count - 1)


func _spawn_block_fragments(position_3d: Vector3, tint: Color, strength: float = 1.0) -> void:
	if not is_instance_valid(world_root) or block_fragment_count >= 42:
		return
	var fragment_total := mini(6, 42 - block_fragment_count)
	var fragment_material := _material(tint.lightened(0.06), 0.88)
	for fragment_index in range(fragment_total):
		block_fragment_count += 1
		var piece := MeshInstance3D.new()
		piece.name = "FlyingVoxelFragment"
		var piece_mesh := BoxMesh.new()
		piece_mesh.size = Vector3(
			rng.randf_range(0.10, 0.23),
			rng.randf_range(0.10, 0.23),
			rng.randf_range(0.10, 0.23)
		)
		piece.mesh = piece_mesh
		piece.material_override = fragment_material
		var direction := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.45, 1.35), rng.randf_range(-1.0, 1.0)).normalized()
		piece.position = position_3d + direction * 0.22
		world_root.add_child(piece)
		var distance := rng.randf_range(0.55, 1.45) * strength
		var landing := piece.position + direction * distance + Vector3(0.0, -rng.randf_range(0.12, 0.55), 0.0)
		var spin := Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(-7.0, 7.0), rng.randf_range(-5.0, 5.0))
		var tween := get_tree().create_tween()
		tween.set_parallel(true)
		tween.tween_property(piece, "position", landing, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "rotation", spin, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "scale", Vector3.ONE * 0.02, 0.46).set_delay(0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		var cleanup_timer := Timer.new()
		cleanup_timer.one_shot = true
		cleanup_timer.wait_time = 0.72
		cleanup_timer.timeout.connect(_cleanup_block_fragment.bind(piece))
		piece.add_child(cleanup_timer)
		cleanup_timer.start()


func _set_effect_material_alpha(alpha: float, target_material: StandardMaterial3D) -> void:
	var tint := target_material.albedo_color
	tint.a = clampf(alpha, 0.0, 1.0)
	target_material.albedo_color = tint


func _spawn_explosion_effect(position_3d: Vector3, radius: float = 3.2, tint: Color = Color("#ff9d42")) -> void:
	_trigger_camera_shake(0.18, 0.24)
	if not is_instance_valid(world_root) or explosion_effect_count >= 6:
		return
	explosion_effect_count += 1
	var effect_root := Node3D.new()
	effect_root.name = "DynamiteBlastEffect"
	effect_root.position = position_3d
	world_root.add_child(effect_root)
	var glow_material := StandardMaterial3D.new()
	glow_material.albedo_color = Color(tint.r, tint.g, tint.b, 0.82)
	glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_material.emission_enabled = true
	glow_material.emission = tint
	glow_material.emission_energy_multiplier = 2.4
	var flash := MeshInstance3D.new()
	flash.name = "BlastFlash"
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.52
	flash_mesh.height = 1.04
	flash_mesh.radial_segments = 12
	flash_mesh.rings = 6
	flash.mesh = flash_mesh
	flash.material_override = glow_material
	flash.position.y = 0.75
	effect_root.add_child(flash)
	var wave_material := StandardMaterial3D.new()
	wave_material.albedo_color = Color(1.0, 0.78, 0.40, 0.85)
	wave_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wave_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wave_material.emission_enabled = true
	wave_material.emission = tint.lightened(0.3)
	wave_material.emission_energy_multiplier = 1.4
	var wave := MeshInstance3D.new()
	wave.name = "ShockwaveRing"
	var wave_mesh := CylinderMesh.new()
	wave_mesh.top_radius = 0.12
	wave_mesh.bottom_radius = 0.12
	wave_mesh.height = 0.075
	wave_mesh.radial_segments = 24
	wave.mesh = wave_mesh
	wave.material_override = wave_material
	wave.position.y = 0.10
	effect_root.add_child(wave)
	var flash_light := OmniLight3D.new()
	flash_light.position.y = 0.8
	flash_light.light_color = tint
	flash_light.light_energy = 3.6
	flash_light.omni_range = radius * 2.1
	effect_root.add_child(flash_light)
	var particles := CPUParticles3D.new()
	particles.name = "ExplosionSparks"
	particles.amount = 42
	particles.lifetime = 0.72
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emitting = true
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.initial_velocity_min = 2.4
	particles.initial_velocity_max = 7.2
	particles.gravity = Vector3(0.0, -10.0, 0.0)
	particles.damping_min = 0.5
	particles.damping_max = 1.6
	particles.scale_amount_min = 0.12
	particles.scale_amount_max = 0.34
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.10, 0.10, 0.10)
	var spark_material := StandardMaterial3D.new()
	spark_material.albedo_color = tint.lightened(0.28)
	spark_material.emission_enabled = true
	spark_material.emission = tint
	spark_material.emission_energy_multiplier = 2.0
	spark_mesh.material = spark_material
	particles.mesh = spark_mesh
	effect_root.add_child(particles)
	var tween := get_tree().create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "scale", Vector3.ONE * radius, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_effect_material_alpha.bind(glow_material), 0.82, 0.0, 0.34)
	tween.tween_property(wave, "scale", Vector3(radius * 1.55, 1.0, radius * 1.55), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_effect_material_alpha.bind(wave_material), 0.85, 0.0, 0.42)
	tween.tween_property(flash_light, "light_energy", 0.0, 0.32)
	var cleanup_timer := Timer.new()
	cleanup_timer.one_shot = true
	cleanup_timer.wait_time = 0.96
	cleanup_timer.timeout.connect(_cleanup_explosion_effect.bind(effect_root))
	effect_root.add_child(cleanup_timer)
	cleanup_timer.start()


func _spawn_enemy_hit_sparks(position_3d: Vector3, tint: Color = Color("#ffe2ac")) -> void:
	if not is_instance_valid(world_root) or combat_spark_count >= 10:
		return
	combat_spark_count += 1
	var sparks := CPUParticles3D.new()
	sparks.name = "CombatHitSparks"
	sparks.amount = 10
	sparks.lifetime = 0.28
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.emitting = true
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 1.0
	sparks.initial_velocity_max = 3.0
	sparks.gravity = Vector3(0.0, -6.0, 0.0)
	sparks.scale_amount_min = 0.05
	sparks.scale_amount_max = 0.12
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3.ONE * 0.07
	var spark_material := StandardMaterial3D.new()
	spark_material.albedo_color = tint
	spark_material.emission_enabled = true
	spark_material.emission = tint
	spark_material.emission_energy_multiplier = 1.6
	spark_mesh.material = spark_material
	sparks.mesh = spark_mesh
	sparks.position = position_3d
	world_root.add_child(sparks)
	var cleanup_timer := Timer.new()
	cleanup_timer.one_shot = true
	cleanup_timer.wait_time = 0.42
	cleanup_timer.timeout.connect(_cleanup_combat_sparks.bind(sparks))
	sparks.add_child(cleanup_timer)
	cleanup_timer.start()


func _animate_enemy_death(enemy: Dictionary) -> void:
	var node := enemy.get("node") as Node3D
	var visual := enemy.get("visual") as Node3D
	if not is_instance_valid(node):
		return
	for child in node.get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).disabled = true
	node.collision_layer = 0
	node.collision_mask = 0
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	if is_instance_valid(visual):
		_spawn_enemy_hit_sparks(node.position + Vector3(0.0, 0.8, 0.0), Color("#ffbf7b"))
	var fall := node.create_tween()
	fall.set_parallel(true)
	fall.tween_property(node, "rotation:z", side * rng.randf_range(1.05, 1.42), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.tween_property(node, "position:y", node.position.y - 0.62, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_instance_valid(visual):
		fall.tween_property(visual, "scale", (enemy.get("base_scale", visual.scale) as Vector3) * 0.82, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.set_parallel(false)
	fall.tween_interval(0.12)
	fall.tween_property(node, "scale", Vector3.ONE * 0.06, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		if is_instance_valid(node):
			node.queue_free()
	)


func _break_block(key: Vector3i, block: Dictionary) -> void:
	var node: Node3D = block["node"]
	var break_position := Vector3(_grid_to_world(key.x), -_visual_depth_units(key.y) * LAYER_HEIGHT, _grid_to_world(key.z))
	_spawn_block_burst(break_position, _block_color(block), 1.0)
	_spawn_block_fragments(break_position, _block_color(block), 1.0)
	_play_sfx("block_shatter")
	if is_instance_valid(node):
		node.queue_free()
	blocks.erase(key)
	var col_index := _column_index(key.x, key.z)
	column_depths[col_index] = mini(MAX_DEPTH, column_depths[col_index] + 1)
	var new_depth := column_depths[col_index]
	_ensure_layer(new_depth + 7)
	for direction in DIRECTIONS:
		_refresh_block_node(key + direction)
	var new_key := Vector3i(key.x, new_depth, key.z)
	_refresh_block_node(new_key)
	var active_site := _get_active_mine()
	var site_richness := clampf(float(active_site.get("richness", 1.0)), 0.75, 1.5)
	var geology_data := _mine_geology_data(str(active_site.get("geology", "balanced")))
	var reward := int(ceil(float(block["max_hp"]) * 0.28 * site_richness * float(geology_data.get("coin_mult", 1.0))))
	if str(active_site.get("incident_id", "")) == "gold_vein":
		reward = int(ceil(float(reward) * 1.75))
	_add_site_ore_from_block(float(block["max_hp"]), int(key.y))
	_progress_active_site_contract("excavate", 1.0)
	_progress_mine_incident_from_block()
	var coin_count := 1 + int(rng.randf() < 0.4) + int(rng.randf() < 0.2)
	for i in range(coin_count):
		_spawn_drop(Vector3(_grid_to_world(key.x), -_visual_depth_units(key.y) * LAYER_HEIGHT, _grid_to_world(key.z)), max(1, int(round(float(reward) / float(coin_count)))), false)
	if str(block["kind"]) == "gem":
		_spawn_drop(Vector3(_grid_to_world(key.x), -_visual_depth_units(key.y) * LAYER_HEIGHT, _grid_to_world(key.z)), 1 + int(rng.randf() < 0.3), true)
	if str(block["kind"]) == "relic":
		var relic_index := int(block["relic_index"])
		if relic_index >= 0 and relic_index < RELICS.size() and not bool(state["relics"][relic_index]):
			state["relics"][relic_index] = true
			var relic: Dictionary = RELICS[relic_index]
			status_label.text = "🏺 Найдена реликвия: %s · бонус +%d%%" % [str(relic["name"]), int((float(relic["mult"]) - 1.0) * 100.0)]
			_spawn_floater(Vector3(_grid_to_world(key.x), -_visual_depth_units(key.y) * LAYER_HEIGHT + 1.5, _grid_to_world(key.z)), "РЕЛИКВИЯ!", Color("#ffe17a"))
			status_timer = 3.0
	if new_depth > int(state["max_depth"]):
		var old_biome := _biome_index(int(state["max_depth"]))
		state["max_depth"] = new_depth
		state["global_max_depth"] = maxi(int(state.get("global_max_depth", 0)), new_depth)
		var next_secret_depth := int(state.get("secret_room_next_depth", 30))
		var spawned_secret_room := false
		while new_depth >= next_secret_depth:
			_spawn_secret_room(next_secret_depth, key.x, key.z)
			next_secret_depth += 30
			state["secret_room_next_depth"] = next_secret_depth
			spawned_secret_room = true
		if spawned_secret_room:
			_save_game()
		var new_biome := _biome_index(new_depth)
		if old_biome != new_biome:
			status_label.text = "Открыт новый биом: %s" % str(BIOMES[new_biome]["name"])
			status_timer = 3.0
		while int(state["max_depth"]) >= _goal_depth():
			var reached := _goal_depth()
			var goal_bonus := 1.0 + 0.15 * float(_skill_level("survey"))
			state["coins"] = int(state["coins"]) + int(round(float(reached * 20) * goal_bonus))
			state["gems"] = int(state["gems"]) + 1
			state["goal_index"] = int(state["goal_index"]) + 1
			status_label.text = "🎯 Цель %d м выполнена! +%d монет и +1 💎" % [reached, reached * 20]
			status_timer = 3.0
	if new_depth >= 20 and enemies.size() < 6 and enemy_ambush_cooldown <= 0.0:
		var ambush_chance := clampf(0.035 + float(new_depth) * 0.00045, 0.035, 0.16)
		if rng.randf() < ambush_chance:
			enemy_ambush_cooldown = 10.0
			_spawn_enemy(false, Vector2i(key.x, key.z))
	if target_cell == Vector2i(key.x, key.z):
		player.position.y = _floor_y(key.x, key.z) + 0.04
		player_target = player.position
	if new_depth >= MAX_DEPTH:
		is_player_mining = false
	_refresh_average_depth()


func _spawn_drop(position_3d: Vector3, value: int, is_gem: bool) -> void:
	if drops.size() >= 240:
		if is_gem:
			state["gems"] = int(state["gems"]) + value
		else:
			state["coins"] = int(state["coins"]) + int(round(float(value) * _coin_multiplier()))
		return
	var item := Area3D.new()
	var drop_id := next_drop_id
	next_drop_id += 1
	item.name = "ClickableGemDrop_%d" % drop_id if is_gem else "ClickableCoinDrop_%d" % drop_id
	item.collision_layer = 2
	item.collision_mask = 0
	item.input_ray_pickable = true
	item.set_meta("mine_drop_id", drop_id)
	var hit_shape := CollisionShape3D.new()
	hit_shape.name = "DropHitShape"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.48 if is_gem else 0.43
	hit_shape.shape = sphere
	item.add_child(hit_shape)
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "LootVisual"
	if is_gem:
		var mesh := SphereMesh.new()
		mesh.radius = 0.22
		mesh.height = 0.48
		mesh.radial_segments = 6
		mesh.rings = 3
		mesh_node.mesh = mesh
		mesh_node.material_override = drop_material_gem
		mesh_node.scale = Vector3.ONE * 0.9
	else:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.2
		mesh.bottom_radius = 0.2
		mesh.height = 0.075
		mesh.radial_segments = 14
		mesh_node.mesh = mesh
		mesh_node.material_override = drop_material_coin
		mesh_node.rotation_degrees.x = 90.0
	item.add_child(mesh_node)
	world_root.add_child(item)
	item.position = position_3d + Vector3(rng.randf_range(-0.25, 0.25), 0.65, rng.randf_range(-0.25, 0.25))
	var spawn_tween := get_tree().create_tween()
	spawn_tween.tween_property(item, "scale", Vector3.ONE * 1.16, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spawn_tween.tween_property(item, "scale", Vector3.ONE, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	drops.append({
		"id": drop_id,
		"node": item,
		"velocity": Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(3.0, 6.0), rng.randf_range(-2.2, 2.2)),
		"value": value, "age": 0.0, "gem": is_gem
	})


func _collect_drop_by_id(drop_id: int, manual: bool = false) -> bool:
	for index in range(drops.size() - 1, -1, -1):
		var drop: Dictionary = drops[index]
		if int(drop.get("id", -1)) != drop_id:
			continue
		var node := drop.get("node") as Area3D
		if not is_instance_valid(node):
			drops.remove_at(index)
			return false
		var gem := bool(drop.get("gem", false))
		var base_value := maxi(1, int(drop.get("value", 1)))
		var awarded := base_value
		if gem:
			state["gems"] = int(state.get("gems", 0)) + awarded
		else:
			var combo_multiplier := 1.0
			if manual:
				coin_combo_count = mini(20, coin_combo_count + 1)
				coin_combo_timer = 2.6
				combo_multiplier = 1.12 + float(coin_combo_count) * 0.018
			awarded = maxi(1, int(round(float(base_value) * _coin_multiplier() * combo_multiplier)))
			state["coins"] = int(state.get("coins", 0)) + awarded
		if manual:
			_progress_active_site_contract("collect", 1.0)
			_spawn_coin_pickup_burst(node.position, gem, coin_combo_count if not gem else 0)
			_spawn_floater(node.position + Vector3(0.0, 0.9, 0.0), "+%s %s" % [_format_number(awarded), "💎" if gem else "💰"], Color("#8ff5ff") if gem else Color("#ffe28a"))
			if not gem and coin_combo_count >= 3:
				_spawn_floater(node.position + Vector3(0.0, 1.5, 0.0), "КОМБО ×%d" % coin_combo_count, Color("#fff0a0"))
			_play_sfx("coin_combo" if not gem and coin_combo_count >= 5 else "coin_pickup")
			_trigger_camera_shake(0.018 + minf(0.055, float(coin_combo_count) * 0.002), 0.11)
			_pulse_currency_counter(gem)
		else:
			_play_sfx("coin")
		if is_instance_valid(node):
			var collider := node.get_node_or_null("DropHitShape") as CollisionShape3D
			if collider != null:
				collider.disabled = true
			node.collision_layer = 0
			node.monitoring = false
			var destination := player.position + Vector3(0.0, 0.9, 0.0) if is_instance_valid(player) else node.position + Vector3(0.0, 1.0, 0.0)
			var tween := get_tree().create_tween()
			tween.set_parallel(true)
			tween.tween_property(node, "position", destination, 0.24 if manual else 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tween.tween_property(node, "scale", Vector3.ONE * 0.05, 0.24 if manual else 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tween.set_parallel(false)
			tween.tween_callback(node.queue_free)
		drops.remove_at(index)
		_refresh_ui()
		return true
	return false


func _pulse_currency_counter(gem: bool) -> void:
	var label := ui_labels.get("gems" if gem else "coins") as Control
	if not is_instance_valid(label):
		return
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2.ONE * 1.30, 0.075).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _spawn_coin_pickup_burst(position_3d: Vector3, gem: bool = false, combo: int = 0) -> void:
	if not is_instance_valid(world_root) or pickup_effect_count >= 12:
		return
	pickup_effect_count += 1
	var root := Node3D.new()
	root.name = "LootPickupCinematic"
	root.position = position_3d
	world_root.add_child(root)
	var tint := Color("#66eaff") if gem else (Color("#fff1a0") if combo >= 5 else Color("#ffc84c"))
	var sparkle := CPUParticles3D.new()
	sparkle.name = "CoinSparkleBurst"
	sparkle.amount = clampi(14 + combo, 14, 30)
	sparkle.lifetime = 0.48
	sparkle.one_shot = true
	sparkle.explosiveness = 0.96
	sparkle.emitting = true
	sparkle.direction = Vector3.UP
	sparkle.spread = 180.0
	sparkle.initial_velocity_min = 1.4
	sparkle.initial_velocity_max = 3.9 + float(combo) * 0.06
	sparkle.gravity = Vector3(0.0, -5.0, 0.0)
	sparkle.damping_min = 0.45
	sparkle.damping_max = 1.2
	sparkle.scale_amount_min = 0.10
	sparkle.scale_amount_max = 0.27
	var sparkle_mesh := BoxMesh.new()
	sparkle_mesh.size = Vector3.ONE * 0.11
	var sparkle_material := StandardMaterial3D.new()
	sparkle_material.albedo_color = tint
	sparkle_material.emission_enabled = true
	sparkle_material.emission = tint
	sparkle_material.emission_energy_multiplier = 1.8
	sparkle_mesh.material = sparkle_material
	sparkle.mesh = sparkle_mesh
	root.add_child(sparkle)
	var ring := MeshInstance3D.new()
	ring.name = "PickupShockRing"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.38
	ring_mesh.outer_radius = 0.52
	ring_mesh.rings = 5
	ring_mesh.ring_segments = 18
	ring.mesh = ring_mesh
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(tint.r, tint.g, tint.b, 0.78)
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.emission_enabled = true
	ring_material.emission = tint
	ring_material.emission_energy_multiplier = 1.6
	ring.material_override = ring_material
	ring.position.y = 0.08
	root.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 1.45 if combo < 5 else 2.4
	light.omni_range = 3.8 + float(combo) * 0.08
	light.position.y = 0.55
	root.add_child(light)
	var tween := get_tree().create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * (2.0 + float(combo) * 0.04), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring_material, "albedo_color:a", 0.0, 0.34)
	tween.tween_property(light, "light_energy", 0.0, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var cleanup := Timer.new()
	cleanup.one_shot = true
	cleanup.wait_time = 0.68
	cleanup.timeout.connect(_cleanup_pickup_effect.bind(root))
	root.add_child(cleanup)
	cleanup.start()


func _cleanup_pickup_effect(root: Node3D) -> void:
	if is_instance_valid(root):
		root.queue_free()
	pickup_effect_count = maxi(0, pickup_effect_count - 1)


func _update_coin_combo(delta: float) -> void:
	if coin_combo_timer <= 0.0:
		return
	coin_combo_timer = maxf(0.0, coin_combo_timer - delta)
	if coin_combo_timer <= 0.0:
		coin_combo_count = 0


func _update_drops(delta: float) -> void:
	for index in range(drops.size() - 1, -1, -1):
		var drop: Dictionary = drops[index]
		var node := drop.get("node") as Area3D
		if not is_instance_valid(node):
			drops.remove_at(index)
			continue
		var velocity: Vector3 = drop.get("velocity", Vector3.ZERO)
		var age := float(drop.get("age", 0.0)) + delta
		velocity.y -= 15.0 * delta
		node.position += velocity * delta
		var ground_y := _floor_y_from_position(node.position.x, node.position.z) + 0.22
		if node.position.y < ground_y:
			node.position.y = ground_y
			velocity.y = absf(velocity.y) * 0.38 if absf(velocity.y) > 1.0 else 0.0
			velocity.x *= 0.91
			velocity.z *= 0.91
		var nearest := player.position + Vector3(0.0, 0.6, 0.0)
		var nearest_distance := node.position.distance_to(nearest)
		for worker in workers:
			var worker_node := worker.get("node") as Node3D
			if is_instance_valid(worker_node):
				var candidate := node.position.distance_to(worker_node.position + Vector3(0.0, 0.5, 0.0))
				if candidate < nearest_distance:
					nearest_distance = candidate
					nearest = worker_node.position + Vector3(0.0, 0.5, 0.0)
		var magnet_radius := 3.2 + 0.45 * float(_skill_level("magnet"))
		if age > 0.55 and nearest_distance < magnet_radius:
			var direction := (nearest - node.position).normalized()
			velocity += direction * 28.0 * delta
		node.position.x = clampf(node.position.x, -GRID_CENTER * CELL_SIZE - 0.5, GRID_CENTER * CELL_SIZE + 0.5)
		node.position.z = clampf(node.position.z, -GRID_CENTER * CELL_SIZE - 0.5, GRID_CENTER * CELL_SIZE + 0.5)
		node.rotation.y += delta * (5.5 if not bool(drop.get("gem", false)) else 3.2)
		var pulse := 1.0 + 0.055 * sin(age * 6.5 + float(int(drop.get("id", 0))))
		node.scale = Vector3.ONE * pulse
		drop["velocity"] = velocity
		drop["age"] = age
		drops[index] = drop
		var gem := bool(drop.get("gem", false))
		var collect_distance := 0.82 + 0.08 * float(_skill_level("magnet"))
		var automatic_delay := 1.25 if gem else 2.6
		if (age >= automatic_delay and nearest_distance < collect_distance) or age > 12.0:
			_collect_drop_by_id(int(drop.get("id", -1)), false)


func _floor_y_from_position(x: float, z: float) -> float:
	var grid_x := clampi(roundi(x / CELL_SIZE + float(GRID_CENTER)), 0, GRID_SIZE - 1)
	var grid_z := clampi(roundi(z / CELL_SIZE + float(GRID_CENTER)), 0, GRID_SIZE - 1)
	return _floor_y(grid_x, grid_z)


func _restore_workers() -> void:
	var traits_by_type: Dictionary = state.get("worker_traits", {})
	for worker_type in WORKER_TYPES:
		var id := str(worker_type["id"])
		var count := mini(_worker_count(id), MAX_VISIBLE_WORKERS - workers.size())
		var trait_list: Array = traits_by_type.get(id, [])
		for index in range(count):
			var trait_data: Dictionary = {}
			if index < trait_list.size() and trait_list[index] is Dictionary:
				trait_data = (trait_list[index] as Dictionary).duplicate(true)
			else:
				trait_data = _roll_worker_trait()
				trait_list.append(trait_data.duplicate(true))
			_add_worker(worker_type, trait_data)
		traits_by_type[id] = trait_list
	state["worker_traits"] = traits_by_type

func _add_worker(worker_type: Dictionary, trait_data: Dictionary = {}) -> void:
	if workers.size() >= MAX_VISIBLE_WORKERS:
		return
	var id := str(worker_type["id"])
	if trait_data.is_empty():
		trait_data = _roll_worker_trait()
	var node := _make_capybara(true, 0.64, worker_type["body"], worker_type["hat"], str(worker_type["tool"]))
	node.name = "Capybara_%s_%d" % [id, workers.size() + 1]
	var spawn_cell := _shallow_column()
	var x := spawn_cell.x
	var z := spawn_cell.y
	node.position = _floor_position(x, z)
	var max_hp := (100.0 + float(state.get("max_depth", 0)) * 0.12) * (1.0 + 0.08 * float(_base_level("infirmary")))
	var hp_label := Label3D.new()
	hp_label.name = "WorkerHealthLabel"
	hp_label.text = "♥ %d / %d" % [int(max_hp), int(max_hp)]
	hp_label.font_size = 22
	hp_label.pixel_size = 0.010
	hp_label.outline_size = 5
	hp_label.outline_modulate = Color("#21191b")
	hp_label.modulate = Color("#a8f0a4")
	hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_label.no_depth_test = true
	hp_label.position = Vector3(0.0, 2.05, 0.0)
	hp_label.visible = false
	node.add_child(hp_label)
	world_root.add_child(node)
	workers.append({
		"node": node, "type": worker_type, "traits": trait_data.duplicate(true),
		"target": Vector2i(-1, -1), "timer": rng.randf_range(0.0, 0.5),
		"phase": rng.randf_range(0.0, TAU), "arm": node.get_meta("arm") as Node3D,
		"hp": max_hp, "max_hp": max_hp, "hp_label": hp_label,
		"downed_timer": 0.0, "combat_timer": rng.randf_range(0.1, 0.8)
	})

func _update_workers(delta: float) -> void:
	for worker in workers:
		var node: Node3D = worker["node"]
		if not is_instance_valid(node):
			continue
		var downed_timer := float(worker.get("downed_timer", 0.0))
		if downed_timer > 0.0:
			downed_timer = maxf(0.0, downed_timer - delta)
			worker["downed_timer"] = downed_timer
			node.rotation.z = lerpf(node.rotation.z, PI * 0.5, clampf(delta * 5.0, 0.0, 1.0))
			var fallen_label := worker.get("hp_label") as Label3D
			if is_instance_valid(fallen_label):
				fallen_label.text = "ОГЛУШЁН · %.0f с" % downed_timer
				fallen_label.visible = true
				fallen_label.modulate = Color("#ffbd77")
			if downed_timer > 0.0:
				continue
			worker["hp"] = float(worker.get("max_hp", 100.0))
			node.rotation.z = 0.0
			if is_instance_valid(fallen_label):
				fallen_label.visible = false
		var cell: Vector2i = worker["target"]
		if cell.x < DIG_MIN or cell.x > DIG_MAX or cell.y < DIG_MIN or cell.y > DIG_MAX:
			cell = _shallow_column()
			worker["target"] = cell
			worker["timer"] = 0.0
		var target := _floor_position(cell.x, cell.y)
		target.y += 0.04
		var before := node.position
		node.position = node.position.move_toward(target, (2.8 + float(_skill_level("team")) * 0.12) * delta)
		var move_vector := node.position - before
		if move_vector.length() > 0.01:
			node.rotation.y = atan2(-move_vector.z, move_vector.x)
		var is_working := node.position.distance_to(target) < 0.16
		var worker_type: Dictionary = worker["type"]
		var worker_traits: Dictionary = worker.get("traits", {})
		var trait_rate := float(worker_traits.get("rate_mult", 1.0))
		var trait_damage := float(worker_traits.get("damage_mult", 1.0))
		var arm: Node3D = worker["arm"]
		worker["phase"] = float(worker["phase"]) + delta * (float(worker_type["rate"]) * trait_rate * 8.0 if is_working else 4.0)
		worker["attack_anim"] = maxf(0.0, float(worker.get("attack_anim", 0.0)) - delta)
		if is_instance_valid(arm):
			var swing := sin(float(worker["phase"])) * (0.7 if is_working else 0.06)
			var attack_weight := clampf(float(worker["attack_anim"]) / 0.28, 0.0, 1.0)
			arm.rotation.z = -0.45 + swing - attack_weight * 0.95
		if is_working:
			worker["timer"] = float(worker["timer"]) + delta * _speed_multiplier() * float(worker_type["rate"]) * trait_rate
			var interval := maxf(0.18, 0.92 / _speed_multiplier())
			if float(worker["timer"]) >= interval:
				worker["timer"] = 0.0
				var block := _top_block(cell.x, cell.y)
				if block.is_empty():
					worker["target"] = Vector2i(-1, -1)
				else:
					var damage := float(worker_type["damage"]) * (1.0 + 0.4 * float(_worker_upgrade_level(str(worker_type["id"])))) * _worker_damage_multiplier() * trait_damage
					var key := Vector3i(cell.x, int(block["depth"]), cell.y)
					_damage_block(key, damage, true)
					if rng.randf() < 0.16:
						_play_sfx("capybara_attack")
					var worker_id := str(worker_type["id"])
					if worker_id in ["dyn", "bomber"]:
						_throw_dynamite(node.position + Vector3(0.45, 1.0, 0.0), cell, damage * (0.40 + 0.08 * float(_skill_level("blast"))))
					elif worker_id == "engineer":
						_area_damage(cell.x, cell.y, damage * (0.40 + 0.08 * float(_skill_level("blast"))))
					elif worker_id in ["jack", "geologist"] and rng.randf() < 0.16:
						_area_damage(cell.x, cell.y, damage * 0.25)
					elif _skill_level("blast") > 0 and rng.randf() < 0.04 * float(_skill_level("blast")):
						_area_damage(cell.x, cell.y, damage * 0.18)


func _shallow_column() -> Vector2i:
	# Работники распределяются у видимой поверхности, а не прячутся всей бригадой на дне глубоких шахт.
	var best_depth := 2147483647
	var choices: Array[Vector2i] = []
	for z in range(DIG_MIN, DIG_MAX + 1):
		for x in range(DIG_MIN, DIG_MAX + 1):
			var depth := int(column_depths[_column_index(x, z)])
			if depth < best_depth:
				best_depth = depth
				choices.clear()
				choices.append(Vector2i(x, z))
			elif depth <= best_depth + 2:
				choices.append(Vector2i(x, z))
	if choices.is_empty():
		return _random_column()
	return choices[rng.randi_range(0, choices.size() - 1)]


func _random_column() -> Vector2i:
	return Vector2i(rng.randi_range(DIG_MIN, DIG_MAX), rng.randi_range(DIG_MIN, DIG_MAX))


func _area_damage(cx: int, cz: int, damage: float) -> void:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			var x := cx + dx
			var z := cz + dz
			if x < DIG_MIN or x > DIG_MAX or z < DIG_MIN or z > DIG_MAX:
				continue
			var block := _top_block(x, z)
			if not block.is_empty():
				_damage_block(Vector3i(x, int(block["depth"]), z), damage, true)
	var blast_position := Vector3(_grid_to_world(cx), _floor_y(cx, cz) + 0.24, _grid_to_world(cz))
	_spawn_block_burst(blast_position, Color("#f2b070"), 1.45)
	_spawn_block_fragments(blast_position, Color("#d38b53"), 1.3)
	_spawn_explosion_effect(blast_position, 3.2 + 0.15 * float(_skill_level("blast")), Color("#ff9a44"))
	_play_sfx("explosion")


func _throw_dynamite(from_position: Vector3, cell: Vector2i, damage: float) -> void:
	if dynamite_projectile_count >= 16:
		_area_damage(cell.x, cell.y, damage)
		return
	dynamite_projectile_count += 1
	var projectile := MeshInstance3D.new()
	projectile.name = "CapybaraDynamiteProjectile"
	var stick_mesh := CylinderMesh.new()
	stick_mesh.top_radius = 0.13
	stick_mesh.bottom_radius = 0.13
	stick_mesh.height = 0.48
	stick_mesh.radial_segments = 6
	projectile.mesh = stick_mesh
	projectile.rotation.z = PI * 0.5
	projectile.material_override = _material(Color("#c83b37"), 0.68)
	projectile.position = from_position
	world_root.add_child(projectile)
	var target := Vector3(_grid_to_world(cell.x), _floor_y(cell.x, cell.y) + 0.35, _grid_to_world(cell.y))
	var middle := (from_position + target) * 0.5 + Vector3(0.0, 1.8, 0.0)
	var tween := get_tree().create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(projectile, "position", middle, 0.24)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(projectile, "position", target, 0.22)
	tween.tween_callback(_detonate_dynamite.bind(projectile, cell, damage))


func _detonate_dynamite(projectile: Node3D, cell: Vector2i, damage: float) -> void:
	if is_instance_valid(projectile):
		projectile.queue_free()
	dynamite_projectile_count = maxi(0, dynamite_projectile_count - 1)
	_spawn_floater(Vector3(_grid_to_world(cell.x), _floor_y(cell.x, cell.y) + 1.0, _grid_to_world(cell.y)), "БУМ!", Color("#ffb66f"))
	_area_damage(cell.x, cell.y, damage)


func _update_virtual_workers(delta: float) -> void:
	var visible_counts: Dictionary = {}
	for worker in workers:
		var worker_type: Dictionary = worker["type"]
		var id := str(worker_type["id"])
		visible_counts[id] = int(visible_counts.get(id, 0)) + 1
	virtual_worker_timer += delta
	if virtual_worker_timer < 0.30:
		return
	var elapsed := virtual_worker_timer
	virtual_worker_timer = 0.0
	for worker_type in WORKER_TYPES:
		var id := str(worker_type["id"])
		var reserve_count := maxi(0, _worker_count(id) - int(visible_counts.get(id, 0)))
		if reserve_count <= 0:
			continue
		var cell := _random_column()
		var block := _top_block(cell.x, cell.y)
		if block.is_empty():
			continue
		var base_dps := float(worker_type["damage"]) * float(worker_type["rate"]) / 0.92
		base_dps *= 1.0 + 0.4 * float(_worker_upgrade_level(id))
		base_dps *= _worker_trait_average(id, "damage_mult") * _worker_trait_average(id, "rate_mult")
		var damage := base_dps * _worker_damage_multiplier() * _speed_multiplier() * float(reserve_count) * elapsed
		_damage_block(Vector3i(cell.x, int(block["depth"]), cell.y), damage, true)
		if id == "dyn" or id == "engineer":
			_area_damage(cell.x, cell.y, damage * (0.20 + 0.04 * float(_skill_level("blast"))))


func _buy_skill(id: String) -> void:
	var definition: Dictionary = {}
	for skill in SKILLS:
		if str(skill["id"]) == id:
			definition = skill
			break
	if definition.is_empty():
		return
	var level := _skill_level(id)
	var cost := _skill_cost(definition)
	if level >= int(definition["max"]):
		return
	var currency := str(definition["currency"])
	if int(state[currency]) < cost:
		return
	state[currency] = int(state[currency]) - cost
	state["skills"][id] = level + 1
	status_label.text = "Изучен навык: %s · уровень %d" % [str(definition["name"]), level + 1]
	status_timer = 2.2
	_refresh_ui()
	_save_game()


func _hire_worker(id: String) -> void:
	for worker_type in WORKER_TYPES:
		if str(worker_type["id"]) == id:
			var cost := _worker_hire_cost(worker_type)
			if int(state["coins"]) < cost:
				return
			state["coins"] = int(state["coins"]) - cost
			state["worker_counts"][id] = _worker_count(id) + 1
			var traits_by_type: Dictionary = state.get("worker_traits", {})
			var trait_list: Array = traits_by_type.get(id, [])
			var trait_data := _roll_worker_trait()
			trait_list.append(trait_data.duplicate(true))
			traits_by_type[id] = trait_list
			state["worker_traits"] = traits_by_type
			_add_worker(worker_type, trait_data)
			status_label.text = "%s присоединился к бригаде! Характер: %s" % [str(worker_type["name"]), str(trait_data["name"])]
			status_timer = 2.2
			_refresh_ui()
			_save_game()
			return


func _upgrade_worker(id: String) -> void:
	for worker_type in WORKER_TYPES:
		if str(worker_type["id"]) == id:
			if _worker_count(id) <= 0:
				return
			var cost := _worker_upgrade_cost(worker_type)
			if int(state["coins"]) < cost:
				return
			state["coins"] = int(state["coins"]) - cost
			state["worker_levels"][id] = _worker_upgrade_level(id) + 1
			status_label.text = "%s улучшен до уровня %d" % [str(worker_type["name"]), _worker_upgrade_level(id) + 1]
			status_timer = 2.0
			_refresh_ui()
			_save_game()
			return


func _roll_worker_trait() -> Dictionary:
	return WORKER_TRAITS[rng.randi_range(0, WORKER_TRAITS.size() - 1)].duplicate(true)


func _worker_trait_average(worker_id: String, property: String) -> float:
	var traits_by_type: Dictionary = state.get("worker_traits", {})
	var list: Array = traits_by_type.get(worker_id, [])
	if list.is_empty():
		return 1.0
	var total := 0.0
	var used := 0
	for trait_value in list:
		if trait_value is Dictionary:
			total += float((trait_value as Dictionary).get(property, 1.0))
			used += 1
	return total / float(maxi(1, used))


func _worker_trait_summary(worker_id: String) -> String:
	var traits_by_type: Dictionary = state.get("worker_traits", {})
	var list: Array = traits_by_type.get(worker_id, [])
	if list.is_empty():
		return "характеры появятся при найме"
	var counts: Dictionary = {}
	for trait_value in list:
		if trait_value is Dictionary:
			var trait_name := str((trait_value as Dictionary).get("name", ""))
			counts[trait_name] = int(counts.get(trait_name, 0)) + 1
	var parts: Array[String] = []
	for trait_name in counts.keys():
		parts.append("%s ×%d" % [str(trait_name), int(counts[trait_name])])
		if parts.size() >= 2:
			break
	return ", ".join(parts)


func _forge_level(item_id: String) -> int:
	var levels: Dictionary = state.get("forge_levels", {})
	return int(levels.get(item_id, 0))


func _forge_cost(recipe: Dictionary) -> Dictionary:
	var level := _forge_level(str(recipe["id"]))
	return {
		"coins": int(ceil(float(recipe["coins"]) * pow(float(recipe["growth"]), float(level)))),
		"gems": int(recipe["gems"]) + int(floor(float(level) / 3.0))
	}


func _craft_forge_item(item_id: String) -> void:
	for recipe in FORGE_RECIPES:
		if str(recipe["id"]) != item_id:
			continue
		var level := _forge_level(item_id)
		if level >= 10:
			return
		var cost := _forge_cost(recipe)
		if int(state["coins"]) < int(cost["coins"]) or int(state["gems"]) < int(cost["gems"]):
			return
		var blueprint_cost := int(recipe["blueprints"]) if level == 0 else 0
		if int(state.get("forge_blueprints", 0)) < blueprint_cost:
			return
		state["coins"] = int(state["coins"]) - int(cost["coins"])
		state["gems"] = int(state["gems"]) - int(cost["gems"])
		state["forge_blueprints"] = int(state.get("forge_blueprints", 0)) - blueprint_cost
		state["forge_levels"][item_id] = level + 1
		status_label.text = "⚒️ %s улучшена до уровня %d!" % [str(recipe["name"]), level + 1]
		status_timer = 3.0
		_refresh_ui()
		_save_game()
		return


func _expedition_cost() -> int:
	return int(ceil(600.0 * pow(1.22, float(int(state.get("expedition_runs", 0))))))


func _start_expedition() -> void:
	if bool(state.get("expedition_active", false)) or _total_workers() < 3:
		return
	var cost := _expedition_cost()
	if int(state["coins"]) < cost:
		return
	state["coins"] = int(state["coins"]) - cost
	var power := mini(20, 3 + int(floor(float(_total_workers()) / 4.0)) + _skill_level("team"))
	state["expedition_active"] = true
	state["expedition_time"] = 45.0
	state["expedition_power"] = power
	status_label.text = "🧭 Экспедиция отправилась в глубины!"
	status_timer = 3.0
	_refresh_ui()
	_save_game()


func _update_expedition(delta: float) -> void:
	if not bool(state.get("expedition_active", false)):
		return
	state["expedition_time"] = maxf(0.0, float(state.get("expedition_time", 0.0)) - delta)
	if float(state["expedition_time"]) > 0.0:
		return
	var power := maxi(1, int(state.get("expedition_power", 1)))
	var depth_bonus := int(state["max_depth"]) * 12
	var coin_reward := 450 * power + depth_bonus
	var gem_reward := 1 + int(floor(float(power) / 6.0))
	state["coins"] = int(state["coins"]) + coin_reward
	state["gems"] = int(state["gems"]) + gem_reward
	var found_blueprint := rng.randf() < minf(0.65, 0.18 + float(power) * 0.018)
	if found_blueprint:
		state["forge_blueprints"] = int(state.get("forge_blueprints", 0)) + 1
	state["expedition_active"] = false
	state["expedition_time"] = 0.0
	state["expedition_runs"] = int(state.get("expedition_runs", 0)) + 1
	status_label.text = "🧭 Экспедиция вернулась! +%s монет, +%d 💎%s" % [
		_format_number(coin_reward), gem_reward, " и чертёж!" if found_blueprint else ""
	]
	status_timer = 5.0
	_refresh_ui()
	_save_game()


func _activate_giant() -> void:
	if _skill_level("giant") <= 0 or _is_giant() or float(state["giant_cd"]) > 0.0:
		return
	state["giant_time"] = 15.0 + 5.0 * float(_skill_level("giant"))
	state["giant_cd"] = 45.0
	status_label.text = "🦫 ГИГАНТ! Урон ×3 на %.0f секунд" % float(state["giant_time"])
	status_timer = 2.0
	_save_game()


func _activate_fever() -> void:
	if _skill_level("fever") <= 0 or _is_fever() or float(state["fever_cd"]) > 0.0:
		return
	state["fever_time"] = 20.0 + 5.0 * float(_skill_level("fever"))
	state["fever_cd"] = 90.0
	status_label.text = "🤑 ЗОЛОТАЯ ЛИХОРАДКА! Монеты ×3"
	status_timer = 2.0
	_save_game()


func _update_special_skills(delta: float) -> void:
	if _skill_level("thunder") > 0:
		thunder_timer -= delta
		if thunder_timer <= 0.0:
			thunder_timer = maxf(1.2, 7.0 - 0.6 * float(_skill_level("thunder")))
			var cell := _random_column()
			var block := _top_block(cell.x, cell.y)
			if not block.is_empty():
				var depth := int(block["depth"])
				var target := Vector3(_grid_to_world(cell.x), -_visual_depth_units(depth) * LAYER_HEIGHT + 0.4, _grid_to_world(cell.y))
				_spawn_lightning(target)
				var damage := float(block["max_hp"]) * (0.3 + 0.1 * float(_skill_level("thunder"))) + _tap_power() * 3.0
				_damage_block(Vector3i(cell.x, depth, cell.y), damage, true)
	if _skill_level("wave") > 0:
		wave_timer -= delta
		if wave_timer <= 0.0:
			wave_timer = maxf(2.0, 8.0 - 0.6 * float(_skill_level("wave")))
			var cell := _random_column()
			var block := _top_block(cell.x, cell.y)
			if not block.is_empty():
				var depth := int(block["depth"])
				var damage := float(block["max_hp"]) * (0.25 + 0.08 * float(_skill_level("wave"))) + _tap_power() * 2.0
				_damage_block(Vector3i(cell.x, depth, cell.y), damage, true)
				_area_damage(cell.x, cell.y, damage)


func _spawn_lightning(target: Vector3) -> void:
	var points := PackedVector3Array()
	for i in range(7):
		var offset := Vector3.ZERO if i == 6 else Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4))
		points.append(target + Vector3(0, 7.0 - float(i), 0) + offset)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for point in points:
		mesh.surface_add_vertex(point)
	mesh.surface_end()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#fff6a0")
	material.emission_enabled = true
	material.emission = Color("#fff6a0")
	instance.material_override = material
	world_root.add_child(instance)
	bolts.append({"node": instance, "time": 0.24})


func _update_bolts(delta: float) -> void:
	for index in range(bolts.size() - 1, -1, -1):
		bolts[index]["time"] = float(bolts[index]["time"]) - delta
		if float(bolts[index]["time"]) <= 0.0:
			var node: Node3D = bolts[index]["node"]
			if is_instance_valid(node):
				node.queue_free()
			bolts.remove_at(index)


func _spawn_floater(world_position: Vector3, message: String, color: Color) -> void:
	if floaters.size() >= 40 or canvas_root == null:
		return
	var label := Label.new()
	label.text = message
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_font_size_override("font_size", 15)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_root.add_child(label)
	floaters.append({"label": label, "position": world_position, "time": 0.0})


func _update_floaters(delta: float) -> void:
	for index in range(floaters.size() - 1, -1, -1):
		var floater: Dictionary = floaters[index]
		var label: Label = floater["label"]
		if not is_instance_valid(label):
			floaters.remove_at(index)
			continue
		floater["time"] = float(floater["time"]) + delta
		var point: Vector3 = floater["position"]
		var screen := camera.unproject_position(point)
		label.position = screen + Vector2(-label.size.x * 0.5, -float(floater["time"]) * 42.0)
		label.modulate.a = clampf(1.0 - float(floater["time"]) / 1.0, 0.0, 1.0)
		if float(floater["time"]) >= 1.0:
			label.queue_free()
			floaters.remove_at(index)


func _update_animations() -> void:
	var time := Time.get_ticks_msec() * 0.001
	for worker in workers:
		var node: Node3D = worker["node"]
		if not is_instance_valid(node):
			continue
		var downed := float(worker.get("downed_timer", 0.0)) > 0.0
		var target_cell_value: Vector2i = worker.get("target", Vector2i(-1, -1))
		var moving := false
		if target_cell_value.x >= DIG_MIN and target_cell_value.x <= DIG_MAX and target_cell_value.y >= DIG_MIN and target_cell_value.y <= DIG_MAX:
			var target_pos := _floor_position(target_cell_value.x, target_cell_value.y)
			moving = Vector2(node.position.x, node.position.z).distance_to(Vector2(target_pos.x, target_pos.z)) > 0.2
		var body: MeshInstance3D = node.get_meta("body") as MeshInstance3D
		var phase := float(worker.get("phase", 0.0))
		var attack_weight := clampf(float(worker.get("attack_anim", 0.0)) / 0.28, 0.0, 1.0)
		if is_instance_valid(body) and not downed:
			body.position.y = 0.58 + 0.035 * sin(time * (7.0 if moving else 2.2) + phase) + attack_weight * 0.05
			body.rotation.z = sin(time * (8.0 if moving else 2.4) + phase) * (0.035 if moving else 0.012) - attack_weight * 0.12
		var leg_index := 0
		for child in node.get_children():
			if child is MeshInstance3D and str(child.name) == "Leg":
				var leg := child as MeshInstance3D
				if downed:
					leg.rotation.z = 0.0
				else:
					leg.rotation.z = sin(time * 10.0 + phase + float(leg_index % 2) * PI) * (0.34 if moving else (0.12 if attack_weight > 0.0 else 0.025))
				leg_index += 1


func _update_spawning(delta: float) -> void:
	var depth := int(state["max_depth"])
	if depth < 20:
		return
	enemy_timer += delta
	enemy_ambush_cooldown = maxf(0.0, enemy_ambush_cooldown - delta)
	var boss_alive := false
	for enemy in enemies:
		if bool(enemy.get("boss", false)):
			boss_alive = true
			break
	var enemy_limit := 4 if depth < 120 else 6
	var spawn_interval := maxf(7.0, 11.0 - float(depth) * 0.010)
	if enemy_timer >= spawn_interval and enemies.size() < enemy_limit:
		enemy_timer = 0.0
		var spawn_boss := depth >= 140 and not boss_alive and rng.randf() < 0.18
		_spawn_enemy(spawn_boss, _random_excavated_column())


func _random_excavated_column() -> Vector2i:
	var choices: Array[Vector2i] = []
	for z in range(DIG_MIN, DIG_MAX + 1):
		for x in range(DIG_MIN, DIG_MAX + 1):
			if column_depths[_column_index(x, z)] > 0:
				choices.append(Vector2i(x, z))
	if choices.is_empty():
		return _random_column()
	return choices[rng.randi_range(0, choices.size() - 1)]


func _spawn_enemy(force_boss: bool = false, spawn_cell: Vector2i = Vector2i(-1, -1)) -> void:
	var depth := int(state["max_depth"])
	var spec: Dictionary = {}
	var wants_boss := force_boss
	if wants_boss:
		var available_bosses: Array[Dictionary] = []
		for entry in ENEMY_BOSSES:
			if depth >= int(entry["min_depth"]):
				available_bosses.append(entry)
		if available_bosses.is_empty():
			wants_boss = false
		else:
			spec = available_bosses[boss_spawn_index % available_bosses.size()].duplicate(true)
			boss_spawn_index += 1
	if not wants_boss:
		var available: Array[Dictionary] = []
		for entry in ENEMY_TYPES:
			if depth >= int(entry["min_depth"]):
				available.append(entry)
		if available.is_empty():
			return
		spec = available[rng.randi_range(0, available.size() - 1)].duplicate(true)

	var model_id := str(spec["model"])
	var scene: PackedScene = enemy_scene_cache.get(model_id) as PackedScene
	if scene == null:
		var loaded_resource: Resource = load("res://assets/enemies/voxel_monsters/%s.glb" % model_id)
		if not loaded_resource is PackedScene:
			push_warning("Enemy GLB could not be loaded: " + model_id)
			return
		scene = loaded_resource as PackedScene
		enemy_scene_cache[model_id] = scene

	if spawn_cell.x < DIG_MIN or spawn_cell.x > DIG_MAX or spawn_cell.y < DIG_MIN or spawn_cell.y > DIG_MAX:
		spawn_cell = _random_excavated_column()

	var body := StaticBody3D.new()
	body.name = "MineEnemy_%s_%d" % [model_id, Time.get_ticks_msec()]
	body.collision_layer = 1
	body.collision_mask = 0

	var visual_instance := scene.instantiate()
	if not visual_instance is Node3D:
		visual_instance.queue_free()
		body.queue_free()
		return
	var visual := visual_instance as Node3D
	visual.name = "VoxelEnemyModel"
	visual.scale = Vector3.ONE * float(spec["scale"])
	body.add_child(visual)

	var enemy_height := float(spec["height"])
	var is_boss := bool(spec.get("boss", false))
	var hit_shape := SphereShape3D.new()
	hit_shape.radius = 1.05 if is_boss else 0.62
	var collision := CollisionShape3D.new()
	collision.name = "EnemyPickCollider"
	collision.shape = hit_shape
	collision.position.y = enemy_height * 0.52
	body.add_child(collision)

	var enemy_id: int = int(Time.get_ticks_msec()) + rng.randi_range(0, 100000)
	body.set_meta("enemy_id", enemy_id)

	# Враг появляется на полу уже вскрытой колонны, а не падает с поверхности.
	var spawn_position := Vector3(
		_grid_to_world(spawn_cell.x),
		_floor_y(spawn_cell.x, spawn_cell.y) + float(spec["float"]) + 0.06,
		_grid_to_world(spawn_cell.y)
	)
	body.position = spawn_position

	var active_geology := _mine_geology_data(str(_get_active_mine().get("geology", "balanced")))
	var max_hp := int(round((int(spec["hp"]) + int(depth * float(spec["hp_depth"]))) * float(active_geology.get("enemy_hp_mult", 1.0))))
	var nameplate := Label3D.new()
	nameplate.name = "EnemyNameplate"
	nameplate.text = "%s  ·  %d / %d HP" % [str(spec["name"]), max_hp, max_hp]
	nameplate.font_size = 34 if not is_boss else 42
	nameplate.pixel_size = 0.008
	nameplate.outline_size = 7
	nameplate.outline_modulate = Color("#1c1722")
	nameplate.modulate = Color("#ffe9c2") if not is_boss else Color("#ffb36b")
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.no_depth_test = true
	nameplate.position = Vector3(0.0, enemy_height + 0.28, 0.0)
	body.add_child(nameplate)
	world_root.add_child(body)

	var enemy: Dictionary = {
		"id": enemy_id,
		"node": body,
		"visual": visual,
		"base_scale": visual.scale,
		"label": nameplate,
		"type": model_id,
		"name": str(spec["name"]),
		"hp": max_hp,
		"max_hp": max_hp,
		"speed": float(spec["speed"]) + minf(0.35, float(depth) * 0.0015),
		"reward": int(spec["reward"]) + int(depth * 0.7),
		"attack": str(spec["attack"]),
		"attack_damage": 6.0 + float(depth) * 0.045 + (8.0 if is_boss else 0.0),
		"attack_timer": rng.randf_range(0.35, 1.1),
		"float": float(spec["float"]),
		"damage_scale": float(spec["damage_scale"]),
		"boss": is_boss,
		"phase": rng.randf_range(0.0, TAU),
		"hit_timer": 0.0,
		"attack_anim": 0.0,
		"charge_time": 0.0,
		"charge_cd": rng.randf_range(1.5, 4.5),
		"collision_radius": hit_shape.radius,
		"spawn_cell": spawn_cell
	}
	enemies.append(enemy)
	if is_boss:
		status_label.text = "⚠ БОСС ШАХТЫ: %s вышел на ярус %d м!" % [str(enemy["name"]), depth]
		status_timer = 4.5
	else:
		status_label.text = "⚠ Вскрыта полость! %s напал на бригаду." % str(enemy["name"])
		status_timer = 3.0


func _nearest_capybara_target(from_position: Vector3) -> Dictionary:
	var best_node: Node3D = player
	var best_worker_index := -1
	var best_distance := from_position.distance_to(player.position) if is_instance_valid(player) else INF
	for worker_index in range(workers.size()):
		var worker: Dictionary = workers[worker_index]
		if float(worker.get("hp", 0.0)) <= 0.0 or float(worker.get("downed_timer", 0.0)) > 0.0:
			continue
		var worker_node := worker.get("node") as Node3D
		if not is_instance_valid(worker_node):
			continue
		var candidate_distance := from_position.distance_to(worker_node.position)
		if candidate_distance < best_distance:
			best_distance = candidate_distance
			best_node = worker_node
			best_worker_index = worker_index
	if not is_instance_valid(best_node):
		return {}
	return {"node": best_node, "worker_index": best_worker_index}


func _update_enemies(delta: float) -> void:
	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[index]
		var node := enemy.get("node") as Node3D
		if not is_instance_valid(node):
			enemies.remove_at(index)
			continue

		var target_info := _nearest_capybara_target(node.position)
		var target_node := target_info.get("node") as Node3D
		if not is_instance_valid(target_node):
			continue
		var destination := Vector2(target_node.position.x, target_node.position.z)
		var current := Vector2(node.position.x, node.position.z)
		var distance := current.distance_to(destination)
		var attack_type := str(enemy["attack"])
		var attack_range := 3.3 if attack_type == "ranged" else 1.35 + float(enemy["collision_radius"]) * 0.35
		var speed := float(enemy["speed"]) * maxf(0.40, 1.0 - 0.06 * float(_base_level("watchtower")))

		if attack_type == "charge":
			enemy["charge_cd"] = maxf(0.0, float(enemy["charge_cd"]) - delta)
			enemy["charge_time"] = maxf(0.0, float(enemy["charge_time"]) - delta)
			if float(enemy["charge_cd"]) <= 0.0 and distance > 2.4:
				enemy["charge_time"] = 0.95
				enemy["charge_cd"] = 5.0
			if float(enemy["charge_time"]) > 0.0:
				speed *= 2.1

		if distance > attack_range:
			var next := current.move_toward(destination, speed * delta)
			var pit_limit := (float(DIG_MAX - GRID_CENTER) + 0.30) * CELL_SIZE
			node.position.x = clampf(next.x, -pit_limit, pit_limit)
			node.position.z = clampf(next.y, -pit_limit, pit_limit)

		enemy["hit_timer"] = maxf(0.0, float(enemy.get("hit_timer", 0.0)) - delta)
		enemy["attack_anim"] = maxf(0.0, float(enemy.get("attack_anim", 0.0)) - delta)
		var phase_time := Time.get_ticks_msec() * 0.006 + float(enemy["phase"])
		var bob := 0.045 * sin(phase_time)
		var floor_y := _floor_y_from_position(node.position.x, node.position.z)
		var desired_y := floor_y + float(enemy["float"]) + bob + 0.04
		# Высота каждый кадр привязана к текущему полу, поэтому враг не проваливается между ярусами.
		node.position.y = move_toward(node.position.y, desired_y, delta * 6.0)
		var look_vector := destination - Vector2(node.position.x, node.position.z)
		if look_vector.length() > 0.02:
			node.rotation.y = atan2(look_vector.x, look_vector.y)

		var visual := enemy.get("visual") as Node3D
		var base_scale: Vector3 = enemy["base_scale"]
		if is_instance_valid(visual):
			var hit_weight := clampf(float(enemy["hit_timer"]) / 0.22, 0.0, 1.0)
			var attack_weight := clampf(float(enemy["attack_anim"]) / 0.42, 0.0, 1.0)
			if str(enemy["type"]).begins_with("slime"):
				var squash := 0.045 * sin(phase_time * 1.7)
				visual.scale = Vector3(base_scale.x * (1.0 + squash * 0.45 + hit_weight * 0.18), base_scale.y * (1.0 - squash - hit_weight * 0.22), base_scale.z * (1.0 + squash * 0.45 + hit_weight * 0.18))
			elif float(enemy["float"]) > 0.2:
				visual.scale = base_scale * (1.0 + attack_weight * 0.08 - hit_weight * 0.08)
				visual.rotation.z = 0.035 * sin(phase_time * 0.75) + hit_weight * 0.12
			else:
				visual.scale = base_scale * Vector3(1.0 + attack_weight * 0.12 - hit_weight * 0.10, 1.0 - attack_weight * 0.12 + hit_weight * 0.16, 1.0 + attack_weight * 0.12 - hit_weight * 0.10)
				visual.rotation.z = -attack_weight * 0.16 + hit_weight * 0.14

		enemy["attack_timer"] = maxf(0.0, float(enemy.get("attack_timer", 0.8)) - delta)
		var remaining := Vector2(node.position.x, node.position.z).distance_to(destination)
		if remaining <= attack_range + 0.15 and float(enemy["attack_timer"]) <= 0.0:
			enemy["attack_anim"] = 0.42
			_resolve_enemy_attack(enemy, target_info)
			enemy["attack_timer"] = 0.90 if bool(enemy["boss"]) else (1.45 if attack_type == "ranged" else 1.10)
		enemies[index] = enemy


func _resolve_enemy_attack(enemy: Dictionary, target_info: Dictionary = {}) -> void:
	if target_info.is_empty() and is_instance_valid(enemy.get("node") as Node3D):
		target_info = _nearest_capybara_target((enemy["node"] as Node3D).position)
	if target_info.is_empty():
		return

	var attack := str(enemy["attack"])
	var enemy_name := str(enemy["name"])
	_play_sfx("enemy_attack")
	var damage := float(enemy.get("attack_damage", 6.0))
	match attack:
		"ranged":
			damage *= 1.20
			status_label.text = "%s атакует издалека!" % enemy_name
		"burn":
			damage *= 1.18
			status_label.text = "%s обжигает бригаду!" % enemy_name
		"drain":
			damage *= 1.10
			if rng.randf() < 0.12 and int(state["gems"]) > 0:
				state["gems"] = int(state["gems"]) - 1
				status_label.text = "%s вытянул самоцвет!" % enemy_name
		"stun":
			damage *= 0.90
			status_label.text = "%s сбивает капибару с ритма!" % enemy_name
		"web":
			damage *= 0.82
			status_label.text = "%s замедляет рабочую площадку паутиной!" % enemy_name
		"steal":
			var loss := mini(int(state["coins"]), maxi(1, int(round(float(state["coins"]) * 0.015))))
			state["coins"] = maxi(0, int(state["coins"]) - loss)
			status_label.text = "%s стащил %s монет!" % [enemy_name, _format_number(loss)]
		"boss":
			damage *= 1.75
			status_label.text = "БОСС %s наносит сокрушительный удар!" % enemy_name
		_:
			status_label.text = "%s атакует капибару!" % enemy_name

	damage *= _enemy_damage_multiplier()
	var worker_index := int(target_info.get("worker_index", -1))
	if worker_index >= 0:
		_damage_worker(worker_index, damage, enemy_name)
	else:
		_damage_player(damage, enemy_name)
	status_timer = 3.2 if bool(enemy["boss"]) else 2.4


func _enemy_damage_multiplier() -> float:
	var capital_reduction := 0.07 * float(_base_level("wall"))
	var local_reduction := 0.05 * float(_site_building_level("guard"))
	var result := maxf(0.35, 1.0 - capital_reduction - local_reduction)
	var active_site := _get_active_mine()
	if float(active_site.get("event_enemy_boost_time_left", 0.0)) > 0.0:
		result *= 1.20
	return result


func _damage_worker(worker_index: int, amount: float, source_name: String = "Враг") -> void:
	if worker_index < 0 or worker_index >= workers.size():
		return
	var worker: Dictionary = workers[worker_index]
	if float(worker.get("downed_timer", 0.0)) > 0.0:
		return
	var hp := maxf(0.0, float(worker.get("hp", 100.0)) - maxf(1.0, amount))
	worker["hp"] = hp
	var hp_label := worker.get("hp_label") as Label3D
	if is_instance_valid(hp_label):
		hp_label.text = "♥ %d / %d" % [int(round(hp)), int(round(float(worker.get("max_hp", 100.0))))]
		hp_label.visible = hp < float(worker.get("max_hp", 100.0))
		hp_label.modulate = Color("#a8f0a4") if hp > float(worker.get("max_hp", 100.0)) * 0.55 else (Color("#ffd27b") if hp > float(worker.get("max_hp", 100.0)) * 0.25 else Color("#ff7777"))
	if hp <= 0.0:
		var infirmary_level := _base_level("infirmary")
		worker["downed_timer"] = maxf(5.0, 12.0 - float(infirmary_level) * 0.55)
		var worker_node := worker.get("node") as Node3D
		if is_instance_valid(worker_node):
			var tumble := get_tree().create_tween()
			tumble.tween_property(worker_node, "rotation:z", -1.18 if rng.randf() < 0.5 else 1.18, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			worker_node.position += Vector3(rng.randf_range(-0.22, 0.22), 0.0, rng.randf_range(-0.22, 0.22))
		worker["target"] = Vector2i(-1, -1)
		if is_instance_valid(hp_label):
			hp_label.text = "ОГЛУШЁН"
			hp_label.visible = true
			hp_label.modulate = Color("#ffbd77")
		status_label.text = "%s вывел капибару из строя! Лазарет ускоряет восстановление." % source_name
	else:
		status_label.text = "%s ранил капибару! Осталось %d HP." % [source_name, int(round(hp))]
	workers[worker_index] = worker
	status_timer = 2.2


func _damage_player(amount: float, source_name: String = "Враг") -> void:
	player_hp = maxf(0.0, player_hp - maxf(1.0, amount))
	player_regen_delay = 7.0
	if is_instance_valid(player_hp_label):
		player_hp_label.text = "♥ %d / %d" % [int(round(player_hp)), int(round(player_max_hp))]
	if player_hp <= 0.0:
		var lost := mini(int(state["coins"]), int(round(float(state["coins"]) * 0.04)))
		state["coins"] = maxi(0, int(state["coins"]) - lost)
		player_hp = player_max_hp * 0.5
		is_player_mining = false
		is_player_moving = false
		status_label.text = "Капибара ранена! Бригада отступает, потеряно %s монет." % _format_number(lost)
	else:
		status_label.text = "%s ранит главную капибару! Здоровье: %d / %d." % [source_name, int(round(player_hp)), int(round(player_max_hp))]
	status_timer = 2.5


func _update_player_health(delta: float) -> void:
	player_max_hp = 120.0 * (1.0 + 0.08 * float(_base_level("infirmary")))
	player_hp = minf(player_hp, player_max_hp)
	if player_regen_delay > 0.0:
		player_regen_delay = maxf(0.0, player_regen_delay - delta)
	else:
		player_hp = move_toward(player_hp, player_max_hp, 3.0 * delta)
	if is_instance_valid(player_hp_label):
		player_hp_label.text = "♥ %d / %d" % [int(round(player_hp)), int(round(player_max_hp))]


func _update_capybara_combat(delta: float) -> void:
	if workers.is_empty() or enemies.is_empty():
		return
	for worker_index in range(workers.size()):
		var worker: Dictionary = workers[worker_index]
		if float(worker.get("downed_timer", 0.0)) > 0.0 or float(worker.get("hp", 0.0)) <= 0.0:
			continue
		var node := worker.get("node") as Node3D
		if not is_instance_valid(node):
			continue
		var combat_timer := maxf(0.0, float(worker.get("combat_timer", 0.0)) - delta)
		var nearest_id := -1
		var nearest_distance := 3.45
		for enemy in enemies:
			var enemy_node := enemy.get("node") as Node3D
			if not is_instance_valid(enemy_node):
				continue
			var distance := Vector2(node.position.x, node.position.z).distance_to(Vector2(enemy_node.position.x, enemy_node.position.z))
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_id = int(enemy["id"])
		if nearest_id >= 0 and combat_timer <= 0.0:
			var worker_type: Dictionary = worker["type"]
			var worker_traits: Dictionary = worker.get("traits", {})
			var damage := float(worker_type["damage"]) * 0.42 * float(worker_traits.get("damage_mult", 1.0))
			damage *= 1.0 + 0.12 * float(_base_level("guild"))
			match str(worker_type["id"]):
				"guardian":
					damage *= 1.65
				"scout":
					damage *= 1.18
				"bomber", "dyn":
					damage *= 1.25
			_damage_enemy(nearest_id, maxi(1, int(round(damage))))
			worker["attack_anim"] = 0.28
			var arm := worker.get("arm") as Node3D
			if is_instance_valid(arm):
				arm.rotation.z = -1.5
			_play_sfx("capybara_battle")
			combat_timer = maxf(0.55, 1.20 / maxf(0.5, float(worker_type["rate"])))
		worker["combat_timer"] = combat_timer
		workers[worker_index] = worker


func _damage_enemy(enemy_id: int, damage: int) -> void:
	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[index]
		if int(enemy["id"]) != enemy_id:
			continue
		var scaled_damage := maxi(1, int(round(float(damage) * float(enemy["damage_scale"]))))
		_play_sfx("enemy_hit")
		enemy["hp"] = int(enemy["hp"]) - scaled_damage
		enemy["hit_timer"] = 0.22
		var hit_node := enemy.get("node") as Node3D
		if is_instance_valid(hit_node):
			_spawn_enemy_hit_sparks(hit_node.position + Vector3(0.0, 0.75, 0.0), Color("#ffe3a6"))
		var label: Label3D = enemy["label"]
		if is_instance_valid(label):
			label.text = "%s  ·  %d / %d HP" % [str(enemy["name"]), maxi(0, int(enemy["hp"])), int(enemy["max_hp"])]
		if int(enemy["hp"]) <= 0:
			var reward := int(enemy["reward"])
			_animate_enemy_death(enemy)
			state["coins"] = int(state["coins"]) + reward
			_play_sfx("enemy_down")
			if bool(enemy["boss"]):
				state["gems"] = int(state["gems"]) + 2
				status_label.text = "БОСС %s повержен! +%s монет и 2 самоцвета!" % [str(enemy["name"]), _format_number(reward)]
			else:
				status_label.text = "%s повержен! +%s монет" % [str(enemy["name"]), _format_number(reward)]
			enemies.remove_at(index)
		else:
			enemies[index] = enemy
			status_label.text = "%s получает %d урона! Осталось %d / %d HP" % [
				str(enemy["name"]), scaled_damage, int(enemy["hp"]), int(enemy["max_hp"])
			]
		status_timer = 2.4
		_refresh_ui()
		return

func _camera_cutaway_edge() -> int:
	var direction_x := sin(camera_angle)
	var direction_z := cos(camera_angle)
	if absf(direction_x) > absf(direction_z):
		return 1 if direction_x >= 0.0 else 0
	return 3 if direction_z >= 0.0 else 2


func _is_cutaway_block(key: Vector3i) -> bool:
	if not camera_cutaway_enabled:
		return false
	match _camera_cutaway_edge():
		0:
			return key.x <= DIG_MIN
		1:
			return key.x >= DIG_MAX
		2:
			return key.z <= DIG_MIN
		3:
			return key.z >= DIG_MAX
	return false


func _refresh_cutaway_visibility() -> void:
	for key_variant in blocks.keys():
		var block: Dictionary = blocks[key_variant]
		var node: Node3D = block.get("node") as Node3D
		if not is_instance_valid(node):
			continue
		var hidden := _is_cutaway_block(key_variant as Vector3i)
		node.visible = not hidden
		for child in node.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).disabled = hidden


func _trigger_camera_shake(strength: float = 0.16, duration: float = 0.24) -> void:
	camera_shake_strength = maxf(camera_shake_strength, strength)
	camera_shake_time = maxf(camera_shake_time, duration)


func _update_camera(delta: float) -> void:
	if not is_instance_valid(camera):
		return
	var deepest_visual := _visual_depth_units(_deepest_column())
	var maximum_focus := float(deepest_visual) + 6.0
	if camera_view_mode == "surface":
		camera_focus_depth = lerpf(camera_focus_depth, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		camera_distance = clampf(camera_distance, 18.0, 180.0)
	else:
		if camera_auto_follow:
			var ideal_focus := float(deepest_visual) * 0.49
			camera_focus_depth = lerpf(camera_focus_depth, ideal_focus, clampf(delta * 2.6, 0.0, 1.0))
		camera_focus_depth = clampf(camera_focus_depth, -2.0, maximum_focus)
		if camera_auto_zoom:
			var fit_distance := maxf(24.0, float(deepest_visual) * 1.02 + 15.0)
			camera_distance = lerpf(camera_distance, fit_distance, clampf(delta * 1.5, 0.0, 1.0))

	var target := Vector3(
		world_root.position.x + camera_focus_world.x,
		-camera_focus_depth * LAYER_HEIGHT,
		world_root.position.z + camera_focus_world.y
	)
	var horizontal := sin(camera_pitch) * camera_distance
	var vertical := cos(camera_pitch) * camera_distance
	var offset := Vector3(
		sin(camera_angle) * horizontal,
		vertical,
		cos(camera_angle) * horizontal
	)
	var desired := target + offset
	camera_shake_time = maxf(0.0, camera_shake_time - delta)
	var shake_weight := clampf(camera_shake_time / 0.24, 0.0, 1.0)
	if shake_weight > 0.0:
		var shake_phase := Time.get_ticks_msec() * 0.075
		desired += Vector3(
			sin(shake_phase) * camera_shake_strength * shake_weight,
			cos(shake_phase * 1.31) * camera_shake_strength * 0.42 * shake_weight,
			sin(shake_phase * 0.83) * camera_shake_strength * shake_weight
		)
	else:
		camera_shake_strength = 0.0
	var blend := clampf(1.0 - exp(-delta * 5.0), 0.0, 1.0)
	camera.position = camera.position.lerp(desired, blend)
	camera.look_at(target, Vector3.UP)

	var edge := _camera_cutaway_edge()
	if edge != camera_last_cutaway_edge:
		camera_last_cutaway_edge = edge
		_refresh_cutaway_visibility()

func _rebirth_cost() -> int:
	return 30 * (int(state["rebirths"]) + 1)


func _reset_all_mine_progress() -> void:
	var sites: Array = state.get("mine_sites", [])
	for site_index in range(sites.size()):
		if not sites[site_index] is Dictionary:
			continue
		var site: Dictionary = sites[site_index]
		var empty_columns: Array = []
		empty_columns.resize(GRID_SIZE * GRID_SIZE)
		for column_index in range(empty_columns.size()):
			empty_columns[column_index] = 0
		site["column_depths"] = empty_columns
		site["max_depth"] = 0
		site["goal_index"] = 0
		site["secret_room_next_depth"] = 30
		site["secret_room_pending"] = []
		site["secret_rooms_opened"] = 0
		_clear_site_incident_data(site)
		site["incident_cooldown"] = rng.randf_range(115.0, 175.0)
		sites[site_index] = site
	state["mine_sites"] = sites
	state["global_max_depth"] = 0
	state["max_depth"] = 0
	state["goal_index"] = 0
	state["secret_room_next_depth"] = 30
	state["secret_room_pending"] = []
	state["secret_rooms_opened"] = 0
	for column_index in range(column_depths.size()):
		column_depths[column_index] = 0


func _do_rebirth() -> void:
	if _global_max_depth() < REBIRTH_DEPTH or int(state["gems"]) < _rebirth_cost():
		return
	state["gems"] = int(state["gems"]) - _rebirth_cost()
	state["rebirths"] = int(state["rebirths"]) + 1
	state["coins"] = 30
	state["max_depth"] = 0
	state["goal_index"] = 0
	state["skills"] = {}
	state["worker_counts"] = {}
	state["worker_levels"] = {}
	state["worker_traits"] = {}
	state["secret_room_pending"] = []
	state["secret_room_next_depth"] = 30
	state["expedition_active"] = false
	state["expedition_time"] = 0.0
	state["expedition_power"] = 0
	state["giant_time"] = 0.0
	state["fever_time"] = 0.0
	state["giant_cd"] = 0.0
	state["fever_cd"] = 0.0
	_reset_all_mine_progress()
	_reset_mine_world()
	_refresh_mine_map_markers()
	_refresh_base_building_nodes()
	_refresh_site_building_nodes()
	status_label.text = "♻️ Перерождение! Все шахты очищены, инфраструктура сохранена. Доход теперь ×%.1f" % (1.0 + 0.5 * float(state["rebirths"]))
	status_timer = 3.0
	_refresh_ui()
	_save_game()


func _confirm_reset() -> void:
	confirmation_dialog.popup_centered()


func _reset_pit() -> void:
	state["coins"] = 30
	state["gems"] = 0
	state["max_depth"] = 0
	state["rebirths"] = 0
	state["goal_index"] = 0
	state["skills"] = {}
	state["worker_counts"] = {}
	state["worker_levels"] = {}
	state["worker_traits"] = {}
	state["base_buildings"] = {}
	state["forge_levels"] = {}
	state["forge_blueprints"] = 0
	state["secret_room_next_depth"] = 30
	state["secret_room_pending"] = []
	state["secret_rooms_opened"] = 0
	state["expedition_active"] = false
	state["expedition_time"] = 0.0
	state["expedition_power"] = 0
	state["expedition_runs"] = 0
	state["relics"] = [false, false, false, false, false, false, false, false]
	state["mine_sites"] = []
	state["active_mine_id"] = "mine_1"
	state["global_max_depth"] = 0
	state["offline_economy_reward"] = 0
	camera_focus_world = Vector2.ZERO
	camera_view_mode = "underground"
	mine_placement_mode = false
	state["giant_time"] = 0.0
	state["fever_time"] = 0.0
	state["giant_cd"] = 0.0
	state["fever_cd"] = 0.0
	_reset_mine_world()
	var empty_columns: Array = []
	empty_columns.resize(GRID_SIZE * GRID_SIZE)
	for column_index in range(empty_columns.size()):
		empty_columns[column_index] = 0
	state["mine_sites"] = [_make_mine_site("mine_1", "Главная шахта", 0.0, 0.0, empty_columns, 0)]
	state["active_mine_id"] = "mine_1"
	state["global_max_depth"] = 0
	world_root.position = Vector3.ZERO
	camera_focus_world = Vector2.ZERO
	camera_view_mode = "underground"
	mine_placement_mode = false
	_refresh_mine_map_markers()
	_refresh_base_building_nodes()
	_refresh_site_building_nodes()
	status_label.text = "Новая шахта готова. Удачной добычи!"
	status_timer = 2.5
	_refresh_ui()
	_save_game()


func _reset_mine_world() -> void:
	for worker in workers:
		var node: Node3D = worker["node"]
		if is_instance_valid(node):
			node.queue_free()
	workers.clear()
	for enemy in enemies:
		var node: Node3D = enemy["node"]
		if is_instance_valid(node):
			node.queue_free()
	enemies.clear()
	for room_node in secret_room_nodes.values():
		if is_instance_valid(room_node):
			(room_node as Node3D).queue_free()
	secret_room_nodes.clear()
	for drop in drops:
		var node: Node3D = drop["node"]
		if is_instance_valid(node):
			node.queue_free()
	drops.clear()
	for key_variant in blocks.keys():
		var block: Dictionary = blocks[key_variant]
		var node: Node3D = block["node"]
		if is_instance_valid(node):
			node.queue_free()
	blocks.clear()
	generated_layers.clear()
	for i in range(column_depths.size()):
		column_depths[i] = 0
	for depth in range(8):
		_ensure_layer(depth)
	for key_variant in blocks.keys():
		_refresh_block_node(key_variant as Vector3i)
	player.position = _floor_position(4, 4)
	player_target = player.position
	target_cell = Vector2i(4, 4)
	is_player_mining = false
	is_player_moving = false
	_refresh_average_depth()
	_update_camera(1.0)


func _state_defaults() -> Dictionary:
	var columns: Array[int] = []
	columns.resize(GRID_SIZE * GRID_SIZE)
	for i in range(columns.size()):
		columns[i] = 0
	return {
		"coins": 30, "gems": 0, "max_depth": 0, "rebirths": 0,
		"goal_index": 0, "skills": {}, "worker_counts": {}, "worker_levels": {},
		"base_buildings": {},
		"settings": {"graphics_quality": "medium", "audio_quality": "high", "master_volume": 0.82, "fullscreen": false},
		"worker_traits": {},
		"forge_levels": {},
		"forge_blueprints": 0,
		"secret_room_next_depth": 30,
		"secret_room_pending": [],
		"secret_rooms_opened": 0,
		"expedition_active": false,
		"expedition_time": 0.0,
		"expedition_power": 0,
		"expedition_runs": 0,
		"relics": [false, false, false, false, false, false, false, false],
		"column_depths": columns,
		"mine_sites": [], "active_mine_id": "mine_1", "global_max_depth": 0,
		"camera_view_mode": "underground", "camera_focus_world_x": 0.0, "camera_focus_world_z": 0.0,
		"giant_time": 0.0, "fever_time": 0.0, "giant_cd": 0.0, "fever_cd": 0.0
	}


func _save_game() -> void:
	_store_active_mine()
	state["column_depths"] = column_depths.duplicate()
	state["camera_section_version"] = 2
	state["camera_view_mode"] = camera_view_mode
	state["camera_focus_world_x"] = camera_focus_world.x
	state["camera_focus_world_z"] = camera_focus_world.y
	state["camera_angle"] = camera_angle
	state["camera_pitch"] = camera_pitch
	state["camera_distance"] = camera_distance
	state["camera_focus_depth"] = camera_focus_depth
	state["camera_auto_follow"] = camera_auto_follow
	state["camera_auto_zoom"] = camera_auto_zoom
	state["camera_cutaway_enabled"] = camera_cutaway_enabled
	var serialized := JSON.stringify(state, "\t")
	var temp_file := FileAccess.open(TEMP_SAVE_PATH, FileAccess.WRITE)
	if temp_file == null:
		push_warning("Не удалось открыть временный файл сохранения: %s" % TEMP_SAVE_PATH)
		return
	temp_file.store_string(serialized)
	temp_file.flush()
	temp_file.close()

	# Проверяем записанный JSON до того, как заменять последнее рабочее сохранение.
	var verify_file := FileAccess.open(TEMP_SAVE_PATH, FileAccess.READ)
	if verify_file == null:
		push_warning("Не удалось проверить временное сохранение.")
		return
	var verify_parser := JSON.new()
	var verify_error := verify_parser.parse(verify_file.get_as_text())
	verify_file.close()
	if verify_error != OK or not verify_parser.data is Dictionary:
		push_warning("Временное сохранение не прошло проверку JSON; прежний файл оставлен без изменений.")
		return

	var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var backup_absolute := ProjectSettings.globalize_path(BACKUP_SAVE_PATH)
	var temp_absolute := ProjectSettings.globalize_path(TEMP_SAVE_PATH)
	var had_previous := FileAccess.file_exists(SAVE_PATH)
	if had_previous:
		if FileAccess.file_exists(BACKUP_SAVE_PATH):
			DirAccess.remove_absolute(backup_absolute)
		var backup_error := DirAccess.rename_absolute(save_absolute, backup_absolute)
		if backup_error != OK:
			push_warning("Не удалось создать резервную копию сохранения: %s" % error_string(backup_error))
			return
	var commit_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
	if commit_error != OK:
		push_warning("Не удалось завершить запись сохранения: %s" % error_string(commit_error))
		if had_previous and FileAccess.file_exists(BACKUP_SAVE_PATH):
			DirAccess.rename_absolute(backup_absolute, save_absolute)
		return

func _load_game() -> void:
	state = _state_defaults()
	var parsed_save: Variant = null
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file != null:
			var primary_parser := JSON.new()
			var primary_error := primary_parser.parse(file.get_as_text())
			if primary_error == OK:
				parsed_save = primary_parser.data
			file.close()
	if not parsed_save is Dictionary and FileAccess.file_exists(BACKUP_SAVE_PATH):
		var backup_file := FileAccess.open(BACKUP_SAVE_PATH, FileAccess.READ)
		if backup_file != null:
			var backup_text := backup_file.get_as_text()
			backup_file.close()
			var backup_parser := JSON.new()
			var backup_error := backup_parser.parse(backup_text)
			if backup_error == OK and backup_parser.data is Dictionary:
				parsed_save = backup_parser.data
				# Не позволяем следующему автосохранению заменить рабочую резервную копию
				# повреждённым основным файлом, из которого только что восстановились.
				var restore_file := FileAccess.open(TEMP_SAVE_PATH, FileAccess.WRITE)
				if restore_file != null:
					restore_file.store_string(backup_text)
					restore_file.flush()
					restore_file.close()
					var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
					var temp_absolute := ProjectSettings.globalize_path(TEMP_SAVE_PATH)
					var backup_absolute := ProjectSettings.globalize_path(BACKUP_SAVE_PATH)
					DirAccess.remove_absolute(save_absolute)
					var restore_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
					if restore_error != OK:
						push_warning("Не удалось восстановить основной файл; резервная копия сохранена: %s" % error_string(restore_error))
				push_warning("Основное сохранение повреждено. Загружена резервная копия.")
	if parsed_save is Dictionary:
		for key in state.keys():
			if parsed_save.has(key):
				state[key] = parsed_save[key]
	elif not FileAccess.file_exists(SAVE_PATH) and FileAccess.file_exists(LEGACY_SAVE_PATH):
		var legacy := ConfigFile.new()
		if legacy.load(LEGACY_SAVE_PATH) == OK:
			state["coins"] = int(legacy.get_value("game", "coins", 30))
			state["gems"] = int(legacy.get_value("game", "gems", 0))
			state["max_depth"] = int(legacy.get_value("game", "depth", 0))
			state["rebirths"] = int(legacy.get_value("game", "rebirths", 0))
			state["worker_counts"]["miner"] = int(legacy.get_value("game", "workers", 0))
			state["skills"]["pick"] = int(legacy.get_value("game", "tools", 0))
			state["skills"]["auto"] = int(legacy.get_value("game", "team", 0))
			state["skills"]["geo"] = int(legacy.get_value("game", "magic", 0))
	var flags: Array = state.get("relics", [])
	while flags.size() < RELICS.size():
		flags.append(false)
	state["relics"] = flags.slice(0, RELICS.size())
	state["coins"] = maxi(0, int(state["coins"]))
	state["gems"] = maxi(0, int(state["gems"]))
	state["max_depth"] = clampi(int(state["max_depth"]), 0, MAX_DEPTH)
	state["rebirths"] = maxi(0, int(state["rebirths"]))
	state["goal_index"] = maxi(0, int(state["goal_index"]))
	if not state.get("worker_traits", {}) is Dictionary:
		state["worker_traits"] = {}
	if not state.get("forge_levels", {}) is Dictionary:
		state["forge_levels"] = {}
	if not state.get("secret_room_pending", []) is Array:
		state["secret_room_pending"] = []
	if not state.has("secret_room_next_depth") or int(state["secret_room_next_depth"]) <= 0:
		state["secret_room_next_depth"] = (int(floor(float(state["max_depth"]) / 30.0)) + 1) * 30
	state["expedition_active"] = bool(state.get("expedition_active", false))
	state["expedition_time"] = maxf(0.0, float(state.get("expedition_time", 0.0)))
	state["expedition_power"] = maxi(0, int(state.get("expedition_power", 0)))
	state["forge_blueprints"] = maxi(0, int(state.get("forge_blueprints", 0)))
	state["secret_rooms_opened"] = maxi(0, int(state.get("secret_rooms_opened", 0)))
	if int(state["secret_rooms_opened"]) == 0 and (state["secret_room_pending"] as Array).is_empty() and int(state["secret_room_next_depth"]) <= int(state["max_depth"]):
		state["secret_room_next_depth"] = (int(floor(float(state["max_depth"]) / 30.0)) + 1) * 30
	state["expedition_runs"] = maxi(0, int(state.get("expedition_runs", 0)))
	if not state.get("base_buildings", {}) is Dictionary:
		state["base_buildings"] = {}
	if not state.get("settings", {}) is Dictionary:
		state["settings"] = {"graphics_quality": "medium", "audio_quality": "high", "master_volume": 0.82, "fullscreen": false}
	var settings: Dictionary = state["settings"]
	settings["graphics_quality"] = str(settings.get("graphics_quality", "medium"))
	settings["audio_quality"] = str(settings.get("audio_quality", "high"))
	settings["master_volume"] = clampf(float(settings.get("master_volume", 0.82)), 0.0, 1.0)
	settings["fullscreen"] = bool(settings.get("fullscreen", false))
	var saved_columns: Array = state.get("column_depths", [])
	for i in range(column_depths.size()):
		column_depths[i] = clampi(int(saved_columns[i]) if i < saved_columns.size() else 0, 0, MAX_DEPTH)
	if saved_columns.is_empty() and int(state["max_depth"]) > 0:
		for z in range(DIG_MIN, DIG_MAX + 1):
			for x in range(DIG_MIN, DIG_MAX + 1):
				column_depths[_column_index(x, z)] = int(state["max_depth"])
	state["max_depth"] = maxi(int(state["max_depth"]), _deepest_column())
	if not state.get("mine_sites", []) is Array:
		state["mine_sites"] = []
	var loaded_sites: Array = state.get("mine_sites", [])
	if loaded_sites.is_empty():
		loaded_sites.append(_make_mine_site("mine_1", "Главная шахта", 0.0, 0.0, column_depths.duplicate(), int(state["max_depth"])))
		state["active_mine_id"] = "mine_1"
	else:
		for site_index in range(loaded_sites.size()):
			if not loaded_sites[site_index] is Dictionary:
				continue
			var site_data: Dictionary = loaded_sites[site_index]
			var site_columns: Array = site_data.get("column_depths", [])
			while site_columns.size() < GRID_SIZE * GRID_SIZE:
				site_columns.append(0)
			site_data["column_depths"] = site_columns.slice(0, GRID_SIZE * GRID_SIZE)
			site_data["max_depth"] = clampi(int(site_data.get("max_depth", 0)), 0, MAX_DEPTH)
			site_data["goal_index"] = maxi(0, int(site_data.get("goal_index", 0)))
			site_data["secret_room_next_depth"] = maxi(30, int(site_data.get("secret_room_next_depth", 30)))
			site_data["secret_room_pending"] = site_data.get("secret_room_pending", [])
			site_data["secret_rooms_opened"] = maxi(0, int(site_data.get("secret_rooms_opened", 0)))
			site_data["richness"] = clampf(float(site_data.get("richness", 1.0)), 0.75, 1.5)
			site_data["site_buildings"] = site_data.get("site_buildings", {})
			if not site_data["site_buildings"] is Dictionary:
				site_data["site_buildings"] = {}
			for site_building in SITE_BUILDINGS:
				var site_building_id := str(site_building["id"])
				site_data["site_buildings"][site_building_id] = clampi(int(site_data["site_buildings"].get(site_building_id, 0)), 0, int(site_building["max"]))
			site_data["ore_stock"] = maxf(0.0, float(site_data.get("ore_stock", 0.0)))
			site_data["ingot_stock"] = maxf(0.0, float(site_data.get("ingot_stock", 0.0)))
			site_data["economy_total_coins"] = maxi(0, int(site_data.get("economy_total_coins", 0)))
			site_data["economy_coin_remainder"] = clampf(float(site_data.get("economy_coin_remainder", 0.0)), 0.0, 0.999999)
			site_data["economy_timer"] = clampf(float(site_data.get("economy_timer", 0.0)), 0.0, 1.0)
			site_data["economy_last_unix"] = float(site_data.get("economy_last_unix", Time.get_unix_time_from_system()))
			site_data["active_event_id"] = str(site_data.get("active_event_id", ""))
			site_data["event_time_left"] = maxf(0.0, float(site_data.get("event_time_left", 0.0)))
			site_data["event_cooldown"] = maxf(0.0, float(site_data.get("event_cooldown", 90.0)))
			site_data["event_reward_coins"] = maxi(0, int(site_data.get("event_reward_coins", 0)))
			site_data["event_reward_gems"] = maxi(0, int(site_data.get("event_reward_gems", 0)))
			site_data["event_reward_blueprints"] = maxi(0, int(site_data.get("event_reward_blueprints", 0)))
			site_data["market_boost_time_left"] = maxf(0.0, float(site_data.get("market_boost_time_left", 0.0)))
			site_data["market_boost_mult"] = clampf(float(site_data.get("market_boost_mult", 1.0)), 1.0, 2.5)
			site_data["gem_boost_time_left"] = maxf(0.0, float(site_data.get("gem_boost_time_left", 0.0)))
			site_data["event_enemy_boost_time_left"] = maxf(0.0, float(site_data.get("event_enemy_boost_time_left", 0.0)))
			site_data["geology"] = str(site_data.get("geology", "balanced"))
			if str(_mine_geology_data(str(site_data["geology"]))["id"]) != str(site_data["geology"]):
				site_data["geology"] = "balanced"
			_ensure_site_contract(site_data)
			_ensure_site_incident(site_data)
			loaded_sites[site_index] = site_data
	var active_site_index := -1
	for site_index in range(loaded_sites.size()):
		if str((loaded_sites[site_index] as Dictionary).get("id", "")) == str(state.get("active_mine_id", "mine_1")):
			active_site_index = site_index
			break
	if active_site_index < 0:
		active_site_index = 0
	var active_site: Dictionary = loaded_sites[active_site_index]
	state["active_mine_id"] = str(active_site.get("id", "mine_1"))
	var active_columns: Array = active_site.get("column_depths", column_depths)
	for column_index in range(column_depths.size()):
		column_depths[column_index] = clampi(int(active_columns[column_index]) if column_index < active_columns.size() else 0, 0, MAX_DEPTH)
	active_site["column_depths"] = column_depths.duplicate()
	active_site["max_depth"] = maxi(int(active_site.get("max_depth", 0)), _deepest_column())
	state["max_depth"] = int(active_site["max_depth"])
	state["goal_index"] = maxi(0, int(active_site.get("goal_index", state["goal_index"])))
	state["secret_room_next_depth"] = maxi(30, int(active_site.get("secret_room_next_depth", state["secret_room_next_depth"])))
	state["secret_room_pending"] = active_site.get("secret_room_pending", state["secret_room_pending"])
	state["secret_rooms_opened"] = maxi(0, int(active_site.get("secret_rooms_opened", state["secret_rooms_opened"])))
	loaded_sites[active_site_index] = active_site
	state["mine_sites"] = loaded_sites
	_apply_offline_site_economy()
	var global_depth := maxi(int(state.get("global_max_depth", state["max_depth"])), int(state["max_depth"]))
	for site_value in loaded_sites:
		if site_value is Dictionary:
			global_depth = maxi(global_depth, int((site_value as Dictionary).get("max_depth", 0)))
	state["global_max_depth"] = global_depth
	camera_view_mode = str(state.get("camera_view_mode", "underground"))
	if camera_view_mode not in ["surface", "underground"]:
		camera_view_mode = "underground"
	camera_focus_world = Vector2(float(state.get("camera_focus_world_x", 0.0)), float(state.get("camera_focus_world_z", 0.0)))
	if int(state.get("camera_section_version", 0)) < 2:
		# Одноразовый переход на боковой вертикальный разрез, чтобы ось обзора не уходила вдоль поверхности.
		camera_angle = 0.0
		camera_pitch = 0.62
		camera_distance = 26.0
		camera_focus_depth = _visual_depth_units(int(state["max_depth"])) * 0.49
		camera_focus_world = Vector2.ZERO
		camera_view_mode = "underground"
		camera_auto_follow = true
		camera_auto_zoom = true
		camera_cutaway_enabled = true
		state["camera_section_version"] = 1
	else:
		camera_angle = float(state.get("camera_angle", 0.0))
		camera_pitch = clampf(float(state.get("camera_pitch", 0.62)), 0.32, 1.32)
		camera_distance = clampf(float(state.get("camera_distance", 26.0)), 10.0, 180.0)
		camera_focus_depth = maxf(0.0, float(state.get("camera_focus_depth", _visual_depth_units(int(state["max_depth"])) * 0.49)))
		camera_auto_follow = bool(state.get("camera_auto_follow", true))
		camera_auto_zoom = bool(state.get("camera_auto_zoom", true))
		camera_cutaway_enabled = bool(state.get("camera_cutaway_enabled", true))
	state["giant_time"] = 0.0
	state["fever_time"] = 0.0
	state["giant_cd"] = 0.0
	state["fever_cd"] = 0.0


func _deepest_column() -> int:
	var deepest := 0
	for value in column_depths:
		deepest = maxi(deepest, value)
	return deepest


func _base_level(building_id: String) -> int:
	var values: Dictionary = state.get("base_buildings", {})
	return maxi(0, int(values.get(building_id, 0)))


func _base_cost(building: Dictionary) -> int:
	var level := _base_level(str(building["id"]))
	return int(ceil(float(building["base"]) * pow(float(building["growth"]), float(level))))


func _build_base_page() -> void:
	for child in base_page.get_children():
		child.queue_free()
	base_buttons.clear()
	var intro := Label.new()
	intro.text = "Построй своё поселение на поверхности. Каждое здание усиливает шахту и работает постоянно. Улучшения сохраняются между сеансами."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("#b8c3e2"))
	base_page.add_child(intro)
	var summary := Label.new()
	summary.name = "BaseSummary"
	summary.add_theme_color_override("font_color", Color("#ffe08a"))
	summary.add_theme_font_size_override("font_size", 12)
	base_page.add_child(summary)
	for building in BASE_BUILDINGS:
		var id := str(building["id"])
		var row := _make_card(base_page, "%s %s" % [str(building["icon"]), str(building["name"])], str(building["desc"]))
		var right := VBoxContainer.new()
		right.custom_minimum_size.x = 102
		row.add_child(right)
		var level_label := Label.new()
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_label.add_theme_color_override("font_color", Color("#d6e0f1"))
		level_label.add_theme_font_size_override("font_size", 10)
		right.add_child(level_label)
		var button := _make_button("ПОСТРОИТЬ", true)
		button.custom_minimum_size.x = 98
		button.pressed.connect(_upgrade_base_building.bind(id))
		right.add_child(button)
		base_buttons[id] = {"button": button, "level": level_label}
	_refresh_base_building_ui()


func _build_site_page() -> void:
	for child in site_page.get_children():
		child.queue_free()
	site_building_buttons.clear()
	var intro := Label.new()
	intro.text = "Каждая шахта развивает собственную инфраструктуру. Улучшения действуют только на выбранной площадке и остаются после переключения."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("#b8c3e2"))
	site_page.add_child(intro)
	var summary := Label.new()
	summary.name = "SiteSummary"
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.add_theme_color_override("font_color", Color("#ffe08a"))
	summary.add_theme_font_size_override("font_size", 12)
	site_page.add_child(summary)
	var economy_summary := Label.new()
	economy_summary.name = "SiteEconomySummary"
	economy_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	economy_summary.add_theme_color_override("font_color", Color("#bce8ef"))
	economy_summary.add_theme_font_size_override("font_size", 12)
	site_page.add_child(economy_summary)
	var contract_header := Label.new()
	contract_header.text = "📜 КОНТРАКТ ШАХТЫ"
	contract_header.add_theme_color_override("font_color", Color("#ffe08a"))
	contract_header.add_theme_font_size_override("font_size", 14)
	site_page.add_child(contract_header)
	site_contract_label = Label.new()
	site_contract_label.name = "SiteContractSummary"
	site_contract_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	site_contract_label.add_theme_color_override("font_color", Color("#d7e8ff"))
	site_contract_label.add_theme_font_size_override("font_size", 12)
	site_page.add_child(site_contract_label)
	site_contract_button = _make_button("КОНТРАКТ В РАБОТЕ", false)
	site_contract_button.pressed.connect(_claim_site_contract)
	site_page.add_child(site_contract_button)
	site_economy_sell_button = _make_button("ПРОДАТЬ ВСЕ СЛИТКИ", false)
	site_economy_sell_button.pressed.connect(_sell_site_ingots.bind(true))
	site_page.add_child(site_economy_sell_button)
	for building in SITE_BUILDINGS:
		var id := str(building["id"])
		var row := _make_card(site_page, "%s %s" % [str(building["icon"]), str(building["name"])], str(building["desc"]))
		var right := VBoxContainer.new()
		right.custom_minimum_size.x = 112
		row.add_child(right)
		var level_label := Label.new()
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_label.add_theme_color_override("font_color", Color("#d6e0f1"))
		level_label.add_theme_font_size_override("font_size", 10)
		right.add_child(level_label)
		var cost_label := Label.new()
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.add_theme_color_override("font_color", Color("#b8c3e2"))
		cost_label.add_theme_font_size_override("font_size", 9)
		right.add_child(cost_label)
		var button := _make_button("ПОСТРОИТЬ", true)
		button.custom_minimum_size.x = 108
		button.pressed.connect(_upgrade_site_building.bind(id))
		right.add_child(button)
		site_building_buttons[id] = {"button": button, "level": level_label, "cost": cost_label}


func _site_building_level(building_id: String) -> int:
	var site := _get_active_mine()
	var values: Dictionary = site.get("site_buildings", {})
	return clampi(int(values.get(building_id, 0)), 0, 8)


func _site_building_cost(building: Dictionary) -> int:
	var level := _site_building_level(str(building["id"]))
	return int(ceil(float(building["base"]) * pow(float(building["growth"]), float(level))))


func _refresh_site_building_ui() -> void:
	if site_page == null:
		return
	var site := _get_active_mine()
	var total_levels := 0
	for building in SITE_BUILDINGS:
		var id := str(building["id"])
		var level := _site_building_level(id)
		total_levels += level
		var widgets: Dictionary = site_building_buttons.get(id, {})
		if widgets.is_empty():
			continue
		var max_level := int(building["max"])
		var cost := _site_building_cost(building)
		(widgets["level"] as Label).text = "УР. %d / %d" % [level, max_level]
		(widgets["cost"] as Label).text = "💰 %s" % _format_number(cost)
		var button: Button = widgets["button"]
		button.text = "МАКС" if level >= max_level else ("УЛУЧШИТЬ" if level > 0 else "ПОСТРОИТЬ")
		button.disabled = level >= max_level or int(state["coins"]) < cost
	if site_page.has_node("SiteSummary"):
		var geology := _mine_geology_data(str(site.get("geology", "balanced")))
		(site_page.get_node("SiteSummary") as Label).text = "%s · %s\nГлубина: %d м · Построек: %d / %d" % [
			str(site.get("name", "Шахта")),
			str(geology["name"]),
			int(site.get("max_depth", 0)),
			total_levels,
			SITE_BUILDINGS.size() * 8
		]
	if site_page.has_node("SiteEconomySummary"):
		var rates := _site_economy_rates(site)
		(site_page.get_node("SiteEconomySummary") as Label).text = "⛏ Руда: %.1f / %d\n🔥 Слитки: %.1f / %d\nПроизводство: +%.1f руды/мин · Переплавка: %.1f/мин · Продажа: %.1f/мин\nДоход шахт сети: %s монет" % [
			float(site.get("ore_stock", 0.0)), int(rates["capacity"]),
			float(site.get("ingot_stock", 0.0)), int(rates["capacity"]),
			rates["ore_per_min"], rates["smelt_per_min"], rates["sell_per_min"],
			_format_number(int(site.get("economy_total_coins", 0)))
		]
	if site_economy_sell_button != null:
		site_economy_sell_button.disabled = float(site.get("ingot_stock", 0.0)) < 0.01
		site_economy_sell_button.text = "ПРОДАТЬ СЛИТКИ · %.1f" % float(site.get("ingot_stock", 0.0))
	_refresh_site_contract_ui()


func _upgrade_site_building(building_id: String) -> void:
	var building: Dictionary = {}
	for item in SITE_BUILDINGS:
		if str(item["id"]) == building_id:
			building = item
			break
	if building.is_empty():
		return
	var index := _find_mine_site_index(str(state.get("active_mine_id", "mine_1")))
	if index < 0:
		return
	var sites: Array = state.get("mine_sites", [])
	var site: Dictionary = sites[index]
	var levels: Dictionary = site.get("site_buildings", {})
	var level := clampi(int(levels.get(building_id, 0)), 0, int(building["max"]))
	if level >= int(building["max"]):
		return
	var cost := int(ceil(float(building["base"]) * pow(float(building["growth"]), float(level))))
	if int(state["coins"]) < cost:
		status_label.text = "Не хватает монет для улучшения: %s" % str(building["name"])
		status_timer = 2.0
		return
	state["coins"] = int(state["coins"]) - cost
	levels[building_id] = level + 1
	site["site_buildings"] = levels
	sites[index] = site
	state["mine_sites"] = sites
	_refresh_site_building_nodes()
	_refresh_ui()
	_save_game()
	status_label.text = "%s улучшен на площадке «%s» до уровня %d." % [
		str(building["name"]), str(site.get("name", "Шахта")), level + 1
	]
	status_timer = 2.8


func _refresh_site_building_nodes() -> void:
	for node_value in site_building_nodes.values():
		var old_node := node_value as Node3D
		if is_instance_valid(old_node):
			old_node.queue_free()
	site_building_nodes.clear()
	if not is_instance_valid(world_root):
		return
	var site := _get_active_mine()
	var levels: Dictionary = site.get("site_buildings", {})
	var positions := {
		"lift": Vector3(-22.0, 0.0, -17.0),
		"refinery": Vector3(22.0, 0.0, -17.0),
		"survey": Vector3(-22.0, 0.0, -25.0),
		"guard": Vector3(22.0, 0.0, -25.0),
		"extractor": Vector3(-30.0, 0.0, -35.0),
		"smelter": Vector3(-10.0, 0.0, -35.0),
		"warehouse": Vector3(10.0, 0.0, -35.0),
		"trade_route": Vector3(30.0, 0.0, -35.0)
	}
	for building in SITE_BUILDINGS:
		var id := str(building["id"])
		var level := clampi(int(levels.get(id, 0)), 0, int(building["max"]))
		if level <= 0:
			continue
		var root := Node3D.new()
		root.name = "SiteBuilding_%s" % id
		root.position = positions[id]
		root.scale = Vector3.ONE * (1.0 + minf(0.20, float(level - 1) * 0.025))
		world_root.add_child(root)
		_create_site_building_visual(root, id, level)
		site_building_nodes[id] = root


func _create_site_building_visual(root: Node3D, id: String, level: int) -> void:
	var wood := _material(Color("#80502f"), 0.94)
	var dark_wood := _material(Color("#4d3023"), 0.96)
	var stone := _material(Color("#777b82"), 0.94)
	var metal := _material(Color("#788b9b"), 0.42, 0.48)
	var trim := _material(Color("#d8ad55"), 0.42, 0.18)
	var glow := _material(Color("#57c9dd"), 0.24, 0.12)
	glow.emission_enabled = true
	glow.emission = Color("#40cce6")
	glow.emission_energy_multiplier = 1.3
	_capybara_box(root, "SiteFoundation", Vector3(4.8, 0.26, 4.0), Vector3(0.0, 0.13, 0.0), stone)
	match id:
		"lift":
			for x_side in [-1.55, 1.55]:
				for z_side in [-1.25, 1.25]:
					_capybara_box(root, "LiftPost", Vector3(0.25, 4.7, 0.25), Vector3(x_side, 2.45, z_side), wood)
			_capybara_box(root, "LiftBeam", Vector3(3.7, 0.32, 0.34), Vector3(0.0, 4.7, -1.25), dark_wood)
			_capybara_box(root, "LiftCabin", Vector3(2.0, 1.35, 1.8), Vector3(0.0, 1.65, 0.0), wood)
			_capybara_box(root, "LiftRoof", Vector3(2.25, 0.22, 2.0), Vector3(0.0, 2.45, 0.0), trim)
			_capybara_box(root, "LiftDoor", Vector3(0.78, 1.0, 0.08), Vector3(0.0, 1.45, 0.95), dark_wood)
			var wheel := MeshInstance3D.new()
			var wheel_mesh := TorusMesh.new()
			wheel_mesh.inner_radius = 0.48
			wheel_mesh.outer_radius = 0.68
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(0.0, 4.12, -1.05)
			wheel.material_override = metal
			root.add_child(wheel)
			for i in range(mini(level, 6)):
				_capybara_box(root, "LiftMark_%d" % i, Vector3(0.22, 0.22, 0.22), Vector3(-1.1 + float(i) * 0.44, 0.31, 1.85), trim)
		"refinery":
			_capybara_box(root, "RefineryBody", Vector3(3.8, 2.1, 3.1), Vector3(0.0, 1.25, 0.0), wood)
			_capybara_box(root, "RefineryRoof", Vector3(4.1, 0.28, 3.45), Vector3(0.0, 2.45, 0.0), dark_wood)
			_capybara_box(root, "RefineryHatch", Vector3(1.35, 0.85, 0.15), Vector3(0.0, 0.9, 1.58), metal)
			_capybara_box(root, "RefineryPipe", Vector3(0.42, 2.5, 0.42), Vector3(1.1, 3.55, -0.65), metal)
			_capybara_box(root, "RefineryVent", Vector3(1.35, 0.18, 0.6), Vector3(1.1, 4.8, -0.65), trim)
			var tank := MeshInstance3D.new()
			var tank_mesh := CylinderMesh.new()
			tank_mesh.top_radius = 0.68
			tank_mesh.bottom_radius = 0.78
			tank_mesh.height = 1.4 + float(level) * 0.08
			tank.mesh = tank_mesh
			tank.position = Vector3(-1.0, 3.0, -0.35)
			tank.material_override = metal
			root.add_child(tank)
		"survey":
			_capybara_box(root, "SurveyBase", Vector3(3.1, 0.85, 2.7), Vector3(0.0, 0.55, 0.0), dark_wood)
			var mast := MeshInstance3D.new()
			var mast_mesh := CylinderMesh.new()
			mast_mesh.top_radius = 0.12
			mast_mesh.bottom_radius = 0.20
			mast_mesh.height = 4.7
			mast.mesh = mast_mesh
			mast.position.y = 3.0
			mast.material_override = metal
			root.add_child(mast)
			for crystal_index in range(3):
				var crystal := MeshInstance3D.new()
				var crystal_mesh := PrismMesh.new()
				crystal_mesh.size = Vector3(0.48, 1.35 + float(level) * 0.06, 0.48)
				crystal.mesh = crystal_mesh
				crystal.position = Vector3(-0.9 + float(crystal_index) * 0.9, 4.0 + float(crystal_index % 2) * 0.35, 0.0)
				crystal.material_override = glow
				root.add_child(crystal)
			var beacon := OmniLight3D.new()
			beacon.position = Vector3(0.0, 5.5, 0.0)
			beacon.light_color = Color("#4fe3ff")
			beacon.light_energy = 0.5 + float(level) * 0.08
			beacon.omni_range = 5.0 + float(level) * 0.25
			root.add_child(beacon)
		"extractor":
			_capybara_box(root, "ExtractorFrame", Vector3(3.7, 0.34, 3.1), Vector3(0.0, 0.35, 0.0), dark_wood)
			for x_side in [-1.2, 1.2]:
				_capybara_box(root, "ExtractorLeg", Vector3(0.30, 2.3, 0.30), Vector3(x_side, 1.35, 0.0), metal)
			var drill := MeshInstance3D.new()
			var drill_mesh := CylinderMesh.new()
			drill_mesh.top_radius = 0.10
			drill_mesh.bottom_radius = 0.65
			drill_mesh.height = 2.4 + float(level) * 0.16
			drill.mesh = drill_mesh
			drill.position = Vector3(0.0, 2.0, 0.0)
			drill.material_override = trim
			root.add_child(drill)
			_capybara_box(root, "ExtractorMast", Vector3(0.42, 3.6, 0.42), Vector3(0.0, 2.4, -1.15), wood)
		"smelter":
			_capybara_box(root, "SmelterBody", Vector3(3.7, 2.0, 3.1), Vector3(0.0, 1.15, 0.0), stone)
			_capybara_box(root, "SmelterFurnace", Vector3(1.5, 1.25, 0.55), Vector3(0.0, 0.9, 1.55), dark_wood)
			_capybara_box(root, "SmelterFire", Vector3(0.9, 0.62, 0.10), Vector3(0.0, 0.9, 1.87), glow)
			_capybara_box(root, "SmelterChimney", Vector3(0.7, 2.3, 0.7), Vector3(1.1, 3.2, -0.7), metal)
			var ingot := MeshInstance3D.new()
			var ingot_mesh := BoxMesh.new()
			ingot_mesh.size = Vector3(0.9, 0.23, 0.52)
			ingot.mesh = ingot_mesh
			ingot.position = Vector3(-0.95, 2.55, 1.25)
			ingot.material_override = trim
			root.add_child(ingot)
		"warehouse":
			_capybara_box(root, "WarehouseBody", Vector3(3.8, 2.2, 3.1), Vector3(0.0, 1.25, 0.0), wood)
			_capybara_box(root, "WarehouseRoof", Vector3(4.2, 0.28, 3.45), Vector3(0.0, 2.48, 0.0), dark_wood)
			for crate_index in range(mini(8, level + 2)):
				var crate := _capybara_box(root, "SupplyCrate_%d" % crate_index, Vector3(0.72, 0.68, 0.72), Vector3(-1.1 + float(crate_index % 3) * 1.1, 0.65 + float(int(crate_index / 3)) * 0.72, 1.5 if crate_index % 2 == 0 else -1.5), dark_wood)
				_capybara_box(root, "SupplyMark_%d" % crate_index, Vector3(0.76, 0.08, 0.76), crate.position + Vector3(0.0, 0.08, 0.0), trim)
		"trade_route":
			_capybara_box(root, "TradeStation", Vector3(3.7, 1.8, 3.0), Vector3(0.0, 1.1, 0.0), wood)
			_capybara_box(root, "TradeRoof", Vector3(4.1, 0.25, 3.4), Vector3(0.0, 2.2, 0.0), trim)
			for cart_x in [-1.0, 1.0]:
				var cart := _capybara_box(root, "TradeCart", Vector3(1.25, 0.7, 1.0), Vector3(cart_x, 0.55, 1.6), dark_wood)
				for wheel_x in [-0.48, 0.48]:
					var cart_wheel := MeshInstance3D.new()
					var cart_wheel_mesh := CylinderMesh.new()
					cart_wheel_mesh.top_radius = 0.22
					cart_wheel_mesh.bottom_radius = 0.22
					cart_wheel_mesh.height = 0.15
					cart_wheel_mesh.radial_segments = 10
					cart_wheel.mesh = cart_wheel_mesh
					cart_wheel.rotation.z = PI * 0.5
					cart_wheel.position = cart.position + Vector3(wheel_x, -0.25, 0.52)
					cart_wheel.material_override = metal
					root.add_child(cart_wheel)
		"guard":
			for x_side in [-1.45, 1.45]:
				for z_side in [-1.2, 1.2]:
					_capybara_box(root, "GuardPost", Vector3(0.34, 3.0, 0.34), Vector3(x_side, 1.65, z_side), wood)
			_capybara_box(root, "GuardPlatform", Vector3(3.5, 0.28, 3.0), Vector3(0.0, 3.1, 0.0), dark_wood)
			_capybara_box(root, "GuardCover", Vector3(3.8, 0.22, 3.25), Vector3(0.0, 4.2, 0.0), trim)
			_capybara_box(root, "GuardBanner", Vector3(0.12, 1.6, 0.12), Vector3(0.0, 5.05, -1.45), metal)
			_capybara_box(root, "GuardFlag", Vector3(1.0, 0.65, 0.10), Vector3(0.52, 5.32, -1.45), glow)
	var label := Label3D.new()
	label.text = "%s · ур. %d" % [str(_site_building_name(id)), level]
	label.font_size = 24
	label.pixel_size = 0.012
	label.outline_size = 6
	label.outline_modulate = Color("#171b20")
	label.modulate = Color("#ffe8b5")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position.y = 6.0
	root.add_child(label)


func _site_building_name(building_id: String) -> String:
	for building in SITE_BUILDINGS:
		if str(building["id"]) == building_id:
			return str(building["name"])
	return building_id


func _refresh_base_building_ui() -> void:
	if base_page == null:
		return
	var total_levels := 0
	for building in BASE_BUILDINGS:
		var id := str(building["id"])
		var level := _base_level(id)
		total_levels += level
		var widgets: Dictionary = base_buttons.get(id, {})
		if widgets.is_empty():
			continue
		var max_level := int(building["max"])
		var cost := _base_cost(building)
		(widgets["level"] as Label).text = "УР. %d / %d" % [level, max_level]
		var button: Button = widgets["button"]
		button.text = "МАКС" if level >= max_level else ("УЛУЧШИТЬ · %s" % _format_number(cost))
		button.disabled = level >= max_level or int(state["coins"]) < cost
	if base_page.has_node("BaseSummary"):
		(base_page.get_node("BaseSummary") as Label).text = "Уровней построек: %d · Всего типов: %d" % [total_levels, BASE_BUILDINGS.size()]


func _upgrade_base_building(building_id: String) -> void:
	var building: Dictionary = {}
	for item in BASE_BUILDINGS:
		if str(item["id"]) == building_id:
			building = item
			break
	if building.is_empty():
		return
	var level := _base_level(building_id)
	if level >= int(building["max"]):
		return
	var cost := _base_cost(building)
	if int(state["coins"]) < cost:
		status_label.text = "Не хватает монет для строительства: %s" % str(building["name"])
		status_timer = 2.0
		return
	state["coins"] = int(state["coins"]) - cost
	var buildings: Dictionary = state.get("base_buildings", {})
	buildings[building_id] = level + 1
	state["base_buildings"] = buildings
	_refresh_base_building_nodes()
	_refresh_ui()
	_save_game()
	status_label.text = "%s улучшена до уровня %d!" % [str(building["name"]), level + 1]
	status_timer = 2.5


func _refresh_base_building_nodes() -> void:
	for node_value in base_building_nodes.values():
		var old_node := node_value as Node3D
		if is_instance_valid(old_node):
			old_node.queue_free()
	base_building_nodes.clear()
	if not is_instance_valid(world_root):
		return
	# Старое поселение остаётся столицей первой шахты; новые площадки строят собственные объекты.
	if str(state.get("active_mine_id", "mine_1")) != "mine_1":
		return
	# Компактная деревня располагается за шахтным входом и видна в стандартном ракурсе камеры.
	var positions := {
		"barracks": Vector3(-9.0, 0.0, -8.5),
		"warehouse": Vector3(-9.0, 0.0, -14.2),
		"laboratory": Vector3(-15.0, 0.0, -8.5),
		"workshop": Vector3(-15.0, 0.0, -14.2),
		"watchtower": Vector3(9.0, 0.0, -8.5),
		"infirmary": Vector3(9.0, 0.0, -14.2),
		"guild": Vector3(15.0, 0.0, -8.5),
		"wall": Vector3(15.0, 0.0, -14.2)
	}
	for building in BASE_BUILDINGS:
		var id := str(building["id"])
		var level := _base_level(id)
		if level <= 0:
			continue
		var root := Node3D.new()
		root.name = "BaseBuilding_%s" % id
		root.position = positions[id]
		root.scale = Vector3.ONE * (1.0 + minf(0.18, float(level - 1) * 0.018))
		world_root.add_child(root)
		_create_base_building_visual(root, id, level)
		base_building_nodes[id] = root


func _create_base_building_visual(root: Node3D, id: String, level: int) -> void:
	var wood := _material(Color("#80502f"), 0.92)
	var dark_wood := _material(Color("#4d3023"), 0.96)
	var roof := _material(Color("#a54c32"), 0.84)
	var stone := _material(Color("#777b82"), 0.94)
	var trim := _material(Color("#d8ad55"), 0.42, 0.18)
	var glass := _material(Color("#57c9dd"), 0.25, 0.12)
	var glow := _material(Color("#ffb447"), 0.3, 0.0)
	glow.emission_enabled = true
	glow.emission = Color("#d86a1b")
	_capybara_box(root, "Foundation", Vector3(5.1, 0.28, 4.2), Vector3(0, 0.14, 0), stone)
	match id:
		"barracks":
			_capybara_box(root, "BarracksBody", Vector3(4.1, 2.5, 3.2), Vector3(0, 1.52, 0), wood)
			_capybara_box(root, "BarracksRoofFront", Vector3(4.45, 0.34, 1.85), Vector3(0, 2.95, -0.72), roof)
			_capybara_box(root, "BarracksRoofBack", Vector3(4.45, 0.34, 1.85), Vector3(0, 2.95, 0.72), roof)
			_capybara_box(root, "BarracksDoor", Vector3(0.95, 1.65, 0.10), Vector3(0, 0.97, 1.62), dark_wood)
			for i in range(mini(level, 5)):
				_capybara_box(root, "BarracksBanner_%d" % i, Vector3(0.30, 1.3, 0.08), Vector3(-1.45 + float(i) * 0.72, 1.2, 1.68), trim)
		"warehouse":
			_capybara_box(root, "WarehouseBody", Vector3(4.4, 2.4, 3.6), Vector3(0, 1.45, 0), wood)
			_capybara_box(root, "WarehouseRoof", Vector3(4.8, 0.32, 3.9), Vector3(0, 2.82, 0), roof)
			for i in range(mini(level + 1, 6)):
				var crate := _capybara_box(root, "WarehouseCrate_%d" % i, Vector3(0.72, 0.72, 0.72), Vector3(-1.2 + float(i % 3) * 1.15, 0.72, -0.65 + float(int(i / 3)) * 1.25), dark_wood)
				_capybara_box(root, "CrateBand_%d" % i, Vector3(0.76, 0.10, 0.76), crate.position + Vector3(0, 0.12, 0), trim)
		"laboratory":
			_capybara_box(root, "LabBody", Vector3(3.9, 2.35, 3.2), Vector3(0, 1.38, 0), stone)
			_capybara_box(root, "LabRoof", Vector3(4.3, 0.28, 3.55), Vector3(0, 2.66, 0), roof)
			for i in range(3):
				var flask := MeshInstance3D.new()
				var flask_mesh := CylinderMesh.new()
				flask_mesh.top_radius = 0.22
				flask_mesh.bottom_radius = 0.38
				flask_mesh.height = 0.85 + float(i % 2) * 0.25
				flask.mesh = flask_mesh
				flask.position = Vector3(-1.0 + float(i) * 1.0, 1.9, 1.7)
				flask.material_override = glass
				root.add_child(flask)
			var crystal := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(0.6, 1.15 + float(level) * 0.08, 0.6)
			crystal.mesh = prism
			crystal.position = Vector3(0, 3.25, 0)
			crystal.material_override = glass
			root.add_child(crystal)
		"workshop":
			_capybara_box(root, "WorkshopBody", Vector3(4.1, 2.45, 3.2), Vector3(0, 1.5, 0), wood)
			_capybara_box(root, "WorkshopRoof", Vector3(4.55, 0.32, 3.55), Vector3(0, 2.85, 0), roof)
			_capybara_box(root, "ForgeMouth", Vector3(1.25, 1.0, 0.16), Vector3(0, 0.85, 1.65), dark_wood)
			_capybara_box(root, "ForgeFire", Vector3(0.9, 0.55, 0.10), Vector3(0, 0.85, 1.76), glow)
			_capybara_box(root, "Chimney", Vector3(0.75, 1.8, 0.75), Vector3(1.25, 3.25, -0.85), stone)
			_capybara_box(root, "Anvil", Vector3(1.25, 0.38, 0.72), Vector3(-1.0, 0.55, 1.65), trim)
		"watchtower":
			for x_side in [-1.5, 1.5]:
				for z_side in [-1.35, 1.35]:
					_capybara_box(root, "TowerPost", Vector3(0.34, 4.7, 0.34), Vector3(x_side, 2.5, z_side), wood)
			_capybara_box(root, "TowerPlatform", Vector3(4.0, 0.32, 3.7), Vector3(0, 4.7, 0), dark_wood)
			_capybara_box(root, "TowerRoof", Vector3(4.4, 0.34, 4.1), Vector3(0, 6.0, 0), roof)
			_capybara_box(root, "TowerBeacon", Vector3(0.7, 0.7, 0.7), Vector3(0, 5.35, 0), glow)
		"infirmary":
			var clinic_white := _material(Color("#e8e4d4"), 0.9)
			var clinic_green := _material(Color("#4b9a72"), 0.82)
			_capybara_box(root, "ClinicBody", Vector3(4.0, 2.5, 3.3), Vector3(0, 1.5, 0), clinic_white)
			_capybara_box(root, "ClinicRoof", Vector3(4.45, 0.34, 3.7), Vector3(0, 2.95, 0), clinic_green)
			_capybara_box(root, "ClinicDoor", Vector3(0.9, 1.65, 0.12), Vector3(0, 0.95, 1.72), dark_wood)
			_capybara_box(root, "ClinicCrossVertical", Vector3(0.32, 1.05, 0.12), Vector3(-1.25, 1.65, 1.72), glow)
			_capybara_box(root, "ClinicCrossHorizontal", Vector3(0.95, 0.30, 0.12), Vector3(-1.25, 1.65, 1.72), glow)
			_capybara_box(root, "ClinicLamp", Vector3(0.5, 0.18, 0.5), Vector3(0, 3.35, 0), _material(Color("#c9f2d5"), 0.28, 0.08))
		"guild":
			_capybara_box(root, "GuildBody", Vector3(4.25, 2.65, 3.5), Vector3(0, 1.58, 0), dark_wood)
			_capybara_box(root, "GuildRoof", Vector3(4.7, 0.38, 3.9), Vector3(0, 3.12, 0), roof)
			_capybara_box(root, "GuildSign", Vector3(1.8, 0.62, 0.15), Vector3(0, 2.25, 1.82), trim)
			_capybara_box(root, "GuildBannerLeft", Vector3(0.35, 1.65, 0.12), Vector3(-1.55, 1.45, 1.85), _material(Color("#4777a8"), 0.82))
			_capybara_box(root, "GuildBannerRight", Vector3(0.35, 1.65, 0.12), Vector3(1.55, 1.45, 1.85), _material(Color("#4777a8"), 0.82))
			_capybara_box(root, "GuildWindow", Vector3(0.85, 0.75, 0.12), Vector3(1.0, 1.75, 1.84), glass)
		"wall":
			for post_index in range(5):
				var post_x := -2.0 + float(post_index) * 1.0
				_capybara_box(root, "PalisadePost_%d" % post_index, Vector3(0.30, 2.7, 0.36), Vector3(post_x, 1.48, 0.0), wood)
				_capybara_box(root, "PalisadePoint_%d" % post_index, Vector3(0.30, 0.42, 0.36), Vector3(post_x, 3.0, 0.0), roof)
			_capybara_box(root, "PalisadeBeamFront", Vector3(5.0, 0.24, 0.24), Vector3(0, 1.0, 0.24), dark_wood)
			_capybara_box(root, "PalisadeBeamBack", Vector3(5.0, 0.24, 0.24), Vector3(0, 2.05, -0.24), dark_wood)
			_capybara_box(root, "WallBeacon", Vector3(0.48, 0.48, 0.48), Vector3(0, 3.5, 0), glow)
	var label := Label3D.new()
	label.text = "%s · УР. %d" % [str(_base_name(id)), level]
	label.font_size = 30
	label.pixel_size = 0.007
	label.outline_size = 7
	label.outline_modulate = Color("#1a1720")
	label.modulate = Color("#fff0c2")
	label.position = Vector3(0, 7.0 if id == "watchtower" else 4.2, 0)
	root.add_child(label)


func _base_name(id: String) -> String:
	for item in BASE_BUILDINGS:
		if str(item["id"]) == id:
			return str(item["name"])
	return id


func _apply_saved_display_settings() -> void:
	var settings: Dictionary = state.get("settings", {})
	var fullscreen := bool(settings.get("fullscreen", false))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	if not fullscreen:
		DisplayServer.window_set_size(Vector2i(1440, 810))
	var volume := clampf(float(settings.get("master_volume", 0.82)), 0.0, 1.0)
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(0.001, volume)))
	graphics_quality = str(settings.get("graphics_quality", "medium"))
	audio_quality = str(settings.get("audio_quality", "high"))


func _set_setting(setting_id: String, value: Variant) -> void:
	var settings: Dictionary = state.get("settings", {})
	settings[setting_id] = value
	state["settings"] = settings
	match setting_id:
		"fullscreen":
			var fullscreen := bool(value)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
			if not fullscreen:
				DisplayServer.window_set_size(Vector2i(1440, 810))
		"master_volume":
			var bus := AudioServer.get_bus_index("Master")
			if bus >= 0:
				AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.001, float(value))))
		"audio_quality":
			audio_quality = str(value)
			if is_instance_valid(music_player):
				music_player.stop()
				music_player.queue_free()
			_create_music()
		"graphics_quality":
			graphics_quality = str(value)
			_apply_graphics_quality(true)
	_save_game()


func _apply_graphics_quality(rebuild_world: bool) -> void:
	if world_environment != null and is_instance_valid(world_environment):
		var environment := world_environment.environment
		if environment != null:
			environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC if graphics_quality != "low" else Environment.TONE_MAPPER_LINEAR
			environment.glow_enabled = graphics_quality != "low"
			environment.glow_intensity = 0.48 if graphics_quality == "medium" else 0.72
			environment.glow_bloom = 0.10 if graphics_quality != "low" else 0.0
			environment.ssao_enabled = graphics_quality == "realistic"
			environment.fog_enabled = graphics_quality != "low"
			environment.fog_density = 0.00115 if graphics_quality != "low" else 0.00055
	var sun := get_node_or_null("WarmVoxelSun") as DirectionalLight3D
	if is_instance_valid(sun):
		sun.shadow_enabled = graphics_quality != "low"
		sun.directional_shadow_max_distance = 115.0 if graphics_quality == "realistic" else (72.0 if graphics_quality == "medium" else 42.0)
	var rim := get_node_or_null("WarmRim") as DirectionalLight3D
	if is_instance_valid(rim):
		rim.light_energy = 0.18 if graphics_quality == "realistic" else 0.12
	material_cache.clear()
	voxel_material_cache.clear()
	if rebuild_world:
		var keys := blocks.keys()
		for key_value in keys:
			var key := key_value as Vector3i
			var block: Dictionary = blocks[key]
			var old_node := block.get("node") as Node3D
			if is_instance_valid(old_node):
				old_node.queue_free()
			block["node"] = null
			blocks[key] = block
		for key_value in keys:
			_refresh_block_node(key_value as Vector3i)
		_refresh_cutaway_visibility()
		if is_instance_valid(player):
			_refresh_capybara_quality_details(player)
		for worker in workers:
			var worker_node := worker.get("node") as Node3D
			if is_instance_valid(worker_node):
				_refresh_capybara_quality_details(worker_node)


func _refresh_capybara_quality_details(node: Node3D) -> void:
	var old_details := node.get_node_or_null("RealisticDetails")
	if is_instance_valid(old_details):
		old_details.queue_free()
	if graphics_quality != "realistic":
		return
	var details := Node3D.new()
	details.name = "RealisticDetails"
	node.add_child(details)
	var fur := _material(Color("#b87943"), 0.98)
	var fur_light := _material(Color("#d29a5f"), 0.98)
	var leather := _material(Color("#5a3929"), 0.9)
	var stitch := _material(Color("#e1bd85"), 0.88)
	var buckle := _material(Color("#d1a34d"), 0.38, 0.24)
	for i in range(24):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := rng.randf_range(-0.46, 0.40)
		var y := rng.randf_range(0.35, 0.84)
		var z := side * rng.randf_range(0.32, 0.385)
		var patch_size := Vector3(rng.randf_range(0.035, 0.075), rng.randf_range(0.025, 0.055), 0.018)
		_capybara_box(details, "FurDetail_%d" % i, patch_size, Vector3(x, y, z), fur_light if i % 3 == 0 else fur)
	_capybara_box(details, "LeatherBackpack", Vector3(0.38, 0.43, 0.30), Vector3(-0.35, 0.72, -0.39), leather)
	_capybara_box(details, "BackpackFlap", Vector3(0.36, 0.12, 0.32), Vector3(-0.35, 0.96, -0.39), stitch)
	_capybara_box(details, "BackpackBuckle", Vector3(0.10, 0.12, 0.045), Vector3(-0.35, 0.87, -0.55), buckle)
	_capybara_box(details, "ChestStrap", Vector3(0.09, 0.52, 0.05), Vector3(0.14, 0.72, 0.39), leather)
	_capybara_box(details, "ChestStrapBuckle", Vector3(0.14, 0.14, 0.07), Vector3(0.14, 0.70, 0.43), buckle)
	for side in [-1.0, 1.0]:
		_capybara_box(details, "HelmetRivet", Vector3(0.07, 0.07, 0.07), Vector3(0.32, 1.28, side * 0.30), buckle)
		_capybara_box(details, "HelmetSeam", Vector3(0.48, 0.025, 0.035), Vector3(0.32, 1.39, side * 0.16), stitch)


func _new_game_from_launcher() -> void:
	var saved_settings: Dictionary = (state.get("settings", {}) as Dictionary).duplicate(true)
	if FileAccess.file_exists(SAVE_PATH):
		var old_file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if old_file != null:
			var backup := FileAccess.open("user://capybara_mines_v3_before_new_game.json", FileAccess.WRITE)
			if backup != null:
				backup.store_string(old_file.get_as_text())
				backup.close()
			old_file.close()
	state = _state_defaults()
	state["settings"] = saved_settings
	_apply_saved_display_settings()
	for i in range(column_depths.size()):
		column_depths[i] = 0
	var clean_columns: Array = []
	clean_columns.resize(GRID_SIZE * GRID_SIZE)
	for column_index in range(clean_columns.size()):
		clean_columns[column_index] = 0
	state["mine_sites"] = [_make_mine_site("mine_1", "Главная шахта", 0.0, 0.0, clean_columns, 0)]
	state["active_mine_id"] = "mine_1"
	world_root.position = Vector3.ZERO
	_reset_mine_world()
	_refresh_mine_map_markers()
	_restore_secret_rooms()
	_restore_workers()
	_refresh_base_building_nodes()
	_refresh_site_building_nodes()
	_refresh_average_depth()
	_update_camera(1.0)
	_refresh_ui()
	_save_game()




func _create_mobile_controls() -> void:
	mobile_controls_root = PanelContainer.new()
	mobile_controls_root.name = "MobileMiningControls"
	mobile_controls_root.anchor_left = 0.0
	mobile_controls_root.anchor_right = 0.0
	mobile_controls_root.anchor_top = 1.0
	mobile_controls_root.anchor_bottom = 1.0
	mobile_controls_root.offset_left = 18.0
	mobile_controls_root.offset_right = 246.0
	mobile_controls_root.offset_top = -246.0
	mobile_controls_root.offset_bottom = -98.0
	mobile_controls_root.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.05, 0.085, 0.88), Color("#9b83d4"), 2, 12))
	mobile_controls_root.visible = OS.has_feature("android") or OS.has_feature("ios")
	canvas_root.add_child(mobile_controls_root)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	mobile_controls_root.add_child(margin)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 4)
	margin.add_child(grid)
	_add_mobile_control_spacer(grid)
	_add_mobile_control_button(grid, "↑", _mobile_pan.bind(-1), "Поднять обзор")
	_add_mobile_control_spacer(grid)
	_add_mobile_control_button(grid, "↶", _mobile_rotate.bind(-1), "Повернуть влево")
	_add_mobile_control_button(grid, "⛏", _mobile_mine, "Добывать выбранную колонну")
	_add_mobile_control_button(grid, "↷", _mobile_rotate.bind(1), "Повернуть вправо")
	_add_mobile_control_button(grid, "−", _mobile_zoom.bind(1), "Отдалить камеру")
	_add_mobile_control_button(grid, "↓", _mobile_pan.bind(1), "Опустить обзор")
	_add_mobile_control_button(grid, "+", _mobile_zoom.bind(-1), "Приблизить камеру")


func _add_mobile_control_spacer(parent: GridContainer) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(62, 39)
	parent.add_child(spacer)


func _add_mobile_control_button(parent: GridContainer, caption: String, action: Callable, hint: String) -> void:
	var button := _make_button(caption, false)
	button.tooltip_text = hint
	button.custom_minimum_size = Vector2(62, 40)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(action)
	parent.add_child(button)


func _mobile_pan(direction: int) -> void:
	camera_auto_follow = false
	camera_focus_depth = clampf(
		camera_focus_depth + float(direction) * 1.5,
		-2.0,
		float(_visual_depth_units(_deepest_column())) + 6.0
	)


func _mobile_rotate(direction: int) -> void:
	camera_auto_follow = false
	camera_angle += float(direction) * 0.20


func _mobile_zoom(direction: int) -> void:
	camera_auto_zoom = false
	camera_distance = clampf(camera_distance + float(direction) * 1.8, 10.0, 55.0)


func _mobile_mine() -> void:
	_select_target(target_cell.x, target_cell.y, true)
