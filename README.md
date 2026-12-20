# 节序 · jieqi.nvim

纯 Lua 的 Neovim 节气欢迎页。独立模式支持 Neovim 0.10+，基本功能可离线；全屏风景使用 Snacks Dashboard。建议用支持真彩色、中文和半块字符 `▀` 的终端。

- **日期主题**：平日「青瓷·墨夜」（也可指定你已安装的其他主题）。春节「朱门迎春」、元宵「上元灯市」、清明「柳岸微雨」、端午「青箬渡水」、七夕「鹊桥星河」、中秋「桂影满月」、重阳「秋山登高」、冬至「冬至数九」。只在节日当天自动启用。默认按北京时间日期，轮询 30 秒并在回到终端等时机补检查。区间之外平稳退回日常主题。
- **欢迎页**：直接运行 `nvim` 时接管原生空白欢迎页；不拦截带文件或恢复会话的启动。页顶部有原绘字符图、节日与当天纪念日，下方放打开文件、新建缓冲区和清单入口。
- **清单浮窗**：重要事项置顶，任务、待办、已完成分开。当前清单保存在本机 `stdpath("state")/jieqi/tasks.json`，跨天完成记录保存在同目录的 `history.sqlite3`。不联网、不同步、不读系统日历。暂不支持同时在多个 Neovim 实例编辑同一个清单，内容冲突时请先刷新。
- **写代码时的浮窗**：当天第一次进入编辑区时提示节日、纪念日、重要事项以及未完成数。普通模式才弹出，不抢焦点，数秒后关闭；不替代、也不拦截 LSP 诊断、终端或其他通知。每个 Neovim 进程每天最多自动弹出一次；无内容不弹出。可关闭重要事项正文，只显示数量。

## 生肖迎新

欢迎页、清单、月历、信息浮窗和日期查询会在公历日期旁显示农历干支与生肖。以春节为分界，例如 2027 年 1 月 1 日仍显示「丙午马年」，2 月 6 日起显示「丁未羊年」。农历年份使用内置的 2025–2036 年节日表。

公历 12 月 30 日和 31 日，Snacks 欢迎页自动播放当年和来年两只生肖相互拜年的像素动画。1 月 1 日恢复原有的元旦场景。动画沿用欢迎页的动效开关，关闭时显示静态画面。

除夕当天，旧年和新年生肖在朱门两侧相互拜年。23:45 起，屋顶上方开始放烟花。初一零点，旧年生肖退场，新年生肖留下拜年，空中烟花更密，门前点燃爆竹。00:20 烟花和爆竹结束，生肖动画持续到初一结束。

运行 `:JieqiFestival 除夕` 预览守岁，按 `l` 切到春节零点，按 `h` 返回。也可直接运行 `:JieqiFestival 春节`。预览采用即将到来的春节，初一当天则显示当年的生肖。

运行 `:JieqiZodiac` 预览今年年末的画面，也可用 `:JieqiZodiac 2026` 查看马迎羊。按 `h` / `l` 切换年份，空格暂停或继续，`r` 重播，`q` 或 Esc 关闭。不修改系统日期和真实欢迎页。

## 节日倒计时

欢迎页、`:JieqiCalendar` 和 `:JieqiInfo` 显示最近的节日和日期，例如「距冬至还有 2 天 · 12月22日」。按节序配置的时区计算自然日，节日当天显示「今天是冬至」，次日自动转向下一个节日。节日重合时并列显示。

开启每日提醒后，节前 3 天和节日当天进入编辑区也会看到提示。倒计时使用内置日历，离线可用。在 Snacks 欢迎页按 `w` 再按 `g`，可以同时开关国际节日场景和倒计时中的国际节日。

## 节日像素预览

运行 `:JieqiFestival` 浏览 13 个节日，也可以直接输入 `:JieqiFestival 中秋` 或用 Tab 补全英文标识。按 `h` / `l` 切换，空格暂停或继续，`r` 换一组随机动效并重播，`q` 或 Esc 退出。切换节日时画面用约 0.6 秒淡入淡出，连续切换会从当前画面接续。预览使用独立窗口和示例时段，不改日期、天气或清单。建议使用真彩色终端，窗口越大越容易看到细节。

