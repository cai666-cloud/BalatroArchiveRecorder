# Balatro Archive Recorder

对局记录器是 Balatro 的后台模组，只依赖 Lovely 0.10.0。它记录每局的盲注、出牌、商店交易、进店与重掷报价，以及已打开卡包的全部候选牌。

## 安装

下载仓库源码，将其中的 `BalatroArchiveRecorder` 文件夹复制到 Balatro 的 `Mods` 目录，然后重启游戏。Windows 的模组目录是 `%APPDATA%\Balatro\Mods`。

需要游戏内界面时，可额外安装对局历史或账本。[对局历史和账本](https://github.com/haotiangod/BalatroRunArchive)

## 档案与读取接口

档案保存在 `comfort-run-history/pN`，每个档位单独管理。新版读取旧版 `index.lua` 和 `runs/N.lua`。新写入的记录有一份单局报告，并按局内序号保存盲注。标签如 `1-2` 用于显示。

兼容接口由 `BalatroArchiveRecorder.api` 提供，当前版本为 2。

| 接口 | 用途 |
| --- | --- |
| `runs()` | 当前档位的对局摘要 |
| `report(id)` | 读取单局概览及盲注目录 |
| `blind(id, ordinal)` | 按局内序号读取一个盲注及其报价和交易 |
| `purchases()` | 按类别汇总交易记录 |
| `purchase_set(item)` | 按统一的交易口径判定一个事件的统计类别 |

## 许可证

本项目使用 GPL-3.0，完整条款见 [LICENSE](LICENSE)。采集逻辑源自 ZhiSunian 的 Balatro Comfort Pack 对局历史模块，经 tinycat 改为独立记录器，新增安全解析、单盲注拆分、续玩检查点和商店报价采集。[原始项目](https://github.com/kekeasure/balatro-custom-mods)
