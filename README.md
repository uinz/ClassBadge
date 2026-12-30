# ClassBadge

**For the best visual match, use ClassBadge with ClassicUI Forever.** ClassBadge uses ClassicUI Forever’s tracking button border for its badges. With the default WoW Forever UI, it uses its own gold border and works without any other addons. [Compare the frame styles](docs/images/README.md#unit-frame-styles).

ClassBadge 1.0 adds class and creature badges to portraits in World of Warcraft: Forever (1.60.1, interface 16001). ClassBadge follows the game language. It supports English, Simplified Chinese and Traditional Chinese, with English for other clients.

<img src="docs/gallery/01-portraits.jpg" width="852" alt="Class badges on the player and target portraits at the top, four party portraits on the left and the focus portrait on the right">

## Installation

Extract the release ZIP into the game's Interface/AddOns folder. Check that ClassBadge/ClassBadge.toc exists. Restart the game and enter `/badge` or `/classbadge`.

On the second tab, choose a portrait to adjust its visibility and icon size. The target-of-target badge shares the target settings, mirrors the angle vertically and scales with the portrait diameter. Hold Shift to change values by five. Settings are saved per character. To keep the icons without mouse actions, turn off **Enable click shortcuts**. ClassIcons Reborn is optional. ClassBadge hides its duplicate icons while enabled.

Attackable NPCs on target, target-of-target and focus portraits can show creature icons or combat roles (caster, physical ranged or melee). These are estimates based on creature type, name, class and observed attacks. Unknowns stay blank. Enemy player and NPC badges are display-only.

## Name sizes

Open the **Name sizes** tab in `/badge` to adjust the name text for yourself, your target, your target’s target, party members and focus independently. Choose 7–18 or click the number to restore the original size. `/cbname 10` sets party names to 10 and `/cbname reset` restores the original size.

## Default clicks

| Gesture | Action |
| --- | --- |
| Left | Inspect a player or open your own character sheet |
| Right | Initiate a trade |
| Shift + left | Open a whisper |
| Ctrl + left | Invite to group |
| Ctrl + right | Request an invitation |

Pressing your own or a friendly player’s interactive badge briefly shrinks its artwork without changing the click area. Use the first tab to assign or clear actions. Follow is available for friendly players and has no default binding. Range, combat and game permissions apply. No items are exchanged automatically.

## 简体中文说明

**推荐优先搭配怀旧 UI（ClassicUI Forever）使用。** 徽章会沿用怀旧 UI 的追踪按钮边框。使用原版界面时，徽章采用自带的金色边框，无需安装其他插件。[对比怀旧 UI 与原版效果](docs/images/README.md#unit-frame-styles)。

[查看游戏截图](docs/images/classbadge-in-game.png)。自己和队友的职业徽章位于头像右上角，目标和焦点的徽章位于头像左上角。目标的目标为玩家时，徽章默认位于小头像左下角，共用「目标」设置，角度上下镜像，尺寸和半径偏移按头像直径等比缩放。

目标、目标的目标和焦点为可攻击的怪物时，徽章会根据生物类型、名称、职业和观察到的攻击推测分类。绿色黏液代表软泥怪，兽爪代表野兽，法术书代表法系（含治疗和术士），弓箭代表物理远程，双剑代表物理近战。亡灵、龙类、恶魔、元素生物、巨人、机械、人型生物和图腾也有默认图标。无法判断时不显示。敌方玩家和怪物的徽章只显示图标，无悬停提示或按压动画。

插件跟随游戏语言，支持简体中文、繁体中文和英文，其他语言统一使用英文。安装后输入 `/badge`。默认打开「点击操作」，可从下拉菜单选择「跟随」等动作，选择「无操作」可解绑。「跟随」默认未绑定。在第二个标签页「徽章外观」中可分别调整自己、目标、小队和焦点的显示开关和图标大小。

在第三个标签页「名字字号」中，可分别设置自己、目标、目标的目标、小队和焦点的名字字号（7–18）。点击数字恢复默认。也可使用 `/cbname 10` 设置小队字号，或输入 `/cbname reset` 恢复默认。

## 繁體中文說明

**建議搭配懷舊介面（ClassicUI Forever）使用。** 原版介面也可直接使用，徽章會採用內建的金色邊框。插件會依遊戲語言顯示繁體中文、簡體中文或英文，其他語言一律顯示英文。

輸入 `/badge` 開啟設定。每個角色的設定會分別儲存。

- **點擊操作**　選擇滑鼠左鍵與右鍵的動作，或選擇「無操作」取消綁定。敵方玩家與怪物的徽章只顯示圖示。
- **徽章外觀**　分別調整自己、目標、隊伍與專注目標的徽章大小及顯示狀態。目標的目標會沿用目標設定，並依頭像大小等比例縮放。
- **名稱字級**　分別調整五種頭像的名稱字級（7–18），點擊數字即可還原預設值。也可輸入 `/cbname 10` 調整隊伍名稱字級。
