# AGY Stats Bar

轻量级 macOS 顶部菜单栏插件，用于实时统计 **Google Antigravity** 本地的估算费用、总请求数、Token 消耗与缓存命中率。

<p align="center">
  <img src="./assets/preview.jpg" width="380" alt="AGY Stats Bar 预览" />
</p>

## 特性

- **零依赖 & 零模型消耗**：基于 macOS 原生 `osascript`（JXA + Cocoa + WebKit）与系统自带 `ruby` 实现，不依赖 Node.js / Xcode，不经过大模型，不消耗 Token。
- **独立于软件本体**：只读取 `~/.gemini/antigravity/brain/` 下的本地会话日志，Antigravity 软件更新不影响使用。
- **4 个时间维度**：支持切换 `当天`（按 24 小时柱状图展示）、`近 7 天`、`近 30 天`、`全部`。
- **4 个核心指标**：总成本（按参考单价估算）、总请求数、真实消耗 Tokens（输入 / 输出）、缓存命中率（命中 / 总输入）。
- **趋势柱状图**：支持切换 `Tokens` / `请求` / `成本`，鼠标悬停查看明细。

## 一键安装

```bash
curl -fsSL https://raw.githubusercontent.com/Luckycoin0818/agy-stats-bar/main/install.sh | bash
```

或在本地克隆/下载后执行：

```bash
bash install.sh
```

## 卸载

```bash
bash uninstall.sh
```

## 自定义模型单价

可编辑 `~/.local/share/agy-stats-bar/collect.rb` 顶部的 `PRICING_RULES` 调整各模型的参考单价（美元 / 每百万 Token）。
