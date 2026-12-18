# -*- coding: utf-8 -*-
"""gen_res.py — 把口径数据生成 Godot 资源（.tres）

    python3 docs/assets/food/src/gen_res.py

样例产物位于 docs/assets/food/ 下：
    godot/resources/ingredients/*.tres    69 件食材（四态链）
    godot/resources/recipes/*.tres        32 组菜谱（内嵌 144 条变体）
    godot/resources/processes/*.tres      12 道工序
    godot/resources/cookware/*.tres       26 件厨具
    godot/resources/themes/*.tres         21 套主题
    godot/resources/levels/*.tres         139 关规则（不含布局）
    docs/RES_KIT.md                       生成物清单与用法

不做：机关（M_）、关卡布局路径 —— 按约定排除。
资源是产物不是手写源：口径改了重跑本脚本，不要手改 .tres。

数据源（只读）：
    docs/assets/food/data/food_index.json         recipes / variants / processes / items
    docs/assets/food/data/meta/catalog.json       558 件的 id / kind / 尺寸 / 中英文
    docs/assets/food/data/meta/components.json    主题的节点名 / 材质 / 台面高
    wecook/assets/scenes/themes/reference.json    139 关（已解析主题与菜名）
"""
import json
import os
from pathlib import Path
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
WS = os.path.dirname(os.path.dirname(ROOT))
GODOT = os.path.join(ROOT, 'godot')
RESD = os.path.join(GODOT, 'resources')
DOC = os.path.join(ROOT, 'docs', 'RES_KIT.md')




def _pick_file(*cands):
    """同一份数据在源码树与交付包里位置不同，取第一个存在的。"""
    for c in cands:
        if os.path.isfile(c):
            return c
    raise SystemExit('找不到数据文件，试过：\n  ' + '\n  '.join(cands))


def _pick_dir(*cands):
    for c in cands:
        if os.path.isdir(c):
            return c
    raise SystemExit('找不到数据目录，试过：\n  ' + '\n  '.join(cands))


# 源码树：src/food_index.json + dist/food/meta/
# 交付包：data/food_index.json + data/meta/
# 顺序刻意如此：先包内（data/），包内没有才回落到源码树。
# 反过来的话，把交付包解到仓库里跑会静默用上源码树那份数据。
IDX_P = _pick_file(os.path.join(ROOT, 'data', 'food_index.json'),
                   os.path.join(ROOT, 'src', 'food_index.json'))
META_DIR = _pick_dir(os.path.join(ROOT, 'data', 'meta'),
                     os.path.join(WS, 'dist', 'food', 'meta'))
CAT_P = _pick_file(os.path.join(META_DIR, 'catalog.json'),
                   os.path.join(WS, 'dist', 'food', 'meta', 'catalog.json'))
COMP_P = _pick_file(os.path.join(META_DIR, 'components.json'),
                    os.path.join(WS, 'dist', 'food', 'meta', 'components.json'))
# 样例生成器与工程共用同一份关卡映射，从脚本位置定位仓库。
REPO = Path(__file__).resolve().parents[4]
LVL_P = _pick_file(REPO / 'wecook/assets/scenes/themes/reference.json')

S_RES = 'res://scripts/res/'
SCRIPT = {
    'ingredient': S_RES + 'kit_ingredient.gd',
    'recipe': S_RES + 'kit_recipe.gd',
    'variant': S_RES + 'kit_recipe_variant.gd',
    'process': S_RES + 'kit_process.gd',
    'cookware': S_RES + 'kit_cookware.gd',
    'theme': S_RES + 'kit_theme.gd',
    'level': S_RES + 'kit_level.gd',
}

# 工序中文 → 资源 id。只认 processes[] 里的 12 条。
PROC_IDS = {
    '切': 'CHOP', '煮': 'BOIL', '煎': 'FRY', '炸': 'DEEP_FRY',
    '烤': 'BAKE', '搅拌': 'MIX', '蒸': 'STEAM', '串烤': 'BBQ',
    '篝火烤': 'CAMPFIRE', '喷火烤': 'FIRE_ROAST', '倒杯': 'POUR',
    '装盘': 'PLATE',
}

# 菜谱 steps 里的动作 → 工序 id。长词在前，避免「烤」先吃掉「篝火烤」。
STEP_KEYS = [
    ('下锅煮', 'BOIL'), ('四格锅煎', 'FRY'), ('煎肉饼', 'FRY'),
    ('油炸', 'DEEP_FRY'), ('喷火烤', 'FIRE_ROAST'), ('篝火烤', 'CAMPFIRE'),
    ('入烤盘', 'BAKE'), ('串签', 'BBQ'), ('铺料', 'TOPPING'),
    ('加汽水', 'POUR'), ('加酱', 'SAUCE'), ('组装', 'ASSEMBLE'),
    ('浸泡', 'STEEP'), ('装托盘', 'PLATE'), ('装盘', 'PLATE'),
    ('装碗', 'PLATE'), ('切菜', 'CHOP'), ('切冰', 'CHOP'),
    ('切面包', 'CHOP'), ('切配料', 'CHOP'), ('切馅', 'CHOP'),
    ('煮水', 'BOIL'), ('煮面', 'BOIL'), ('煮饭', 'BOIL'),
    ('煮香肠', 'BOIL'), ('倒杯', 'POUR'), ('搅拌', 'MIX'),
    ('蒸', 'STEAM'), ('烤', 'BAKE'), ('煎', 'FRY'), ('炸', 'DEEP_FRY'),
    ('煮', 'BOIL'), ('切', 'CHOP'),
]