欢迎页的人物只入场一次。环境动效各自计时，例如春节零点的烟花、元宵灯穗、清明柳雨、端午船桨与水花、七夕星河、中秋桂花、重阳秋叶和冬至炉火。冬至、圣诞的户外降水在欢迎页仍跟随天气设置。预览展示这两个节日的雪景。

## 四季与当地天气

欢迎页始终按日期保留春夏秋冬的山色。按 `w` 打开设置，按 `v` 切换天气动效，按 `q` 返回欢迎页。选择保存在本机。

- **跟随当地天气**（默认，`:JieqiSky auto`）按所选城市的 [Open-Meteo 天气代码](https://open-meteo.com/en/docs)、云量和风速风向绘制晴空、流云、雾、雨、雷雨或雪。冬天阴雨时不会自动飘雪。冬至窗外和圣诞街景也跟随天气，其他节日保留专属画面。等待查询时先显示当季山景。
- **四季原景**（`:JieqiSky season`）春天花瓣随风，夏日有飞鸟、入夜有萤火，秋天落叶翻飞，冬天持续飘雪。每次新开欢迎页，轨迹、疏密和节奏都会变化。未配置城市、天气关闭或离线时也使用原景。切换动效不会更改天气卡片或城市设置。

红帽小人从左侧走进来，在画面下方随机散步。节日行人从左右两侧错峰入场，沿街道、小径和岸边随机走停、转身。摊主到位后继续忙活，桨手随船入场。提醒浮窗仍只下落一次。天气更新或切换模式时不会重播入场。飘雪时远处雪花细小、缓慢，近处雪花明亮，随风偏移更明显。天气动效在终端失焦时继续，隐藏欢迎页后暂停。用 `:JieqiMotion` 开关动画，或设置 `NVIM_JIEQI_MOTION=0` 禁用动画。

今日提醒与临近待办从上方滑至下方，提醒刷新时保持原位。普通提醒到时消失，临近待办按原规则常驻。主动聚焦待办时直接定位，方便键盘操作。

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
      "JieqiCalendar", "JieqiArt", "JieqiMotion", "JieqiWeather", "JieqiWeatherCity", "JieqiZodiac",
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

平日是四季风景。节前两天逐步推近，正日切换为完整节日场景，次日拉回。节日与太阳光各用各自的时间：默认用北京时间判断节日；日出日落有可用天气数据时跟随所选城市，否则用本机时间和季节估算。春节场景取材于[守岁辞旧迎新的民俗意象](https://www.ihchina.cn/news_1_details/11191.html)，具体时段见「生肖迎新」。

已有 Snacks Dashboard 时，用 `welcome = false`，在 Snacks 初始化后、`UIEnter` 前调用 `require("jieqi.welcome").attach(require("snacks"))`。设 `editor_themes = false` 可保留编辑器原主题。欢迎页保留原菜单，文字不被画面遮住；按 `i` 或运行 `:JieqiArt` 另开季节 SVG，SVG 不用作终端背景。动画只刷新欢迎页，欢迎页隐藏后暂停，终端失焦时保留四季和天气动效；`:JieqiMotion` 可切换，启动前设置 `NVIM_JIEQI_MOTION=0` 可关闭。

在全屏欢迎页按 `w` 或运行 `:JieqiSettings` 打开设置：`c` 选天气城市、`x` 开关天气、`u` 刷新、`a` 切换动画、`s` 切换十二时辰标注。城市与开关只保存在本机，不按 IP 定位。天气由 [Open-Meteo](https://open-meteo.com/) 提供，需要 curl 和联网；未选城市、关闭天气或使用 `NVIM_OFFLINE=1` 时不发天气请求。天气查询遇到超时或临时网络故障会在 1.5 秒后重试一次，继续失败时，欢迎页按 30 秒、90 秒、5 分钟的间隔重试。限流时等待 5 分钟。查询失败时保留本次会话中同一城市的上次数据。宽窗口右侧显示天气及整月历，窄窗口显示本周；按 `C` 展开月历。

## 操作

| 命令 / 按键 | 用途 |
| --- | --- |
| `:JieqiWelcome` | 显示欢迎页（当前窗口） |
| `:JieqiList` | 打开浮动清单；已打开则跳转 |
| 清单 `d` | 删除光标所在的任务或待办，不存档 |
| 清单 `D` | 立即归档当前筛选范围内的已完成项，保留未完成项 |
| 清单或归档 `c` | 给当前事项设置分类，留空清除 |
| 清单或归档 `F` / `R` | 查看分类与数量并筛选 / 重置筛选 |
| 归档 `/` | 编辑查询条件，回车查询，Esc 取消 |
| 完成记录 `d` | 永久删除光标所在的一条归档记录 |
| 清单 `H` / `:JieqiHistory` | 查看完成记录，用 `[` 和 `]` 翻页，按 `q` 或 Esc 返回 |
| `:JieqiHistory 2026-12-17` | 只看指定日期的归档记录 |
| `:JieqiInfo` | 手动打开信息浮窗 |
| `:JieqiTheme mid_autumn` | 手动锁定中秋主题，持续到本次退出或恢复自动 |
| `:JieqiTheme auto` / `:JieqiTheme off` | 恢复自动 / 停用自动并回日常色 |
| `:JieqiDate 2027-02-06` | 查这天会用什么主题，不改变当前设置 |
| `:JieqiZodiac [年份]` | 预览对应年份 12 月 30、31 日的生肖动画（Snacks） |
| 欢迎页 `f` / `e` / `l` | 打开文件 / 新建缓冲区 / 去清单 |
| 清单 `t` / `a` | 添加任务 / 待办 |
| 清单 `!` / `Enter` | 标记或取消重要 / 切换完成 |
| `r` / `q` | 刷新 / 关闭当前节序页面 |

### 分类与归档查询

新建时可输入 `#工作/Qt 修复窗口缩放`。分类可自定义，用斜线分层，每条记录有一个分类路径。筛选 `#工作` 会同时列出 `#工作` 和 `#工作/Qt`，不会匹配 `#工作室`。名称不含空格或井号，最多 48 个字符。没有分类的项目按 `#未分类` 查找，旧归档也可直接按 `c` 补分类。

在筛选后的清单中新建事项会沿用当前分类，手动输入新分类可覆盖。按 `H` 进入归档时也会沿用该分类。归档中按 `/` 或用命令输入查询，所有条件需同时满足。每页 50 项，按完成日期倒序排列。

| 示例 | 显示内容 |
| --- | --- |
| `:JieqiHistory 2026-12 #工作` | 当月该分类及其子分类的完成记录 |
| `:JieqiHistory 2026-12-01..2026-12-17 任务 !` | 含起止两日的重要任务 |
| `:JieqiHistory #工作/Qt 修复 窗口` | 标题同时含“修复”和“窗口”的 Qt 记录 |
| `:JieqiHistory #未分类 待办` | 待补分类的已归档待办 |

可组合一个日期条件、一个分类、一个类型（任务或待办）、重要标记 `!` 和多个关键词。要搜索保留词本身，前面加 `=`，例如 `=任务`。已完成但还未归档的事项在清单里查看。

删除和清空操作都需要在弹窗按 `y` 确认。按 `n`、Esc、回车或 `q` 取消。

当天完成的项目仍可用 Enter 撤销。按节序时区（默认北京时间）跨日后，或下次启动时，节序自动将之前完成的任务和待办写入 SQLite，再从清单移除。未完成的项目保留原有计时和重要标记。旧版本缺少完成日期的项目从首次升级当天开始计日。

归档需要支持 JSON 的 sqlite3（3.38+）。可用 `NVIM_SQLITE` 指定路径，也可使用配置目录的 `bin/sqlite3.exe` 或 PATH 中的 sqlite3。写入失败时保留原清单，修复后在清单按 `r` 重试。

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
