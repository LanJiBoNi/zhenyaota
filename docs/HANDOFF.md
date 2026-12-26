# 镇妖塔 · Agent 交接文档

> 给下一个接手的 AI agent / 开发者：本文档记录项目现状、模块职责、环境口径、挂账需求与技能适配结论。
> 最后更新：提交 `b42a5c6`（道基节点圆形铜徽重做）。

---

## 1. 项目概览

- **类型**：2D 像素风修仙题材卡牌 Roguelike（杀戮尖塔-like）。
- **引擎**：Godot 4.5.1，纯 GDScript，无 C# / 无外部插件。
- **分辨率**：1920×1080，stretch = canvas_items / keep，纹理过滤全局 NEAREST。
- **美术**：像素国风，铜色 + 深褐墨底；1 逻辑像素 = 3 屏幕像素（部分立绘/图标按 2x 出图）。
- **玩法骨架**：六座浮岛 × 三节点（前两位三选一、第三位层底战）→ 回合制战斗（五行克制 + 状态）→ 奖励/坊市/洞府/宝箱/奇遇 → 通关解锁角色与更高天劫。
- **代码风格**：UI 全自绘（`_draw()` 里 `draw_rect/draw_string`），**不使用 Container / Theme**；两个 autoload：`G`（全局状态+数据+存档）、`UIKit`（调色板+绘制工具+贴图缓存）。

### 1.1 当前状态快照

| 项 | 值 |
|---|---|
| 本地分支 | `main` |
| 最新提交 | `b42a5c6` 道基节点：方形框改为圆形铜徽徽章，图标居中去底并统一像素管线 |
| 远端 | `origin` = github.com/LanJiBoNi/zhenyaota.git；`gitee` = gitee.com/feidaofubuq/zhenyaota.git |
| 回归口径 | `ZYT_AUTOTEST=1 ZYT_FAST=1` 跑 55 张自动截图，判据 `SCRIPT ERROR` 计数 = 0 |
| 用户存档 | `%APPDATA%\Godot\app_userdata\镇妖塔\progress.json`（本轮演示后已从 `tools/_prog_backup.json` 还原：dao 46、meta 空） |
| 单局存档 | `user://save.json`（局内进度，通关/死亡后清除） |

### 1.2 已实现系统一览

- 角色：6 名（雪衣剑修默认；青锋体修、明烛法修、烛阴魂修、铸白器修、青囊丹修，通关解锁），各带被动、初始牌组、主修资源（灵/肉）。
- 战斗：回合制、手牌上限 10、灵力/肉体双资源、五行（金木水火土）克制、16 种状态、精英词缀 3 种、双塔主变体、天劫层数限制。
- 卡牌：74 张（含 6 张合卡产物），11 个流派；稀有度 basic/common/uncommon/rare；可升级（·悟）。
- 法宝（relics）：6 件，静态 hook 生效；槽位上限 3 + 道基「法缘·引」。
- 兵器（weapons）：8 把，次数制 + 五行 + 附加特效；双层陈列架、悬停 tooltip、次数角标。
- 合卡：洞府选 2~3 张 → 预览（主词条/层数/相生相克/丹引副标志）→ 确认入组。
- 局外：道行结算、道基六脉十八重永久升级（见 §6）。
- 外围：标题、选人、浮岛图、坊市、洞府、宝箱、奇遇、奖励、结算、怨念志图鉴。

---

## 2. 环境与命令口径（务必先读）

### 2.1 工具路径（git 不在 PATH，必须用绝对路径）

| 工具 | 路径 |
|---|---|
| Godot 控制台 | `D:\ProgramFiles\Godot_v4.5.1-stable_win64.exe\Godot_v4.5.1-stable_win64_console.exe` |
| Git | `D:\ProgramFiles\Git\cmd\git.exe` |
| Shell | 本机只有 PowerShell 7（**Bash 工具不可用**，禁止 `&&`/`export`/here-doc 丢 Tab 缩进） |

### 2.2 启动 / 截图 / 回归

