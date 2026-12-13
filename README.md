# 节序 · jieqi.nvim

纯 Lua 的 Neovim 节气欢迎页。独立模式支持 Neovim 0.10+，基本功能可离线；全屏风景使用 Snacks Dashboard。建议用支持真彩色、中文和半块字符 `▀` 的终端。

- **日期主题**：平日「青瓷·墨夜」（也可指定你已安装的其他主题）。春节「朱门迎春」、元宵「上元灯市」、清明「柳岸微雨」、端午「青箬渡水」、七夕「鹊桥星河」、中秋「桂影满月」、重阳「秋山登高」、冬至「冬至数九」。只在节日当天自动启用。默认按北京时间日期，轮询 30 秒并在回到终端等时机补检查。区间之外平稳退回日常主题。
- **欢迎页**：直接运行 `nvim` 时接管原生空白欢迎页；不拦截带文件或恢复会话的启动。页顶部有原绘字符图、节日与当天纪念日，下方放打开文件、新建缓冲区和清单入口。
- **清单页签**：重要事项置顶，任务、待办、已完成分开。任务只保存在这台机器的 `stdpath("state")/jieqi/tasks.json`。不联网、不同步、不读系统日历。暂不支持同时在多个 Neovim 实例编辑同一个清单，内容冲突时请先刷新。
- **写代码时的浮窗**：当天第一次进入编辑区时提示节日、纪念日、重要事项以及未完成数。普通模式才弹出，不抢焦点，数秒后关闭；不替代、也不拦截 LSP 诊断、终端或其他通知。每个 Neovim 进程每天最多自动弹出一次；无内容不弹出。可关闭重要事项正文，只显示数量。

## 用 lazy.nvim 安装

