# 节序 · jieqi.nvim

独立 Neovim 0.10+ 插件。纯 Lua，运行时无需联网、无需外部日历或其他 Neovim 插件。建议使用支持真彩色、中文和线框字符的终端。

- **日期主题**：平日「青瓷·墨夜」（也可指定你已安装的其他主题）。春节「朱门迎春」、元宵「上元灯市」、清明「柳岸微雨」、端午「青箬渡水」、七夕「鹊桥星河」、中秋「桂影满月」、重阳「秋山登高」、冬至「冬至数九」。只在节日当天自动启用。默认按北京时间日期，轮询 30 秒并在回到终端等时机补检查。区间之外平稳退回日常主题。
- **欢迎页**：直接运行 `nvim` 时接管原生空白欢迎页；不拦截带文件或恢复会话的启动。页顶部有原绘字符图、节日与当天纪念日，下方放打开文件、新建缓冲区和清单入口。
- **清单页签**：重要事项置顶，任务、待办、已完成分开。任务只保存在这台机器的 `stdpath("state")/jieqi/tasks.json`。不联网、不同步、不读系统日历。暂不支持同时在多个 Neovim 实例编辑同一个清单，内容冲突时请先刷新。
- **写代码时的浮窗**：当天第一次进入编辑区时提示节日、纪念日、重要事项以及未完成数。普通模式才弹出，不抢焦点，数秒后关闭；不替代、也不拦截 LSP 诊断、终端或其他通知。每个 Neovim 进程每天最多自动弹出一次；无内容不弹出。可关闭重要事项正文，只显示数量。

## 先试，不改原来的配置

解压后，从 PowerShell 或其他终端运行（把路径换成你解压的位置）：

```powershell
$env:JIEQI_DEMO_DATE = "2026-12-22"
nvim -u "D:/plugins/jieqi.nvim/demo-init.lua" -i NONE
Remove-Item Env:JIEQI_DEMO_DATE
```

冬至演示不改变系统时间。试写代码提醒可以用同一条命令加一个文件路径。演示和正式插件读取同一 Neovim 状态目录；若你在演示中添加任务，之后仍会看到它。

## 正式启用

放到 `init.lua` 末尾，或同等的插件配置文件。若已经用了 Alpha、Snacks dashboard 或其他启动页，先关掉旧启动页模块；节序不会强行覆盖其他插件已打开的缓冲区。

```lua
vim.opt.rtp:prepend("D:/plugins/jieqi.nvim")
vim.opt.termguicolors = true
require("jieqi").setup({
  welcome = true,
  reminders = true,
  timezone = "china",             -- "local" 则按电脑本地日期判定
  default_theme = "jieqi-night",  -- 想用浅色可改 "jieqi-paper"
  show_important_titles = true,   -- false 只显示重要事项的数量
  events = {
    -- 例子：换成你自己的日期和称呼。三种日期只填一个：
    -- { name = "家人生日", date = "05-20", art = { "  ╭──╮", "  │心│", "  ╰──╯" } },
    -- { name = "亲友生日", lunar = "08-12", theme = "paper" },
    -- { name = "一次性纪念日", on = "2027-10-03" },
  },
})
```

亲友事件都由你自己填写。农历闰月默认不重复提醒，可设 `include_leap = true`。生日默认只出提示；加入 `theme = "paper"` 等主题名才在当日换色。若与传统节日重合，保留传统节日配色，两种事件都显示。要长期存放真实个人日期，不建议把这段配置提交到公开 GitHub。

用 lazy.nvim 时，用本地 `dir = "D:/plugins/jieqi.nvim"`、`lazy = false`，在 `config` 里调用 `setup`；不用另加运行时路径。

## LazyVim 的全页欢迎模式

若只给欢迎页配色，设置 `editor_themes = false` 保持编辑区的主题。已有 Snacks Dashboard 的配置可设置 `welcome = false`，在 Snacks 初始化后、`UIEnter` 前调用 `require("jieqi.welcome").attach(require("snacks"))`。保留原菜单，用春、夏、秋、冬的字符风景覆盖整个欢迎窗口，中央菜单单独留白；退出欢迎页恢复原高亮。按 `i` 或运行 `:JieqiArt` 打开当天季节的原创 SVG，未把 SVG 作为终端内联背景，也不会自动打开外部程序。

节日当天欢迎页播对应动画：春节烟花、元宵灯笼、清明雨、端午龙舟、七夕星光、中秋月升、重阳秋叶、冬至飞雪。平日静态；动画只刷新字符画层，离开欢迎页或失焦时暂停。`:JieqiMotion` 可临时切换；`NVIM_JIEQI_MOTION=0` 可在启动前禁用。

欢迎页按 `w`（或 `:JieqiSettings`）打开设置弹窗：`c` 选择天气城市、`x` 开关天气、`u` 刷新天气、`a` 开关节日动画。城市与开关只保存在本机，不预填、不按 IP 猜定位。天气由 [Open-Meteo](https://open-meteo.com/) 提供，需要 curl 和联网；未选城市、关闭天气或使用 `NVIM_OFFLINE=1` 时不发请求。欢迎页同时显示公历与农历；宽窗口右侧显示天气及整月日历，窄窗口改为今日所在周，按 `C` 可随时打开整月日历。

## 操作

| 命令 / 按键 | 用途 |
| --- | --- |
| `:JieqiWelcome` | 显示欢迎页（当前窗口） |
| `:JieqiList` | 打开独立清单页签；已打开则跳转 |
| `:JieqiInfo` | 手动打开信息浮窗 |
| `:JieqiTheme mid_autumn` | 手动锁定中秋主题，持续到本次退出或恢复自动 |
| `:JieqiTheme auto` / `:JieqiTheme off` | 恢复自动 / 停用自动并回日常色 |
| `:JieqiDate 2027-02-06` | 查这天会用什么主题，不改变当前设置 |
| 欢迎页 `f` / `e` / `l` | 打开文件 / 新建缓冲区 / 去清单 |
| 清单 `t` / `a` | 添加任务 / 待办 |
| 清单 `!` / `Enter` | 标记或取消重要 / 切换完成 |
| `r` / `q` | 刷新 / 关闭当前节序页面 |

手动执行其他 `:colorscheme` 也会暂时停止自动换色。只想要配色、不用欢迎页、清单或定时功能，可以不调用 `setup`，只添加运行时路径并运行 `:colorscheme jieqi-mid-autumn`。

## 日历数据及验证

- 自动节日及亲友农历支持 **2025–2036**。月首和清明、冬至使用[香港天文台公历与农历对照表](https://www.hko.gov.hk/en/gts/time/conversion.htm)，例如[2027 年原表](https://www.hko.gov.hk/en/gts/time/calendar/text/files/T2027e.txt)。六个农历节日由普通月月首推导，闰月不重复触发。其他年份仍可手动切换，以及使用公历生日和纪念日。
- `tools/hko-dates.json` 是月首和节气的日期索引；更新索引后执行 `python3 tools/build-calendar.py > lua/jieqi/data.lua`。生成和测试用 Python，不是插件运行依赖。
- `tests/smoke.lua` 为 Neovim headless 回归；`tests/ui_smoke.py` 用 pexpect 驱动真实终端，测试空启动欢迎页、打开带空格文件、直接打开文件时不拦截、非聚焦浮窗及插入模式结束后提示。测试用独立状态目录，不能代替 Windows 本机终端的字体与热键验收。