# 容器中文 → 资产 id
CONTAINER = {
    '盘子': 'K_PLATE', '碗': 'K_BOWL', '杯子': 'K_CUP',
    '托盘': 'K_TRAY', '手拿/盘子': 'K_PLATE', '碗/盘子': 'K_BOWL',
}

# 厨具行为表：role / capacity / accepts。
# capacity 没有口径依据的按玩法常识给：盘堆 6（first_kitchen.json 已验），
# 锅碗 4，单件位 1。改动只影响本表，不影响 .gd。
COOKWARE = {
    'K_PLATE': ('plate', 6, ['PLATE']),
    'K_PLATE_DIRTY': ('plate', 6, []),
    'K_BOWL': ('container', 4, []),
    'K_CUP': ('container', 1, ['POUR']),
    'K_TRAY': ('container', 1, []),
    'K_POT': ('container', 4, []),
    'K_PAN': ('container', 4, []),
    'K_MULTIPAN': ('container', 4, []),
    'K_CUTTING_BOARD': ('station', 1, ['CHOP']),
    'K_STOVE': ('station', 1, ['FRY']),
    'K_OVEN': ('station', 1, ['BAKE']),
    'K_FRYER': ('station', 1, ['DEEP_FRY']),
    'K_GRILL': ('station', 1, ['BBQ']),
    'K_BLENDER': ('station', 1, ['MIX']),
    'K_STAND_MIXER': ('station', 1, ['MIX']),
    'K_BAMBOO_BASKET': ('station', 1, ['STEAM']),
    'K_SINK': ('station', 1, []),
    'K_BIN': ('station', 1, []),
    'K_PLATE_RETURN': ('station', 1, []),
    'K_SERVING_COUNTER': ('station', 1, []),
    'K_INGREDIENT_CRATE': ('dispenser', 1, []),
    'K_CONVEYOR_BELT': ('belt', 1, []),
    'K_FIRE_EXTINGUISHER': ('tool', 1, []),
    'K_KNIFE': ('tool', 1, ['CHOP']),
    'K_MARSHMALLOW_ROASTING_STICK': ('tool', 1, ['CAMPFIRE']),
    'K_CRATE_LINER': ('accessory', 1, []),
}

WARN = []

# 本次写了哪些文件（相对 Godot 工程根）。只认这个清单，别的一概不动。
WRITTEN = []

# gen_recipes() 顺手记下的变体行，供 gen_dish_table() 生成常量表
VAR_ROWS = []
MANIFEST = os.path.join(RESD, '.gen_res_manifest.json')

# 只有这 12 个 id 有对应 KitProcess 资源；其余动作归 extras
CANON = {'CHOP', 'BOIL', 'FRY', 'DEEP_FRY', 'BAKE', 'MIX', 'STEAM',
         'BBQ', 'CAMPFIRE', 'FIRE_ROAST', 'POUR', 'PLATE'}


# ------------------------------------------------------------------ 文本格式
def _s(v):
    if v is None:                      # JSON null 不许落成字符串 "None"
        return '""'
    return json.dumps(str(v), ensure_ascii=False)


def _scalar(v):
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return repr(v)
    return _s(v)


def fmt(v):
    if isinstance(v, tuple):
        k = v[0]
        if k == 'v2':
            return 'Vector2(%s, %s)' % (repr(float(v[1])), repr(float(v[2])))
        if k == 'v3':
            return 'Vector3(%s, %s, %s)' % tuple(repr(float(x)) for x in v[1:])
        if k == 'psa':
            return 'PackedStringArray(%s)' % ', '.join(_s(x) for x in v[1])
        if k == 'dict':
            rows = ['{']
            items = list(v[1].items())
            for i, (kk, vv) in enumerate(items):
                tail = ',' if i < len(items) - 1 else ''
                rows.append('%s: %s%s' % (_s(kk), _scalar(vv), tail))
            rows.append('}')
            return '\n'.join(rows)
        if k == 'subs':
            return '[%s]' % ', '.join('SubResource(%s)' % _s(x) for x in v[1])
    return _scalar(v)


def write_tres(path, cls, script, props, subs=None):
    """subs: [(sub_id, prop_list)]，全部共用 variant 脚本。"""
    subs = subs or []
    exts = [script] + ([SCRIPT['variant']] if subs else [])
    out = ['[gd_resource type="Resource" script_class="%s" load_steps=%d format=3]'
           % (cls, len(exts) + len(subs) + 1), '']
    out.append('[ext_resource type="Script" path="%s" id="1_script"]' % script)
    if subs:
        out.append('[ext_resource type="Script" path="%s" id="2_variant"]'
                   % SCRIPT['variant'])
    out.append('')
    for sid, sprops in subs:
        out.append('[sub_resource type="Resource" id="%s"]' % sid)
        out.append('script = ExtResource("2_variant")')
        for k, v in sprops:
            out.append('%s = %s' % (k, fmt(v)))
        out.append('')
    out.append('[resource]')
    out.append('script = ExtResource("1_script")')
    for k, v in props:
        out.append('%s = %s' % (k, fmt(v)))
    with open(path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out) + '\n')
    WRITTEN.append(os.path.relpath(path, GODOT))


def slug(s):
    s = re.sub(r'[^0-9A-Za-z]+', '_', s or '').strip('_').upper()
    return s or 'X'


def ensure_dir(sub):
    """只建目录，**不删任何东西**。清理由主流程按 manifest 精确执行。"""
    d = os.path.join(RESD, sub)
    os.makedirs(d, exist_ok=True)
    return d