- **单屏截图**（注意：`--headless` 下 `frame_post_draw` 不触发，截图会挂起；必须**不带** `--headless` 窗口化跑一次）：
  ```powershell
  $env:ZYT_SCREEN="meta"; $env:ZYT_SCREEN_SHOT="meta_badge2.png"; $env:ZYT_SHOT="tools/_shots_meta"
  & "D:\ProgramFiles\Godot_v4.5.1-stable_win64.exe\Godot_v4.5.1-stable_win64_console.exe"
  ```
  环境变量在 `scripts/main.gd`：`ZYT_SCREEN` 切屏、`ZYT_SCREEN_SHOT` 出图名、`ZYT_SHOT` 输出目录。
- **全量回归**：
  ```powershell
  $env:ZYT_AUTOTEST="1"; $env:ZYT_FAST="1"; $env:ZYT_SHOT="tools/_shots_reg"
  & "<Godot 控制台>"   # 跑完自动退出，55 张 png，查日志里 SCRIPT ERROR 计数
  ```
  自动流程在 `scripts/autotest.gd`；断言式截图顺序固定，改 UI 后必须全量巡检。
- **改了 PNG 素材后**：先 `--headless --import` 再截图，否则 Godot 纹理缓存仍是旧图。
- **演示前备份存档**：拍道基/解锁类界面之前，先复制 `progress.json` 到 `tools/_prog_backup.json`，注入高 dao/meta 字典，拍完**必须还原**。

### 2.3 网络 / 推送坑（已踩过）

- 本机 git 全局配置了代理 `http://127.0.0.1:10090`，但代理软件当前离线；GitHub `github.com:443` 直连被重置，SSH 22 可达但本机 `id_ed25519` 未注册到 GitHub（`Permission denied (publickey)`）。
- 可用绕行：走公开代理 `https://gh-proxy.com/`，URL 前拼代理前缀；凭证从 Windows 凭据库 `git:https://github.com` 取（GCM `git-credential-manager get`）。
  ```powershell
  # 取 token
  "protocol=https`nhost=github.com`n" | & "D:\ProgramFiles\Git\mingw64\bin\git-credential-manager.exe" get
  # 推送（token 内嵌 URL，勿打印到日志）
  & git -c http.proxy= -c https.proxy= push "https://<user>:<token>@gh-proxy.com/https://github.com/<user>/<repo>.git" main
  ```
- Gitee 直连稳定，可先推 gitee 再处理 origin。

### 2.4 其它硬口径

- 清理磁盘时**绝不删除**着色器缓存（NVIDIA/D3D/GL 等），避免重新编译卡顿。
- 剪辑/界面类改动后必须用多段组合回归 ≥3 次并全量巡检界面显示。
- 远控调试另有规则（本项目不涉及）：被控端固定 MENGYAN(23108)，脚手架停用+禁用而非删除。

---

## 3. 目录与功能模块清单

### 3.1 启动与主控

| 文件 | 职责 |
|---|---|
| `scenes/main.tscn` | 唯一主场景，挂 `scripts/main.gd`。 |
| `scripts/main.gd` | 主控：12 屏注册表 `SCREENS`、`goto()` 切屏（旧节点 `queue_free`）、淡入 tween、截图函数 `shot()`、`_auto_shot`。 |
| `scripts/game.gd` | autoload `G`：全局单局状态、JSON 数据读取、跨局进度存档、道基升级、法宝/兵器/牌组/合卡全部规则函数（见 §3.4）。 |
| `scripts/ui/ui_kit.gd` | autoload `UIKit`：调色板 `C`、字体、贴图/图标缓存、`draw_text/draw_text_c`、面板/进度条/状态 chip/按钮/标题条/遮罩等通用片段。 |

### 3.2 屏幕（`scripts/screens/`，12 屏，`main.gd` 注册）

