<p align="center">
  <img src="TiaoxiuAlarm/Assets.xcassets/AppIcon.appiconset/app_icon.png" width="88" height="88" alt="FlexWake 应用图标">
</p>

<h1 align="center">FlexWake</h1>

<p align="center"><strong>智能调休闹钟</strong><br>节假日自动跳过，周末补班照常响。</p>

<p align="center"><strong>iOS 17+</strong> · <strong>SwiftUI</strong> · 2026–2027 调休日历</p>

<p align="center">
  <a href="#界面预览">界面预览</a> ·
  <a href="#快速上手">快速上手</a> ·
  <a href="#响铃规则">响铃规则</a> ·
  <a href="#构建与验证">构建与验证</a>
</p>

## 界面预览

<p align="center">
  <a href="docs/screenshots/alarm-dashboard.png"><img src="docs/screenshots/alarm-dashboard.png" width="220" alt="闹钟首页显示下一次响铃、倒计时和未来七天安排"></a>
  <a href="docs/screenshots/holiday-calendar.png"><img src="docs/screenshots/holiday-calendar.png" width="220" alt="调休日历显示 12 月 1 日设为自定义放假，当天闹钟不响"></a>
  <br>
  <sub>闹钟首页 · 调休日历</sub>
</p>

<p align="center">
  <a href="docs/screenshots/alarm-editor.png"><img src="docs/screenshots/alarm-editor.png" width="220" alt="闹钟编辑页显示四种作息、晨光铃声试听和稍后提醒间隔"></a>
  <a href="docs/screenshots/dark-settings.png"><img src="docs/screenshots/dark-settings.png" width="220" alt="深色设置页显示通知状态、自定义日期和官方节假日入口"></a>
  <br>
  <sub>闹钟编辑 · 深色设置</sub>
</p>

## 功能

- **按作息自动调休。** 支持双休、周六半天、单休和每天四种作息。每个闹钟可以独立设置名称、时间、作息和铃声，也可以单独暂停或删除。
- **提前核对响铃。** 首页显示下一次响铃和未来七天安排，并区分预计响铃与 iOS 已接受的通知。打开月历可查看任意一天每个闹钟的响铃结果和理由。
- **处理临时放假和补班。** 在日历选中日期，或从设置添加自定义放假、补班。保存后，首页、日历和通知排程会重新计算。
- **自选铃声和稍后提醒。** 可选内置 29 秒晨光铃声、系统提示音或静音。晨光可在编辑页试听。开启「稍后提醒」后，可长按闹钟通知并选择在 1–30 分钟后再次提醒。
- **本地使用。** 无需账号，闹钟和自定义日期保存在设备上。外观支持跟随系统、浅色和深色。

## 快速上手

1. 打开 FlexWake，在「设置 → 响铃与通知」开启通知并允许声音。
2. 在「闹钟」页点右上角 **＋**。设置起床时间、名称和作息，然后点「保存」。
3. 回到首页确认下一次响铃显示「已安排」。想知道某天为什么响或不响，可以在「日历」选中当天查看。
4. 如果单位通知临时放假或补班，在该日期的详情中点编辑图标，选择「放假」或「补班」并保存。

## 响铃规则

闹钟关闭时暂停排程。启用的闹钟统一按**北京时间**计算，并按以下顺序判断某天是否响铃：

1. **自定义日期。** 手动设为放假就跳过，设为补班就响铃。
2. **官方放假与补班。** 内置日历中的放假日跳过，补班日响铃。
3. **常规作息。** 双休为周一至周五，周六半天和单休为周一至周六，每天模式为周一至周日。四种作息均应用前两级规则。

例如，一个设为 07:00 的双休闹钟，会在 **2027 年 1 月 31 日（周日补班）**响铃，在 **2 月 5 日（春节假期）**跳过。如果你把 1 月 31 日手动设为放假，当天也会跳过。

内置节假日数据覆盖 **2026、2027 年**。其他年份按常规作息和自定义日期计算。数据来源为国务院办公厅发布的两份通知。[2026 年节假日安排](https://www.beijing.gov.cn/zhengce/zhengcefagui/202511/t20251104_4258873.html) · [2027 年节假日安排](https://www.dxh.gov.cn/ZWGK/zc_zwgk/ZFWJ/TZGG/202611/t20261106_2875104.shtml)

### 通知排程

FlexWake 通过 iOS **本地通知**提醒。常规排程最多覆盖含当天在内的 45 天，共保留最多 60 条待触发通知。常规通知优先安排近期响铃。打开应用或更改闹钟、日期规则后会重新核对排程。

- **首页显示「预计 · 尚未安排通知」**，可在「设置 → 响铃与通知」查看权限、已安排条数和覆盖到哪一天。长时间未打开应用时，重新打开即可续排。
- **收到提醒但没有声音**，请检查闹钟铃声和 iOS 的通知权限、静音及专注模式设置。锁屏声音和振动效果以实体 iPhone 为准。

## 构建与验证

需要一台安装了 Xcode 的 Mac，以及 iOS 17 或更新版本的 iPhone 或模拟器。工程使用 Xcode 16 引入的可构建文件夹，本项目已用 Xcode 26.6 验证。[Apple Xcode 16 发布说明](https://developer.apple.com/documentation/xcode-release-notes/xcode-16-release-notes?changes=_5_2)

```sh
git clone https://github.com/Miracle-Tang/FlexWake.git
cd FlexWake
open TiaoxiuAlarm.xcodeproj
```

在 Xcode 中选择 **TiaoxiuAlarm** scheme 和 iPhone 模拟器，按 **⌘R** 运行。真机安装时，在 **Signing & Capabilities** 中选择自己的 Team。若默认 Bundle Identifier 无法签名，改为你可用的唯一标识符，再选中实体 iPhone 运行。

### 排程回归检查

在仓库根目录运行，覆盖常规作息、官方调休、自定义日期优先级、北京时间、排程上限和旧版闹钟数据解码。

```sh
swiftc TiaoxiuAlarm/Models.swift TiaoxiuAlarm/HolidayCalendar.swift \
  Tests/AlarmScheduleChecks.swift -o /tmp/flexwake-schedule-checks
/tmp/flexwake-schedule-checks
```

模拟器已验证闹钟新增、编辑、删除和启停、自定义日期覆盖，以及到点通知送达。实体 iPhone 的锁屏铃声、振动和「稍后提醒」二次送达仍待验证。

### 代码入口

- [界面入口](TiaoxiuAlarm/Views.swift)组织闹钟、日历和设置三个页面。
- [节假日与排程](TiaoxiuAlarm/HolidayCalendar.swift)定义官方日期、规则优先级和未来响铃时间。
- [通知服务](TiaoxiuAlarm/Services.swift)管理权限、系统待触发通知和稍后提醒。
- [本地存储](TiaoxiuAlarm/AlarmStore.swift)保存闹钟和自定义日期。

发现节假日数据有误或遇到通知问题，可以在 [GitHub Issues](https://github.com/Miracle-Tang/FlexWake/issues) 反馈。请注明日期、作息模式和 iOS 版本，便于复现。

<!--
📌 历史对话蒸馏记忆见根目录 [MEMORY.md](MEMORY.md)：沉淀了过往关键决策、踩过的坑、当前状态。**按需参考、非必读**——需要了解"为什么这么做/以前踩过什么坑/当前进展"时再查阅。
-->