# ------------------------------------------------------------------ 食材
def gen_ingredients(idx, cat):
    d = ensure_dir('ingredients')
    items = [i for i in idx['items'] if i.get('kind') == 'ingredient']
    n = 0
    for it in items:
        sid = it['id']
        states = {}
        for st in it.get('states') or ['RAW']:
            cand = '%s_%s' % (sid, st)
            if cand in cat:
                states[st] = cand
        if not states:
            WARN.append('食材 %s 没有找到任何状态资产' % sid)
            continue
        props = [
            ('id', sid), ('cn', it.get('cn', '')), ('en', it.get('en', '')),
            ('sub', it.get('sub', '')), ('family', it.get('family', '')),
            ('cookable', bool(it.get('cookable'))),
            ('heavy', bool(it.get('heavy'))),
            ('states', ('dict', states)),
        ]
        write_tres(os.path.join(d, '%s.tres' % sid), 'KitIngredient',
                   SCRIPT['ingredient'], props)
        n += 1
    return n


# ------------------------------------------------------------------ 工序
def gen_processes(idx):
    d = ensure_dir('processes')
    n = 0
    for p in idx['processes']:
        pid = PROC_IDS.get(p.get('op'))
        if not pid:
            WARN.append('工序 %s 没有 id 映射' % p.get('op'))
            continue
        props = [
            ('id', pid), ('cn', p.get('op', '')), ('en', p.get('en', '')),
            ('tools', p.get('tools', '')), ('target', p.get('target', '')),
            ('note', p.get('note', '')),
        ]
        write_tres(os.path.join(d, 'P_%s.tres' % pid), 'KitProcess',
                   SCRIPT['process'], props)
        n += 1
    return n


# ------------------------------------------------------------------ 菜谱
def parse_steps(text):
    """拆 steps：正牌工序进 ids，非标动作（铺料/加酱/组装/浸泡/串签）进 extras。"""
    ids, extras = [], []
    for tok in re.split(r'[→/＋+、]', text or ''):
        tok = tok.strip()
        if not tok or tok in ('待核对', '—'):
            continue
        hit = None
        for key, pid in STEP_KEYS:
            if key in tok:
                hit = pid
                break
        if hit is None:
            WARN.append('steps 动作没识别：%s' % tok)
            continue
        if hit in CANON:
            if hit not in ids:
                ids.append(hit)
        elif tok not in extras:
            extras.append(tok)
    return ids, extras


def variant_key(v, rid):
    """变体键：有独立模型的用 D_ 资产 id，拼装变体用 <菜谱>_V<序号>。"""
    did = (v.get('dishId') or '').strip()
    if did:
        return did
    return '%s_V%d' % (re.sub(r'^R_', '', rid), int(v.get('no', 0)))


def ident(key):
    """变体键 → GDScript 常量名（有独立模型时去掉冗余的 D_ 前缀）。"""
    s = re.sub(r'^D_', '', key)
    s = re.sub(r'[^0-9A-Za-z_]', '_', s.upper())
    s = re.sub(r'_+', '_', s).strip('_')
    if not s or s[0].isdigit():
        s = 'V_%s' % s
    return s


def gen_recipes(idx):
    d = ensure_dir('recipes')
    by_group = {}
    for v in idx['variants']:
        by_group.setdefault(v.get('group'), []).append(v)
    used = {}
    n = 0
    for r in idx['recipes']:
        group = r.get('group', '')
        vs = by_group.get(group, [])
        if vs:
            base = vs[0].get('groupSlug') or slug(group)
        else:
            base = slug(group)
            WARN.append('菜谱组 %s 没有变体' % group)
        rid = 'R_%s' % slug(base)
        if rid in used:
            used[rid] += 1
            rid = '%s_%d' % (rid, used[rid])
        else:
            used[rid] = 1

        subs, sub_ids = [], []
        for v in vs:
            sid = 'Variant_%d' % v.get('no', 0)
            sub_ids.append(sid)
            VAR_ROWS.append({
                'rid': rid, 'group': group, 'no': int(v.get('no', 0)),
                'cn': v.get('cn', ''),
                'dish': v.get('dishId', '') or '',
                'key': variant_key(v, rid),
            })
            subs.append((sid, [
                ('no', int(v.get('no', 0))),
                ('cn', v.get('cn', '')), ('en', v.get('en', '')),
                ('dish_id', v.get('dishId') or ''),
                ('ingredient_ids', ('psa', v.get('ingredientIds') or [])),
                ('ingredient_cn', ('psa', v.get('ingredientCn') or [])),
                ('composition', v.get('composition', '')),
                ('container_id', CONTAINER.get(v.get('container', ''), '')),
                ('tools', v.get('tools', '')),
                ('param_only', bool(v.get('paramOnly'))),
                ('needs_new_model', bool(v.get('needsNewModel'))),
                ('src', v.get('src', '')),
                ('confidence', v.get('confidence', '')),
            ]))

        pids, extras = parse_steps(r.get('steps'))
        props = [
            ('id', rid), ('no', int(r.get('no', 0))),
            ('group', group), ('en', r.get('en', '')),
            ('src', r.get('src', '')), ('pri', r.get('pri', '')),
            ('confidence', r.get('confidence', '')),
            ('first', r.get('first', '')),
            ('must', r.get('must', '')), ('optional', r.get('optional', '')),
            ('steps', r.get('steps', '')),
            ('process_ids', ('psa', pids)),
            ('extra_steps', ('psa', extras)),
            ('tool_ids', ('psa', r.get('toolIds') or [])),
            ('container_cn', r.get('container', '')),
            ('container_id', CONTAINER.get(r.get('container', ''), '')),
            ('note', r.get('note', '')),
            ('variants', ('subs', sub_ids)),
        ]
        write_tres(os.path.join(d, '%s.tres' % rid), 'KitRecipe',
                   SCRIPT['recipe'], props, subs)
        n += 1
    return n