| 屏名 | 文件 | 职责 |
|---|---|---|
| `title` | `title.gd` | 月夜镇妖塔主视觉 + 游戏名 + 开始/继续/退出。 |
| `charselect` | `charselect.gd` | 角色立绘/简介/被动/初始牌组/天劫选择；选人入局。 |
| `map` | `map.gd` | 六浮岛盘旋云路，每岛三节点位；节点类型由岛号+位序决定（可复现种子）。 |
| `battle` | `battle.gd` | 战斗界面：立绘/手牌/意图面板/法宝兵器架/状态 chip/日志；调 `BattleLogic` 取事件播放。 |
| `reward` | `reward.gd` | 战斗结算：灵石 + 精英法宝 + 三选一卡牌 / 跳过。 |
| `shop` | `shop.gd` | 坊市：买卡 / 买法宝 / 灵石删牌；折扣读道基 `shop_discount()`。 |
| `rest` | `rest.gd` | 洞府：调息回血 / 淬炼升级一张牌 / 合卡入口；兵器补次数或淬炼 +1（受 `quench_cap()` 限）。 |
| `chest` | `chest.gd` | 宝箱：灵石、法宝、卡牌。 |
| `event` | `event.gd` | 奇遇：头图 + 文案 + 选项，选择后展示结果。 |
| `result` | `result.gd` | 胜利/失败结算，可重开。 |
| `codex` | `codex.gd` | 怨念志图鉴：数据驱动，从 `enemies.json` + 跨局击杀数读。 |
| `meta` | `meta.gd` | **道基局外升级**：丹田主视觉 + 六脉十八重分支图，像素方块连线，点击淬炼。 |

### 3.3 UI 组件（`scripts/ui/`）

| 文件 | 职责 |
|---|---|
| `pixel_button.gd` | 像素按钮三态（铜/暗/悬停），被 `UIKit.make_button` 构造。 |
| `card_view.gd` | 单张卡牌视图：卡面美术、文案、费用/流派/稀有度、悬停抬升。 |
| `card_tooltip.gd` | 卡牌悬停详情 tooltip。 |
| `deck_popup.gd` | 牌组弹窗：列表/悬停 tooltip/流派筛选（12 枚芯片）；供洞府淬炼/合卡复用。 |
| `merge_popup.gd` | 合卡弹窗：选 2~3 张 → 预览 → 确认。 |
| `panel_box.gd` | 面板盒子组件。 |
| `soft_edge.gd` | 立绘/底图底部柔化边缘，避免硬切。 |
| `window_chrome.gd` | 可选无边框自绘标题条（`ZYT_CUSTOM_CHROME=1` 才挂；默认保留系统边框）。 |
| `ui_kit.gd` | 见 §3.1。 |

### 3.4 战斗规则核心

| 文件 | 职责 |
|---|---|
| `scripts/battle_logic.gd` | `class_name BattleLogic`，纯逻辑 RefCounted：不改 UI，维护数值并把过程以事件数组（damage/heal/block/status/draw/energy/enemy_move/phase2/burn/poison/death/victory/defeat/info）返回界面播放。 |
| `scripts/battle.gd` | 界面编排：setup 传牌组/气血/灵力/法宝/敌人；`use_weapon()`、悬停架位、tooltip、战后回血 hook。 |

### 3.5 数据文件（`data/`，JSON，启动时 `game.gd` 读入内存）

| 文件 | 数量 | 关键字段 |
|---|---|---|
| `cards.json` | 74 张 | `id,name,type(attack/skill/cultivate),element,cost,rarity,art,effects[],up{},school`；`effects[].kind` 见 `game.gd.card_effects/card_desc`。 |
| `enemies.json` | 8 敌 +  encounters + 3 词缀 | 敌：`id,name,title,sprite,hp[min,max],element,rank,grudge,path,recycle,recycle_amount,play,play_desc,moves[],mech[]`；`encounters:{early,mid,elite,boss,memory}`；`affixes[]`。 |
| `relics.json` | 6 法宝 | `id,name,short,icon,desc,hook,value`；hook 在 `game.gd` 消费（attack_flat/start_block/energy/post_battle_heal/attack_burn/max_hp）。 |
| `weapons.json` | 8 兵器 | `id,name,desc,uses,damage,hits,element,rarity,effects[],icon,art`；局内 `{id,uses,plus?}`。 |
| `events.json` | 7 奇遇 | `id,title,bg,text,options[]{label,hint,effect{hp,gold,max_hp,upgrade_random,…},need_gold}`。 |
| `chars.json` | 6 角色 | `id,name,title,style,hp,sprite,face,unlock,energy,stamina,res,intro,passive{id,name,desc},deck[],deck_note`。 |

