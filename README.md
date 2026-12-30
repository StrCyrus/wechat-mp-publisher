# wechat-mp-publisher

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

一个用于 **Antigravity / AI Coding Agent** 的微信公众号（`mp.weixin.qq.com`）自动排版与草稿箱发文技能（Agent Skill）。

只需把文章正文（支持纯文本、Markdown 或 HTML，含图或无图均可）和本地图片交给 AI 助手，即可自动完成：
- **一文一风封面定制**：内置强制封面风格多样化铁律（8 大差异化编辑风格池 + 明暗与版式强制轮换 + 禁用重复深色胶囊模板），并强制校验 `2.35:1` 横图与 `1:1` 居中安全区不切字。
- **自排版与文档导入**：支持「文档导入」直接无损导入以真实文章标题命名的 `.md` 正文，保留导语引用块、多级标题、手机端短段落与图注。
- **自上传**：直接通过隐藏 `<input type="file">` 批量上传本地插图与封面图到公众号素材库（避免触发卡死的系统文件对话框，将沙箱确认弹窗压缩至一次），并自动完成 `2.35:1` 与居中 `1:1` 封面裁剪。
- **自编辑**：严格遵循「先导入正文、再真实按键输入标题与摘要」顺序，配合字数计数器非零校验（防 `0/64` 与 `0/120` 假填），并按序在对应段落精准插入插图。
- **创作声明**：自动勾选并设置「创作来源」（默认支持 `个人观点，仅供参考`，也可按需切换为 `内容由AI生成`、`素材来源官方媒体/网络新闻` 等 7 种平台选项），按需支持 `原创` 与 `赞赏`。
- **安全护栏**：默认**只点击「保存为草稿」**，绝不自动点击「发表」；遇到微信扫码登录时自动暂停并交由人工扫码。

---

## 目录结构

```text
wechat-mp-publisher/
├── SKILL.md                      # 技能核心指令与 7 步安全工作流
├── references/
│   └── mp-dom-reference.md       # 微信公众号后台最新 DOM 选择器与交互规范
├── examples/
│   └── sample-article.md         # 推文结构与插图占位符示例
├── install.ps1                   # Windows 一键安装脚本
├── install.sh                    # macOS / Linux 一键安装脚本
├── LICENSE                       # MIT 开源协议
└── README.md
```

---

## 快速安装

### 1. 克隆仓库到本地

```bash
git clone https://github.com/StrCyrus/wechat-mp-publisher.git
cd wechat-mp-publisher
```

### 2. 运行安装脚本

**Windows (PowerShell)：**
```powershell
# 默认安装到全局 Antigravity (~/.gemini/config/skills) 和通用 (~/.agents/skills)
.\install.ps1

# 或仅安装到当前项目的 .agents/skills/ 目录
.\install.ps1 -ProjectPath "D:\你的公众号工作区"
```

**macOS / Linux (Bash)：**
```bash
chmod +x install.sh
./install.sh

# 或安装到指定项目目录
./install.sh --project /path/to/your/workspace
```

> 安装完成后，新建一个 AI 对话即可自动识别 `wechat-mp-publisher` 技能。

---

## 使用示例

安装完成后，在对话中直接把正文发给你的 AI 助手即可：

1. **纯文字文章（无插图）**：
   > “帮我把下面这段文章自动排版后保存到微信公众号草稿箱，创作声明选「个人观点，仅供参考」，封面帮我从图片库选或生成一张。”
2. **图文混排文章（带本地插图 + 封面）**：
   > “帮我把这篇文章发布到公众号草稿箱，封面用 `./cover.jpg`，第 2 段和第 5 段后面分别插入 `./fig1.png` 和 `./fig2.png`，创作来源选「个人观点，仅供参考」。”
3. **修改草稿箱已有文章**：
   > “打开草稿箱里标题叫《xxx》的文章，把第 3 段改一下并替换里面的第二张图，重新保存草稿。”

---

## 安全与注意事项

- **绝不自动发表**：技能内置硬性规则，仅允许点击「保存为草稿」（`#js_submit button`）或「预览」（`#js_preview button`），不会自动群发。
- **人工扫码登录**：不会尝试绕过微信登录。首次打开 `mp.weixin.qq.com` 时如出现二维码，会暂停等待你在浏览器窗格中扫码。
- **上传授权确认**：受浏览器沙箱安全策略约束，向公众号上传本地图片时会触发一次确认弹窗；本技能已优化为「图片库一次性批量上传」，将确认次数降至最低。

---

## License

[MIT](./LICENSE)