# ------------------------------------------------------------------ 厨具
def gen_cookware(cat):
    d = ensure_dir('cookware')
    n = 0
    for cid in sorted(COOKWARE):
        m = cat.get(cid)
        if not m:
            WARN.append('厨具 %s 不在 catalog 里' % cid)
            continue
        role, cap, accepts = COOKWARE[cid]
        size = m.get('size') or [0, 0, 0]
        grids = (m.get('extra') or {}).get('grids') or [1, 1]
        props = [
            ('id', cid), ('cn', m.get('cn', '')), ('en', m.get('en', '')),
            ('role', role),
            ('cells', ('v2', grids[0], grids[1])),
            ('size', ('v3', size[0], size[1], size[2])),
            ('capacity', int(cap)),
            ('accepts', ('psa', accepts)),
        ]
        write_tres(os.path.join(d, '%s.tres' % cid), 'KitCookware',
                   SCRIPT['cookware'], props)
        n += 1
    return n


# ------------------------------------------------------------------ 主题
def gen_themes(comp, cat):
    d = ensure_dir('themes')
    n = 0
    for tid in sorted(k for k in comp if comp[k].get('kind') == 'theme'):
        m = comp[tid]
        c = cat.get(tid, {})
        grids = m.get('grids') or [5, 5]
        props = [
            ('id', tid), ('cn', c.get('cn', '')), ('en', c.get('en', '')),
            ('world', m.get('use', '')),
            ('cells', ('v2', grids[0], grids[1])),
            ('scene_height', float(m.get('surfaceZ') or 0.0)),
            ('floor_z', float(m.get('floorZ') or 0.0)),
            ('materials', ('psa', m.get('materials') or [])),
        ]
        write_tres(os.path.join(d, '%s.tres' % tid), 'KitTheme',
                   SCRIPT['theme'], props)
        n += 1
    return n


# ------------------------------------------------------------------ 关卡
def world_scope(w):
    """「世界1」→ W1；DLC 名 → 大写 slug。"""
    m = re.match(r'^世界\s*(\d+)$', (w or '').strip())
    if m:
        return 'W%s' % m.group(1)
    return slug(w)


def gen_levels(lvl, themes):
    d = ensure_dir('levels')
    used, n = {}, 0
    for kind, rows in (('base', lvl.get('levels') or []),
                       ('dlc', lvl.get('dlc') or [])):
        for r in rows:
            code = r.get('level') or '0-0'
            scope = r.get('dlc') or world_scope(r.get('world') or 'W0')
            lid = 'LV_%s_%s' % (slug(scope), code.replace('-', '_'))
            if lid in used:
                used[lid] += 1
                lid = '%s_%d' % (lid, used[lid])
            else:
                used[lid] = 1
            tid = r.get('themeId', '')
            if tid and tid not in themes:
                WARN.append('关卡 %s 的主题 %s 不在主题资源里' % (lid, tid))
            has_layout = 'layout' in r
            if has_layout:
                WARN.append('关卡 %s 带了布局键，按约定忽略' % lid)
            props = [
                ('id', lid), ('code', code),
                ('world', r.get('world') or r.get('dlc') or ''),
                ('kind', kind),
                ('dlc', r.get('dlc') or ''),
                ('theme_id', tid),
                ('theme_match', r.get('themeMatch', '')),
                ('dishes', ('psa', r.get('dishes') or [])),
                ('new_text', r.get('new') or ''),
                ('new_count', int(r.get('newCount') or 0)),
                ('precision', r.get('precision', '')),
                ('note', r.get('note', '')),
            ]
            write_tres(os.path.join(d, '%s.tres' % lid), 'KitLevel',
                       SCRIPT['level'], props)
            n += 1
    return n


# ------------------------------------------------------------------ 菜名枚举
GD_DISH = os.path.join(GODOT, 'scripts', 'res', 'kit_dish.gd')
DISH_DOC = os.path.join(ROOT, 'docs', 'RES_DISHES.md')

# 不能当枚举成员名的：GDScript 关键字 + RefCounted 上已有的成员
RESERVED = set("""
if elif else for while match break continue pass return class class_name extends
is in as self super func static var const enum signal await yield breakpoint
true false null not and or void bool int float String Array Dictionary StringName
Object Resource Node RefCounted PackedStringArray Callable Signal
name get set new free to_string duplicate property_list call callv call_deferred
has_method has_signal has_meta get_class get_script get_instance_id get_path
is_instance_valid notification emit_signal set_meta get_meta rpc
""".split())


def camel(key):
    """变体键 → 驼峰枚举名。SALAD_LETTUCE_SALAD → saladLettuceSalad"""
    toks = [t for t in re.split(r'_+', re.sub(r'^D_', '', key)) if t]
    if not toks:
        return 'v'
    head = toks[0].lower()
    out = head + ''.join(t[:1].upper() + t[1:].lower() for t in toks[1:])
    out = re.sub(r'[^0-9A-Za-z]', '', out)
    if not out or out[0].isdigit():
        out = 'v' + out
    return out