### 3.6 素材与美术管线（`assets/`、`tools/`）

- `assets/`：`bg 17 / cards 32 / chars 23 / enemies 22 / fonts 1 / icons 39 / ui 46` 张 PNG；字体 `pixel_font.fnt`（GB2312 全 6985 字形，不回退系统宋体）。
- `tools/pixel_art.py`：统一像素管线（去平白底/trim/pixelize 硬 alpha/调色板量化/3x NEAREST 放大）。
- `tools/pixel_polish.py`：像素图提亮/饱和/去噪。
- 成品构建脚本：`build_card_arts.py / build_enemies.py / build_heroes.py / build_meta_art.py / build_font.py`。
- `tools/build_meta_art.py`：道基丹田大作 + 18 枚节点图标；`build_icon()` 流程：源图边缘泛洪去背景 → bbox 裁剪 → 居中补正方形留 10% 边距 → 像素化 → 连通块去暗部辉光 → 2x 出 176。
- `tools/_*` 临时脚本/日志/截图均被 `.gitignore` 忽略（`tools/_*`），不入库。

### 3.7 关键全局规则函数（`game.gd`，改数值先看这里）

- 道基：`meta_def / meta_lv / meta_cost / buy_meta / meta_req_ok / meta_req_name / meta_total / meta_total_max`。
- 道基折算开局：`_apply_meta()`（气血/灵力/灵石/初始牌组/开局法宝）。
- 派生上限：`weapon_cap() / weapon_dmg_bonus() / quench_cap() / relic_cap() / shop_discount()`。
- 合卡：`merge_preview(idxs) / do_merge(idxs)`，常量 `MERGE_BASE / MERGE_SHENG / MERGE_KE / MERGE_MAX_PICK`。
- 存档：`load_progress / save_progress / save_run / load_run / clear_save`；旧档 id 迁移 `META_LEGACY`。
- 随机：`random_card_id / random_card_choices / random_relic / random_weapon / next_event`。

---

## 4. 道基（局外升级）现状与挂账

### 4.1 已完成

- 六脉十八重：根骨/灵台/囊中（左三脉）、藏经/兵匣/法缘（右三脉），每脉三重，前置解锁（二重需前一重 ≥1，三重需前一重圆满）。
- 道行来源：通关 `register_clear()`（10 + 4·岛号 + 3·天劫）、败北 `register_defeat()`（3 + 2·岛号）。
- 界面：丹田女修主视觉（`assets/ui/meta_dantian.png`），节点圆形铜徽 `meta_badge.png`，8px 网格硬边像素连线（`_pixel_trail`），徽章/图标/题签/等级点阵/花费文字全部按节点中心对齐。
- 18 枚彩色像素图标（`assets/ui/meta_ic_<id>.png`），缺图退回本脉兜底 `meta_ic_<vein>.png`。

### 4.2 挂账需求（未实现，按用户原话保留）

1. **法宝五行共鸣 / 催动**：每战 1 次主动技（当前法宝全是静态 hook，无主动释放）。
2. **兵器淬炼 `+N` 界面标记**：局内兵器 `plus` 字段已能累计，界面尚未把 `+N` 清晰标出来；淬炼上限读 `quench_cap()`。
3. **"可玩性不如我那个"参照物**：用户提到的对标版本尚未确认，需先问清参照物再动数值/节奏。
4. 法宝/兵器"像我之前说的那样"具体形态未确认，落地前先核对。

---

## 5. 历史调用过的 Skill 盘点与适配评估

