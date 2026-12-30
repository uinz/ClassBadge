# ClassBadge

**For the best visual match, use ClassBadge with ClassicUI Forever (怀旧 UI).** ClassBadge uses ClassicUI Forever’s tracking button border for its badges. With the default WoW Forever UI, it uses its own gold border and works without any other addons. [Compare the three styles](docs/images/README.md#unit-frame-styles).

Class icons on player, target, party and focus portraits in World of Warcraft: Forever (1.60.1, interface 16001). The settings and tooltips are currently in Simplified Chinese.

<img src="docs/images/classbadge-in-game.png" width="852" alt="Class badges on the player and target portraits at the top, four party portraits on the left and the focus portrait on the right">

## Installation

Extract the release ZIP into the game's Interface/AddOns folder. Check that ClassBadge/ClassBadge.toc exists. Restart the game and enter `/badge` or `/classbadge`.

Choose a portrait to adjust its angle, radius offset and icon size. Hold Shift to change values by five. Settings are saved per character. To keep the icons without mouse actions, disable 快捷操作. ClassIcons Reborn is optional. ClassBadge hides its duplicate icons while enabled.

## Default clicks

| Gesture | Action |
| --- | --- |
| Left | Inspect a player or open your own character sheet |
| Right | Initiate a trade |
| Shift + left | Open a whisper |
| Ctrl + left | Invite to group |
| Ctrl + right | Request an invitation |
| Alt + left | Open a name field for copying |

Pressing a badge briefly shrinks its artwork without changing the click area. Assign or clear actions on the second tab. Range, combat and game permissions apply. No items are exchanged automatically.

## 中文说明

**推荐优先搭配怀旧 UI（ClassicUI Forever）使用。** 徽章会沿用怀旧 UI 的追踪按钮边框。使用原版界面时，徽章采用自带的金色边框，无需安装其他插件。[对比铜色、银金双色与原版效果](docs/images/README.md#unit-frame-styles)。

[查看游戏截图](docs/images/classbadge-in-game.png)。自己和队友的职业徽章位于头像右上角，目标和焦点的徽章位于头像左上角。

安装后输入 `/badge`。在「徽章外观」中分别调整自己、目标、小队和焦点的角度、半径和尺寸。在「点击操作」中，用对应的下拉菜单选择动作。选择「无操作」可解绑。

## Release status

V1 Beta 2. The new dropdowns passed mocked Lua 5.1 tests. In-game verification of the dropdowns is pending. The game supplies all portrait and class textures at runtime.