def _orphan_rows(cat, var_rows):
    """有模型、但没有配方口径的菜品（关卡订单池里会出现，枚举必须覆盖）。"""
    covered = {r['dish'] for r in var_rows if r['dish']}
    out = []
    for did in sorted(cat):
        it = cat[did]
        if it.get('kind') != 'dish' or did in covered:
            continue
        extra = it.get('extra') or {}
        out.append({
            'key': did, 'cn': it.get('cn', ''),
            'rid': '', 'no': 0, 'dish': did,
            'group': extra.get('groupCn') or extra.get('group') or '其他',
        })
    return out


def _dish_groups(var_rows, orphans):
    """[(标题, 行)]：先按菜谱分组，再把「仅资产」按资产分组。"""
    by_rid = {}
    for r in var_rows:
        by_rid.setdefault(r['rid'], []).append(r)
    out = [('%s · %s' % (rid, by_rid[rid][0]['group']), by_rid[rid]) for rid in sorted(by_rid)]
    if orphans:
        by_grp = {}
        for r in orphans:
            by_grp.setdefault(r['group'], []).append(r)
        for g in sorted(by_grp):
            out.append(('仅资产 · %s' % g, by_grp[g]))
    return out


def gen_dish_table(var_rows, cat):
    """生成 scripts/res/kit_dish.gd：enum Dish（驼峰）+ 同序 ENTRIES 镜像表。

    覆盖范围 = 173 个 D_* 菜品资产 + 53 条拼装变体 = 226。
    关卡订单池用的是 D_* 资产，其中 82 个没有配方口径，所以枚举不能只覆盖有配方的 144。
    枚举值只当句柄，绝不落盘：镜像表与枚举由同一份数据同时生成，
    真存成 int 的话换一版数据就静默错位，所以持久化一律走 KitDish.key()。
    """
    orphans = _orphan_rows(cat, var_rows)
    rows = list(var_rows) + orphans
    groups = _dish_groups(var_rows, orphans)

    seen, names, dedup = {}, {}, 0
    bad = []
    for r in rows:
        n = camel(r['key'])
        base, i = n, 2
        while n in names:
            n = '%s%d' % (base, i)
            i += 1
            dedup += 1
        r['enum'] = n
        if n in RESERVED:
            bad.append('枚举名撞关键字：%s' % n)
        if r['key'] in seen:
            bad.append('变体键重复：%s' % r['key'])
        names[n] = r['key']
        seen[r['key']] = r
    if bad:
        for b in bad[:20]:
            WARN.append(b)
    if dedup:
        WARN.append('枚举名去重 %d 次（命名有撞车，检查菜名）' % dedup)

    out = [
        'extends RefCounted',
        'class_name KitDish',
        '## 菜名枚举 —— %d 个菜品资产 + 拼装变体，按菜谱分组。' % len(rows),
        '##',
        '## 由 `projects/food/scripts/gen_res.py` 生成，**不要手改**：改口径后重跑。',
        '## 对照表见 `projects/food/docs/RES_DISHES.md`。',
        '##',
        '##     var v := KitDish.variant(KitDish.Dish.saladLettuceTomatoSalad)',
        '##     var id := KitDish.key(KitDish.Dish.burgerCheeseburger)   # "D_BURGER_CHEESEBURGER"',
        '##     KitDish.from_key("D_BURGER_CHEESEBURGER")                # 反查，未知返回 -1',
        '##',
        '## 三片范围：',
        '##   recipes     有配方的菜（variant 解得出）',
        '##   assets      有模型但没有配方口径（%d 个，只在订单池里出现，variant 返回 null）' % len(orphans),
        '##   combos      拼装变体（没有独立模型，靠组合摆出来）',
        '##',
        '## 两条约定：',
        '##  1. 枚举值只当句柄，**绝不写进 .tres / 存档**。要落盘就用 `KitDish.key()` 拿字符串：',
        '##     枚举和 ENTRIES 由同一份数据同时生成，顺序一变 int 就静默错位，且查不出来。',
        '##  2. ENTRIES 的下标 = 枚举序号，两者必须同序。要加菜只改口径数据再重跑本脚本。',
        '',
        'enum Dish {',
    ]
    for title, rs in groups:
        out.append('\t# --- %s（%d）' % (title, len(rs)))
        for r in rs:
            out.append('\t%s,  ## %s' % (r['enum'], r['cn']))
        out.append('')
    while out[-1] == '':
        out.pop()
    out += [
        '}',
        '',
        '## 与 enum 同序，下标 = 枚举序号。',
        '## 每项 [变体键, 中文名, 菜谱路径("" = 无配方), 拼装序号(0 = 有独立模型或仅资产)]',
        'const ENTRIES := [',
    ]
    for _, rs in groups:
        for r in rs:
            out.append('\t[%s, %s, %s, %d],'
                       % (_s(r['key']), _s(r['cn']),
                          _s('res://resources/recipes/%s.tres' % r['rid'] if r['rid'] else ''),
                          0 if r['dish'] else r['no']))
    out += [
        ']',
        '',
        '## 枚举成员数（= ENTRIES.size()）',
        'const COUNT := %d' % len(rows),
        '',
        '',
        'static func _entry(d: int) -> Array:',
        '\tif d < 0 or d >= ENTRIES.size():',
        '\t\treturn []',
        '\treturn ENTRIES[d]',
        '',
        '',
        '## 变体键：有独立模型时就是 `D_*` 资产 id。要落盘用这个。',
        'static func key(d: Dish) -> String:',
        '\tvar e := _entry(d)',
        '\treturn str(e[0]) if not e.is_empty() else ""',
        '',
        '',
        'static func cn(d: Dish) -> String:',
        '\tvar e := _entry(d)',
        '\treturn str(e[1]) if not e.is_empty() else ""',
        '',
        '',
        'static func recipe_path(d: Dish) -> String:',
        '\tvar e := _entry(d)',
        '\treturn str(e[2]) if not e.is_empty() else ""',
        '',
        '',
        '## 有没有配方口径（仅资产的菜返回 false，订单能做、但解不出配料链）',
        'static func has_recipe(d: Dish) -> bool:',
        '\treturn recipe_path(d) != ""',
        '',
        '',
        'static func recipe(d: Dish) -> KitRecipe:',
        '\tvar path: String = recipe_path(d)',
        '\tif path == "":',
        '\t\treturn null',
        '\treturn load(path) as KitRecipe',
        '',
        '',
        '## 解变体。仅资产的菜返回 null。',
        'static func variant(d: Dish) -> KitRecipeVariant:',
        '\tvar r: KitRecipe = recipe(d)',
        '\tif r == null:',
        '\t\treturn null',
        '\tvar e := _entry(d)',
        '\tvar no: int = int(e[3])',
        '\tif no > 0:',
        '\t\treturn r.variant_by_no(no)',
        '\treturn r.variant_of(key(d))',
        '',
        '',
        '## 字符串 → 枚举。未知返回 -1，调用方自己挡。',
        'static func from_key(k: String) -> int:',
        '\tfor i in ENTRIES.size():',
        '\t\tif str(ENTRIES[i][0]) == k:',
        '\t\t\treturn i',
        '\treturn -1',
        '',
    ]

    with open(GD_DISH, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out))
    WRITTEN.append(os.path.relpath(GD_DISH, GODOT))
    return len(rows), orphans