> 本地克隆/下载位置：`D:\Game\Godot\_refs\`；远程仓库未持久化正文，需要时按 §5.3 重新拉 SKILL.md。

### 5.1 结论先行（最适配本项目的三个）

1. **codixel（像素美术管线）** —— 最贴合：参考图转像素、容差去背景、裁边界、保比例缩放、清杂散像素、居中。本项目 `tools/pixel_art.py` + `build_meta_art.py` 就是按这套口径落地的。
2. **godot-ui-integration（素材/界面集成验收）** —— 素材去背景保透明、归一化尺寸、禁止整画布拉伸、跑目标分辨率对比参考、无新增报错。道基徽章/图标重做时按此验收。
3. **GodotPrompter · godot-ui** —— Control/锚点/Theme/布局模式；但本项目约定是**全自绘无 Container**，取其"对齐与状态一致"口径，不照搬节点树做法。

### 5.2 清单表

| Skill / 仓库 | 本地位置 | 适用场景 | 适配度 | 结论 |
|---|---|---|---|---|
| codixel（mankidev/codixel） | `_refs/skills_dl/codixel_SKILL.md` | 像素图标/立绘转制、去背、裁剪居中、清噪点 | ★★★★★ | 直接沿用，管线已固化在 `tools/`。 |
| godot-ui-integration（zimo-xiao-zheng） | `_refs/skills_dl/godot-ui-integration_SKILL.md` | 素材进游戏前验收：透明、尺寸归一、不拉伸、跑实机分辨率 | ★★★★★ | 做 UI/素材改动后必走其验收清单。 |
| GodotPrompter · godot-ui | `_refs/GodotPrompter/skills/godot-ui/SKILL.md` | UI 布局、控件、锚点、主题 | ★★★☆☆ | 仅取布局/状态口径；本项目不用 Container/Theme。 |
| godot-ui-containers（thedivergentai） | `_refs/skills_dl/godot-ui-containers.md` | H/VBox/Grid/流式/径向菜单、虚拟列表 | ★★☆☆☆ | 与自绘约定冲突；仅径向菜单/滚动长列表时参考其"不要手算子节点 position"思路。 |
| godogen · asset-gen | `_refs/godogen/asset-gen/SKILL.md` | 素材清单记录、小图粗形色块、显示尺寸 ≥128 | ★★★★☆ | 新增素材时登记尺寸与用途；小图标不要用 1024 缩到 64。 |
| godogen · engine-guide | `_refs/godogen/engine-guide/SKILL.md` | Godot 引擎口径核对 | ★★★☆☆ | 排引擎行为问题时查。 |
| GodotPrompter · 2d-essentials | `_refs/GodotPrompter/skills/2d-essentials/` | TileMap/视差/2D 灯光/粒子/自绘/2D 网格 | ★★★★☆ | 做 2D 表现（云路/特效/粒子）时读。 |
| GodotPrompter · state-machine | `…/state-machine/` | 枚举/节点/Resource 型 FSM | ★★☆☆☆ | 本项目战斗流程用事件数组驱动，暂不需要；战斗状态变复杂时再评估。 |
| GodotPrompter · save-load | `…/save-load/` | ConfigFile/JSON/Resource 序列化 | ★★★☆☆ | 现有 JSON 双存档够用；改存档结构前先读其迁移口径。 |
| GodotPrompter · godot-testing | `…/godot-testing/` | GUT / gdUnit4 TDD | ★★☆☆☆ | 现有回归靠 `autotest.gd` 截图；引入单测前先评估成本。 |
| GodotPrompter · inventory-system | `…/inventory-system/` | Resource 物品/槽位/堆叠/UI 绑定 | ★★☆☆☆ | 法宝/兵器槽位已自研；做背包扩展时参考。 |
| GodotPrompter · hud-system | `…/hud-system/` | 血条/计数/小地图/飘字 | ★★★★☆ | 战斗 HUD 改造（血条、伤害飘字）时读。 |
| GodotPrompter · tween-animation | `…/tween-animation/` | 属性补间/方法补间/链式并行/缓动 | ★★★★☆ | 切屏淡入、悬停抬升、卡牌飞行动画已在用；新动画按此配方。 |
| GodotPrompter · scene-organization | `…/scene-organization/` | 场景组合 vs 继承、拆场景、层级 | ★★★☆☆ | 大界面拆分时参考。 |
| GodotPrompter · responsive-ui | `…/responsive-ui/` | 多分辨率/拉伸/宽高比/DPI | ★★☆☆☆ | 固定 1920×1080，暂不需要；改窗口策略前读。 |
| GodotPrompter · gdscript-patterns | `…/gdscript-patterns/` | 静态类型/await/lambda/match/导出注解/内部类 | ★★★★☆ | 写 GDScript 前对照，保持现有静态类型与 match 风格。 |
| nb3-pixel-character-craft | 本地空目录 | 像素角色立绘工艺 | — | 未拉到正文，需要时重新克隆。 |
| awesome-gamedev-agent-skills | 本地空目录 | 综合索引 | — | 同上。 |

### 5.3 远程 skill 重新拉取方式

```powershell
# 单个 SKILL.md（GitHub raw / api.github.com）
$j = Invoke-RestMethod "https://api.github.com/repos/<owner>/<repo>/contents/skills/<name>/SKILL.md"
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($j.content))
```
历史上用户清单里还提过 ply2d、pixel-barista、pikatang-pixel-art-skill、pixelfx、pixelcore、aseprite-ai-artist 等像素/美术向仓库，本地未留存；需要时按上式拉正文核对。

---

## 6. 下一个 Agent 接手步骤

### 6.1 先读这些（按顺序）

1. `project.godot`（autoload、分辨率、渲染）→ `scripts/main.gd`（切屏/截图）。
2. `scripts/game.gd`（状态、数据、存档、道基、合卡、全部派生上限）。
3. `scripts/ui/ui_kit.gd`（调色板/绘制工具/通用片段，避免另造一套）。
4. 目标屏幕对应文件 + `scripts/battle_logic.gd`（动战斗数值时必读）。
5. 相关 `data/*.json` 与 `tools/build_*.py`（动素材时读管线）。

### 6.2 改动验收清单

- [ ] 改完先 `--headless --import`，再非 headless 单屏截图核对目标界面。
- [ ] 跑 `ZYT_AUTOTEST=1 ZYT_FAST=1` 全量 55 张，`SCRIPT ERROR` = 0；换多个角色/节点抽样复看，不只看单屏。
- [ ] 素材：去背景保透明、按 bbox 居中、不整画布拉伸；像素硬边，不出现抗锯齿平滑描边。
- [ ] 道基/图标类：每个节点一枚独立彩色图，按 id 取图，名称另加暗色题签。
- [ ] 演示后还原用户存档；提交前 `git status` 确认无临时脚本/截图入库。

### 6.3 红线（不要做）

- 不要引入 Container/Theme 重构现有自绘界面（沿用项目约定；新组件优先挂 `UIKit` 工具）。
- 不要删除着色器缓存；不要把 `tools/_*` 临时脚本提交入库。
- 不要在未确认参照物前大改战斗节奏/数值平衡。
- 不要凭中文关键词定位文本/配置字段；以实机界面截图为锚点核对 id 段。
- 远控相关调试不拿本机 LAN 当被控端（本项目不涉及）。

### 6.4 提交与推送

- 提交信息按现有习惯：`feat:/fix:/art: <系统或界面> + <要点>`。
- 先 gitee，再 origin（走 §2.3 代理绕行）；推完 `ls-remote` 核对两端同一 commit。

---

## 7. 附录：历史阶段脉络（git log 摘选）

- `e08dbac` 首版：完整可玩骨架（8 层地图/回合战斗/五行/24 卡/7 敌/6 法宝/5 事件/商店/洞府/宝箱/结算 + 22 张回归截图）。
- `b6b1f8d` P0+P1 十项界面硬伤 + 铜色像素风统一（主视觉/事件头图/铜宝箱/图标/点阵字库/面板九宫格/按钮三态/牌组排序筛选/地图三态）。
- `7e6291e`/`7091bf2` 手牌叠藏、兵器系统与双层陈列架、道基扩成六脉十八重并接入气血/灵力/灵石/牌组/兵匣/法缘。
- `1946fde` L1-L5 收敛：世界观正名、浮岛 18 节点、丹修青囊、四路合卡、跑测矩阵、godogen 门禁。
- `5cd3a7a → 18d10e9 → b42a5c6` 道基美术迭代：18 枚彩色图标 → 连线改像素方块线 + 五枚图标重绘 → 方形框改圆形铜徽、图标居中去底、管线统一。