已使用 [2774326573/nvim](https://github.com/2774326573/nvim) 的用户可直接执行 `:Lazy install`，配置中已包含节序和 Snacks，无需再添加下方代码。

自行配置时，先确认本机 Git 有权读取 `2774326573/jieqi.nvim` 私有仓库，然后按以下步骤安装。

1. 从下面两种配置中选一种。LazyVim 用户将代码保存到 Neovim 配置目录的 `lua/plugins/jieqi.lua`。直接使用 lazy.nvim 时，将返回的插件列表加入现有的 `spec`。
2. 重启 Neovim。lazy.nvim 默认自动安装缺失的插件。关闭了自动安装时，执行 `:Lazy install`，等安装完成后重启。
3. 运行 `:JieqiList` 检查清单能否打开。运行 `:JieqiWelcome` 查看欢迎页。

### Snacks 全屏版

推荐给 LazyVim 用户。已有 Snacks 配置时，请保留原有设置并启用 Dashboard，同时关闭其他启动页。

```lua
return {
  { "folke/snacks.nvim", lazy = false, priority = 1000, opts = { dashboard = { enabled = true } } },
  {
    "2774326573/jieqi.nvim",
    lazy = true,
    event = vim.fn.argc(-1) == 0 and "VimEnter" or "VeryLazy",
    cmd = {
      "JieqiWelcome", "JieqiList", "JieqiInfo", "JieqiDate", "JieqiSettings",
      "JieqiCalendar", "JieqiArt", "JieqiMotion", "JieqiWeather", "JieqiWeatherCity",
    },
    dependencies = { "folke/snacks.nvim" },
    config = function()
      require("jieqi").setup({ welcome = false, editor_themes = false })
      require("jieqi.welcome").attach(require("snacks"))
    end,
  },
}
```

空启动时，节序在 `VimEnter` 加载，赶在 Snacks 的 `UIEnter` 之前设置欢迎页。带文件启动时，节序等到 `VeryLazy` 再启用提醒。提前执行 `:JieqiList` 等命令也会触发加载。只想手动调用时可删除 `event` 行，欢迎页和提醒将不再自动启动。

### 基础版

只依赖 lazy.nvim 和 Neovim 0.10+，适合不使用 Snacks 的配置。请关闭其他启动页。若想保留编辑器原有配色，在 `opts` 中设置 `editor_themes = false`。

```lua
return {
  {
    "2774326573/jieqi.nvim",
    lazy = true,
    event = vim.fn.argc(-1) == 0 and "VimEnter" or "VeryLazy",
    cmd = { "JieqiWelcome", "JieqiList", "JieqiInfo", "JieqiDate", "JieqiTheme" },
    opts = {
      welcome = true,
      reminders = true,
      timezone = "china",             -- "local" 则按电脑本地日期判定
      default_theme = "jieqi-night",  -- 想用浅色可改 "jieqi-paper"
      show_important_titles = true,   -- false 只显示重要事项的数量
      events = {
        -- { name = "家人生日", date = "05-20", art = { "  ╭──╮", "  │心│", "  ╰──╯" } },
        -- { name = "亲友生日", lunar = "08-12", theme = "paper" },
        -- { name = "一次性纪念日", on = "2027-10-03" },
      },
    },
  },
}
```

亲友事件都由你自己填写。农历闰月默认不重复提醒，可设 `include_leap = true`。生日默认只出提示；加入 `theme = "paper"` 等主题名才在当日换色。若与传统节日重合，保留传统节日配色，两种事件都显示。要长期存放真实个人日期，不建议把这段配置提交到公开 GitHub。

## 全屏欢迎页：Snacks Dashboard

以下是 Neovim + Snacks 实际终端界面截图；日期和天气为测试值。独立演示和全屏版共用清单，但画面不同。若使用依赖 Neovim 0.11.2+ 的 LazyVim 版本，请按该版本要求升级 Neovim。

![春意安然、萤火纷飞、落叶纷飞、雪花纷纷](docs/screenshots/seasons.png)

![八个节日近景，春节为初一零点烟花](docs/screenshots/festivals.png)

[全图册：四季原图 · 24 小时 · 八个节日、50 张分镜](docs/screenshots/README.md)

<details>
<summary>展开 24 小时光影（上、下）</summary>

![零点至十一点](docs/screenshots/daylight-am.png)

![中午至二十三点](docs/screenshots/daylight-pm.png)

</details>

平日是四季风景。节前两天逐步推近，正日切换为完整节日场景，次日拉回。节日与太阳光各用各自的时间：默认用北京时间判断节日；日出日落有可用天气数据时跟随所选城市，否则用本机时间和季节估算。春节在除夕 23:45 起进入守岁场景，初一 00:00–00:19 显示烟花和爆竹，普通夜景仍然只亮灯；这里呈现的是[守岁辞旧迎新的民俗意象](https://www.ihchina.cn/news_1_details/11191.html)。

已有 Snacks Dashboard 时，用 `welcome = false`，在 Snacks 初始化后、`UIEnter` 前调用 `require("jieqi.welcome").attach(require("snacks"))`。设 `editor_themes = false` 可保留编辑器原主题。欢迎页保留原菜单，文字不被画面遮住；按 `i` 或运行 `:JieqiArt` 另开季节 SVG，SVG 不用作终端背景。动画只刷新欢迎页，离开或终端失焦会暂停；`:JieqiMotion` 可切换，启动前设置 `NVIM_JIEQI_MOTION=0` 可关闭。

在全屏欢迎页按 `w` 或运行 `:JieqiSettings` 打开设置：`c` 选天气城市、`x` 开关天气、`u` 刷新、`a` 切换动画、`s` 切换十二时辰标注。城市与开关只保存在本机，不按 IP 定位。天气由 [Open-Meteo](https://open-meteo.com/) 提供，需要 curl 和联网；未选城市、关闭天气或使用 `NVIM_OFFLINE=1` 时不发天气请求。宽窗口右侧显示天气及整月历，窄窗口显示本周；按 `C` 展开月历。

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

## 独立演示：基础欢迎页

如需预览指定日期，在已安装节序的 Neovim 中执行以下命令，复制输出的演示文件路径。

```vim
:lua print(require("lazy.core.config").plugins["jieqi.nvim"].dir .. "/demo-init.lua")
```

退出 Neovim，在 PowerShell 中运行以下命令，将示例路径换成刚才的输出。

```powershell
$env:JIEQI_DEMO_DATE = "2026-12-22"
nvim -u "D:/plugins/jieqi.nvim/demo-init.lua" -i NONE
Remove-Item Env:JIEQI_DEMO_DATE
```

独立演示显示基础欢迎页，不是下方的 Snacks 全屏版。冬至演示不改变系统时间。试写代码提醒可以用同一条命令加一个文件路径。演示和正式插件读取同一 Neovim 状态目录；若你在演示中添加任务，之后仍会看到它。

## 日历数据及验证

- 自动节日及亲友农历支持 **2025–2036**。月首和清明、冬至使用[香港天文台公历与农历对照表](https://www.hko.gov.hk/en/gts/time/conversion.htm)，例如[2027 年原表](https://www.hko.gov.hk/en/gts/time/calendar/text/files/T2027e.txt)。六个农历节日由普通月月首推导，闰月不重复触发。其他年份仍可手动切换，以及使用公历生日和纪念日。
- `tools/hko-dates.json` 是月首和节气的日期索引；更新索引后执行 `python3 tools/build-calendar.py > lua/jieqi/data.lua`。生成和测试用 Python，不是插件运行依赖。
- `tests/smoke.lua` 为 Neovim headless 回归；`tests/ui_smoke.py` 用 pexpect 驱动真实终端，测试空启动欢迎页、打开带空格文件、直接打开文件时不拦截、非聚焦浮窗及插入模式结束后提示。测试用独立状态目录，不能代替 Windows 本机终端的字体与热键验收。

- `tests/scenes.lua`、`tests/festival_scenes.lua` 和 `tests/lantern_cycle.lua` 覆盖全天光影、节前后切换、八种场景与跨时区、春节午夜边界。其余欢迎页与太阳时钟测试见 `tests/canvas.lua`、`tests/solar_clock.lua`。