def gen_dish_doc(rows, orphans):
    """生成 docs/RES_DISHES.md：按菜谱分组的对照表（含仅资产的菜）。"""
    groups = _dish_groups([r for r in rows if r['rid']], orphans)

    out = [
        '# 菜名枚举对照表 · %d 条' % len(rows), '',
        '由 `projects/food/scripts/gen_res.py` 从口径数据生成，**不要手改**。',
        '枚举与镜像表在 `projects/food/godot/scripts/res/kit_dish.gd`，**同序**（下标 = 枚举序号）。', '',
        '```gdscript',
        'var v   := KitDish.variant(KitDish.Dish.saladLettuceTomatoSalad)',
        'var key := KitDish.key(KitDish.Dish.saladLettuceTomatoSalad)   # 要落盘就用字符串',
        '```', '',
        '三片范围：', '',
        '| 类型 | 条数 | 含义 |', '| --- | ---: | --- |',
        '| 配方 | %d | 有配方口径，`variant()` 解得出配料链 |'
        % sum(1 for r in rows if r['dish'] and r['rid']),
        '| 拼装 | %d | 配方变体但没有独立模型，靠组合摆出来 |'
        % sum(1 for r in rows if not r['dish']),
        '| 仅资产 | %d | 有 `D_*` 模型、没有配方口径，只在关卡订单池里出现 |' % len(orphans),
        '',
        '`仅资产` 的菜 `variant()` 返回 `null`，用 `KitDish.has_recipe()` 先判。', '',
        '## 索引（按菜谱）', '',
        '| 菜谱 | 中文 | 条数 | 配方 | 拼装 |',
        '| --- | --- | ---: | ---: | ---: |',
    ]
    a = b = c = 0
    for title, rs in groups:
        if title.startswith('仅资产'):
            continue
        n_r = sum(1 for r in rs if r['dish'])
        n_a = len(rs) - n_r
        a += len(rs); b += n_r; c += n_a
        out.append('| `%s` | %s | %d | %d | %d |'
                   % (title.split(' · ')[0], title.split(' · ')[1], len(rs), n_r, n_a))
    out.append('| **合计** | %d 组 | **%d** | **%d** | **%d** |' % (len(groups) - (1 if orphans else 0), a, b, c))
    out.append('')

    if orphans:
        out.append('## 索引（仅资产，按资产分组）')
        out.append('')
        out.append('| 资产组 | 条数 |')
        out.append('| --- | ---: |')
        for title, rs in groups:
            if title.startswith('仅资产'):
                out.append('| %s | %d |' % (title.split(' · ')[1], len(rs)))
        out.append('| **合计** | **%d** |' % len(orphans))
        out.append('')

    for title, rs in groups:
        out.append('## %s（%d 条）' % (title, len(rs)))
        out.append('')
        out.append('| # | 枚举 | 键 / 资产 id | 中文 | 类型 |')
        out.append('| ---: | --- | --- | --- | --- |')
        for r in rs:
            kind = '配方' if (r['dish'] and r['rid']) else ('仅资产' if not r['rid'] else '拼装')
            out.append('| %d | `Dish.%s` | `%s` | %s | %s |'
                       % (r['no'], r['enum'], r['key'], r['cn'], kind))
        out.append('')
    with open(DISH_DOC, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out).rstrip() + '\n')
    return len(groups)


# ------------------------------------------------------------------ 文档
def gen_doc(counts, recipe_ids, files):
    rows = [
        '# 资源库 RES · %d 个 .tres（含 %d 条菜谱变体内嵌）'
        % (files, counts['var']), '',
        '由 `projects/food/scripts/gen_res.py` 从口径数据生成，**不要手改**。',
        '',
        '产物全在 `projects/food/godot/`（Godot 工程，**不是交付物**）：',
        '`pack_food.py` 的 `DOCS` 白名单不含本文件，资源本身也不进 `dist/`。',
        '',
        '```bash',
        'python3 projects/food/scripts/gen_res.py',
        '```',
        '',
        '重跑只覆盖清单里自己写过的文件：删除动作严格按',
        '`godot/resources/.gen_res_manifest.json` 执行，**清单外的文件一律不碰**',
        '（手写的 .tres 不会被删）。',
        '',
        '| 资源 | 数量 | 目录 | 类 |',
        '| --- | ---: | --- | --- |',
        '| 食材 KitIngredient | %d | `resources/ingredients/` | 四态模型链 |' % counts['ing'],
        '| 菜谱 KitRecipe | %d | `resources/recipes/` | 内嵌 %d 条变体 |' % (counts['rec'], counts['var']),
        '| 工序 KitProcess | %d | `resources/processes/` | 切/煮/煎/炸/烤/… |' % counts['proc'],
        '| 厨具 KitCookware | %d | `resources/cookware/` | 角色 + 容量 + 接的工序 |' % counts['cw'],
        '| 主题 KitTheme | %d | `resources/themes/` | 整块 5×5 场景 |' % counts['theme'],
        '| 关卡 KitLevel | %d | `resources/levels/` | 规则，**不含布局** |' % counts['lvl'],
        '',
        '全是 `res://resources/` 下的普通资源，直接 `preload` 已知路径；',
        '按 id 拼路径只当兜底。',
        '',
        '## 菜谱 → 食材 → 模型',
        '',
        '配方只说「需要什么」，长什么样、四态怎么换是食材的事。',
        '取某道菜别用下标 `variants[1]`（重生成会错位，也看不出是哪道菜），',
        '用生成的枚举 `KitDish.Dish`（驼峰，%d 个，按菜谱分组）：' % counts['var'],
        '',
        '```gdscript',
        'var v: KitRecipeVariant = KitDish.variant(KitDish.Dish.saladLettuceTomatoSalad)',
        'var recipe: KitRecipe = KitDish.recipe(KitDish.Dish.saladLettuceTomatoSalad)',
        'var alt: KitRecipeVariant = KitDish.variant(KitDish.Dish.friedV36)   # 炸鱼（拼装变体）',
        'for ing_id in v.ingredient_ids:',
        '\tvar ing: KitIngredient = load("res://resources/ingredients/%s.tres" % ing_id)',
        '\tvar name := ing.model_name("CUT")                       # "F_TOMATO_CUT"，只是名词',
        '\tvar model := ing.model("CUT")                             # 模型未就位时返回 null',
        '```',
        '',
        '**枚举值只当句柄，绝不写进 .tres / 存档。** 要落盘就用字符串：',
        '',
        '```gdscript',
        'var key := KitDish.key(KitDish.Dish.burgerCheeseburger)   # "D_BURGER_CHEESEBURGER"',
        'var d := KitDish.from_key("D_BURGER_CHEESEBURGER")       # 枚举；未知返回 -1',
        '```',
        '',
        '理由：枚举和镜像表 `ENTRIES` 由同一份数据同时生成，存成 int 的话换一版数据就静默',
        '错位，且查不出来；字符串 id 稳定。完整对照表见 `docs/RES_DISHES.md`。',
        '',
        '## 工序 → 厨具',
        '',
        '```gdscript',
        'var cw: KitCookware = preload("res://resources/cookware/K_CUTTING_BOARD.tres")',
        'if cw.can_do("CHOP"):',
        '\tstart_chopping(cw.capacity)',
        'var p: KitProcess = preload("res://resources/processes/P_BOIL.tres")',
        'hud.set_hint(p.tools)                              # 「汤锅 / Wok」',
        '```',
        '',
        '## 关卡 → 主题（布局不在这里）',
        '',
        '```gdscript',
        'var lv: KitLevel = preload("res://resources/levels/LV_W1_1_1.tres")',
        'var theme_scene: PackedScene = load(lv.theme_path())',
        'order_pool = lv.dishes                             # D_* 资产 id',
        '# 布局在 tscn 里手搓；KitLevel 不含任何场景路径',
        '```',
        '',
        '## 已知假设',
        '',
        '- 厨具 `capacity`：盘堆 6（first_kitchen.json 已验），锅碗 4，单件位 1；',
        '  其余没有口径依据，改动只影响 `gen_res.py` 的 `COOKWARE` 表。',
        '- 厨具 `accepts` 按厨具语义给的，`K_SINK` / `K_BIN` / `K_SERVING_COUNTER` 等',
        '  没有对应的 12 道工序，留空。',
        '- `steps` 里的非标动作（铺料 / 加酱 / 组装 / 浸泡 / 串签）没有工序资源，',
        '  落在 `KitRecipe.extra_steps`，与 12 道正牌 `process_ids` 分开，不伪造 id。',
        '- `KitCookware.cells` 是**小数格**（0.28～5.03），格点协议对厨具无效；',
        '  只有整数格的模块（T_ / W_ / C_）吃格点。这也是布局必须手搓的原因之一。',
        '- 关卡只到「规则」层：`theme_id` + `dishes` + `new_text`。',
        '  订单节奏、时限、出餐判定、客人 AI 一律在引擎侧。',
        '',
        '## 菜谱 id',
        '',
        '共 %d 组：' % len(recipe_ids),
        '',
    ]
    rows.append('、'.join('`%s`' % x for x in recipe_ids))
    rows.append('')
    with open(DOC, 'w', encoding='utf-8') as f:
        f.write('\n'.join(rows))


def check_refs(idx, cat, themes):
    """引用体检：菜谱指向的 dish / 食材 / 工具 / 容器 / 主题必须真的存在。"""
    dish = {k for k, v in cat.items() if v.get('kind') == 'dish'}
    ing = {i['id'] for i in idx['items'] if i.get('kind') == 'ingredient'}
    bad = []
    for v in idx['variants']:
        d = v.get('dishId')
        if d and d not in dish:
            bad.append('dish %s 不在 assets 清单' % d)
        for i in v.get('ingredientIds') or []:
            if i not in ing:
                bad.append('食材 %s 没有定义' % i)
        c = v.get('container')
        if c and c not in CONTAINER:
            bad.append('容器「%s」没有映射' % c)
    for r in idx['recipes']:
        for t in r.get('toolIds') or []:
            if t not in cat:
                bad.append('工具 %s 不在 assets 清单' % t)
        c = r.get('container')
        if c and c not in CONTAINER:
            bad.append('容器「%s」没有映射' % c)
    for tid in themes:
        if tid not in cat:
            bad.append('主题 %s 不在 assets 清单' % tid)
    return bad


def prune_stale():
    """只删「上一轮本脚本写过、这一轮没写」的文件。

    不在 manifest 里的文件一律不碰 —— 手写/手改的 .tres 永远不会被删。
    """
    prev = []
    if os.path.isfile(MANIFEST):
        try:
            prev = json.load(open(MANIFEST, encoding='utf-8')).get('files') or []
        except (ValueError, OSError):
            WARN.append('manifest 读不了，本轮不清理旧文件')
            prev = []
    cur = set(WRITTEN)
    gone = []
    for rel in prev:
        if rel in cur:
            continue
        fp = os.path.join(GODOT, rel)
        if os.path.isfile(fp):
            os.remove(fp)
            gone.append(rel)
    json.dump({'generator': 'projects/food/scripts/gen_res.py',
               'count': len(cur), 'files': sorted(cur)},
              open(MANIFEST, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    return gone


# ------------------------------------------------------------------ 主流程
def main():
    idx = json.load(open(IDX_P, encoding='utf-8'))
    cat_items = json.load(open(CAT_P, encoding='utf-8'))['items']
    comp = json.load(open(COMP_P, encoding='utf-8'))['components']
    lvl = json.load(open(LVL_P, encoding='utf-8'))
    cat = {i['id']: i for i in cat_items}

    os.makedirs(RESD, exist_ok=True)
    ni = gen_ingredients(idx, cat)
    npr = gen_processes(idx)
    nr = gen_recipes(idx)
    nc = gen_cookware(cat)
    nt = gen_themes(comp, cat)
    themes = {f[:-5] for f in os.listdir(os.path.join(RESD, 'themes'))}
    nl = gen_levels(lvl, themes)

    var_n = len(idx['variants'])
    nd, orphans = gen_dish_table(VAR_ROWS, cat)
    ng = gen_dish_doc(VAR_ROWS + orphans, orphans)
    recipes = sorted(f[:-5] for f in os.listdir(os.path.join(RESD, 'recipes')))
    counts = dict(ing=ni, rec=nr, var=var_n, proc=npr, cw=nc, theme=nt, lvl=nl)
    tres_n = ni + nr + npr + nc + nt + nl
    gen_doc(counts, recipes, tres_n)
    gone = prune_stale()

    print('食材 %d / 菜谱 %d（变体 %d）/ 工序 %d / 厨具 %d / 主题 %d / 关卡 %d'
          % (ni, nr, var_n, npr, nc, nt, nl))
    print('合计 %d 个 .tres → %s' % (tres_n, RESD))
    n_rid = len({r['rid'] for r in VAR_ROWS if r['rid']})
    n_org = len({r['group'] for r in orphans})
    print('菜名枚举 %d 个（%d 组菜谱 + %d 组仅资产 %d 条）→ %s'
          % (nd, n_rid, n_org, len(orphans), GD_DISH))
    print('对照表 → %s' % DISH_DOC)
    print('清理上一轮遗留 %d 个（清单外文件不动）' % len(gone))
    print('文档 → %s' % DOC)
    if WARN:
        print('--- 提醒 %d 条 ---' % len(WARN))
        for w in WARN[:30]:
            print('  ', w)
        if len(WARN) > 30:
            print('   … 其余 %d 条' % (len(WARN) - 30))
    if (ni, nr, npr, nc, nt) != (69, 32, 12, 26, 21):
        sys.exit('数量与口径不符：%s' % ((ni, nr, npr, nc, nt),))
    if nl != 139:
        sys.exit('关卡数 %d ≠ 139' % nl)
    bad = check_refs(idx, cat, themes)
    if bad:
        for b in bad[:30]:
            print('  FAIL', b)
        sys.exit('引用体检 %d 条失败' % len(bad))

    # 落盘体检：JSON null 变成 "None" 这类脏值一律拦下
    dirty = []
    for rel in WRITTEN:
        fp = os.path.join(GODOT, rel)
        txt = open(fp, encoding='utf-8').read()
        for tok in ('"None"', '"null"', '= NaN'):
            if tok in txt:
                dirty.append('%s 含 %s' % (rel, tok))
    if dirty:
        for d in dirty[:20]:
            print('  FAIL', d)
        sys.exit('生成物脏值 %d 处' % len(dirty))


if __name__ == '__main__':
    main()
