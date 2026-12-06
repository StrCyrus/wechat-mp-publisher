---
name: wechat-mp-publisher
description: >-
  Automate drafting and editing articles on the WeChat Official Account Platform
  (微信公众号平台, mp.weixin.qq.com) via the browser subagent. Use when the user
  wants to create or edit a WeChat article draft, upload a cover image (上传封面),
  write or edit body copy (正文文案), insert or edit article illustrations
  (公众号文章插图), mark creation declarations (创作声明 / 创作来源 / 原创),
  or save a draft.
---

# WeChat Official Account Publisher (微信公众号自动发文与编辑)

Use this skill to create or edit drafts on `https://mp.weixin.qq.com/` through the `browser` subagent.
Detailed CSS selectors, URL patterns, and UI quirks live in [references/mp-dom-reference.md](./references/mp-dom-reference.md) — read it before composing browser subagent prompts.

## Safety Rules

1. **Never auto-publish**: Only click **保存为草稿** (`#js_submit button`) or **预览** (`#js_preview button`). NEVER click **发表** (`#js_send button.mass_send`) unless the user explicitly asks to publish after reviewing the draft.
2. **QR Login Handoff**: Never attempt to bypass login. If `mp.weixin.qq.com` shows the QR code screen, pause and ask the user to scan it in the browser pane, then resume the **same** browser subagent via `send_message`.
3. **File Staging for Uploads**: The `browser` subagent is sandboxed. Before uploading any local cover or illustration image, copy each file into `<Artifact Directory Path>/browser_sandbox/uploads/<filename>` (single-segment filename) and pass only the bare `<filename>` to the subagent for `setInputFiles` / `fileChooser.setFiles`.

## Workflow

### Step 1: Collect Inputs & Stage Local Images

Before launching the browser subagent, gather from the user or workspace files:
- **Target**: New article (`写新文章`) or an existing draft in `草稿箱` (provide draft title to match).
- **Title (标题)**: Max 64 characters.
- **Author (作者)**: Optional, max 8 characters.
- **Body Copy (正文文案)**: Plain text, Markdown (convert to clean inline-styled HTML before pasting), or rich HTML.
- **Illustrations (正文插图)**: Optional. Local image paths and target insertion positions (e.g., after a specific heading/paragraph), or instructions to replace/delete an existing image. If the article has **no illustrations**, skip Step 4 directly.
- **Cover Image (封面)**: Local image path, image library choice, `从正文选择`, or `一键生成封面` if no local cover is provided.
- **Digest (摘要)**: Optional, max 120 characters (auto-summarize from the article if omitted).
- **Creation Declaration (创作来源)**: One of the 7 platform options. Default to `个人观点，仅供参考` for personal commentary/analysis unless the user specifies another option (e.g., `内容由AI生成`, `素材来源官方媒体/网络新闻`, `无需声明`; full list in [references/mp-dom-reference.md](./references/mp-dom-reference.md)).
- **Originality (原创)**: Optional (`文字原创` / `无需声明`).

### Auto-Formatting Guidelines (自排版)

When the user provides raw text or rough notes instead of pre-formatted Markdown/HTML:
1. Structure the copy with a concise lead-in blockquote (`>`), clear section headings (`##`, `###`), short mobile-friendly paragraphs, and restrained bold emphasis.
2. If illustrations are included, insert explicit single-line placeholders (`[[INSERT_IMAGE:<filename>]]`) followed by a centered caption line.

Stage all local images (if any) into `<Artifact Directory Path>/browser_sandbox/uploads/`:
- **Windows (PowerShell)**:
```powershell
New-Item -ItemType Directory -Force "<ArtifactDir>\browser_sandbox\uploads" | Out-Null
Copy-Item "<local_image_path>" "<ArtifactDir>\browser_sandbox\uploads\<filename>"
```
- **macOS / Linux (bash)**:
```bash
mkdir -p "<ArtifactDir>/browser_sandbox/uploads"
cp "<local_image_path>" "<ArtifactDir>/browser_sandbox/uploads/<filename>"
```

### Step 2: Open WeChat MP & Ensure Login

Delegate to the `browser` subagent (`Model: "flash"`):
1. Navigate to `https://mp.weixin.qq.com/`.
2. If the QR login page appears (`微信扫一扫，选择公众平台账号登录`), stop and report back so the user can scan it.
3. Once logged in, read `token=<TOKEN>` from the URL (`cgi-bin/home?...&token=<TOKEN>`).
4. **New article**: Click `文章` under `新的创作` (`.new-creation__menu .new-creation__menu-item`). **Note**: This opens a **new tab** — switch to the new editor tab. Alternatively, navigate directly to:
   `https://mp.weixin.qq.com/cgi-bin/appmsg?t=media/appmsg_edit_v2&action=edit&isNew=1&type=77&createType=0&token=<TOKEN>&lang=zh_CN`
5. **Existing draft**: Open `草稿箱` (`https://mp.weixin.qq.com/cgi-bin/appmsg?begin=0&count=10&type=77&action=list_card&token=<TOKEN>&lang=zh_CN`), locate the target draft card, and click its edit button (opens a new tab).

### Step 3: Import/Edit Body Copy First, Then Fill Title & Author

- **Order matters**: Always import or paste the **body copy first**, and fill the **title last** so document import never overwrites the title state.
- **Body Copy**: Focus `.rich_media_content .ProseMirror` (ProseMirror inside a mock-iframe `<div>`, NOT a real `<iframe>`).
  - For **rich HTML** (headings, bold, lists, styled sections): if `page.evaluate` is available, dispatch a synthetic `ClipboardEvent('paste')` with `text/html` and `text/plain` payloads onto `.rich_media_content .ProseMirror`.
  - **Sandbox fallback (`文档导入`)**: When `page.evaluate` / `ClipboardEvent` is unavailable in the browser sandbox, use the editor's **文档导入** dialog with a Markdown (`.md`) buffer. **CRITICAL**: Name the uploaded file with the **exact article title** (e.g., `<Title>.md`), NEVER a generic placeholder like `article.md` (WeChat MP can sync the filename into the article title model when no H1 is present).
  - For **editing existing copy**: locate the target paragraph/node inside `.rich_media_content .ProseMirror`, select it, and replace via keyboard input.
- **Title (fill AFTER body import)**: Focus `#js_title_main .title-editor__input .ProseMirror` (ProseMirror `contenteditable`, NOT `<input>`). Do **NOT** rely on `.fill()` alone (which can update DOM text without syncing ProseMirror's internal model). Click to focus, press `Control+A` / `Backspace`, and type using real keyboard events (`pressSequentially` / `type`). Immediately verify `#js_title_main em.frm_counter` updates from `0/64` to `<N>/64`.
- **Author**: Fill `input#author` (max 8 chars).

### Step 4: Batch-Upload Images & Insert Illustrations (正文插图，无图可跳过)

*(If the article has no body illustrations and only a cover image, skip straight to Step 5.)*

- **Minimize upload approval prompts (Batch Upload)**: Each `setInputFiles` call in the browser sandbox triggers a user confirmation prompt. To reduce prompts to **one** confirmation:
  1. Open the image library modal (`#js_editor_insertimage` → `从图片库选择`, or cover → `从图片库选择`).
  2. Upload **all** staged illustration and cover images together in a single batch (`multiple`) via the modal's `上传文件` input (`.js_upload_btn_container` hidden `<input type="file">`).
  3. Wait for all thumbnails to finish uploading in `#js_image_dialog_list_wrp`, then insert illustrations and select the cover directly from the library (`从图片库选择`) without triggering further upload prompts.
- **Insert from library**: Place the caret at the target paragraph inside `.rich_media_content .ProseMirror` → click `#js_editor_insertimage` → `li.js_img_from_local` (`从图片库选择`) → select the uploaded image in `#js_image_dialog_list_wrp` → click `下一步` / confirm.
- **Single-image inline upload (fallback)**: If uploading a single image directly at the caret, hover/click `#js_editor_insertimage` and set the staged file on `#js_editor_insertimage ul.js_img_dropdown_menu input[type="file"]`, then wait for the `<img>` element to finish uploading (`complete && naturalWidth > 0`).
- **Edit/replace an existing illustration**: Click the target `<img>` inside `.rich_media_content .ProseMirror` to bring up the inline image toolbar (replace, crop, align, caption, delete), or select the image and press `Backspace` / `Delete` then insert the replacement image at that exact spot.

### Step 5: Select Cover Image & Fill Digest (封面与摘要)

1. Scroll down to `#js_cover_area`.
2. Hover `.js_cover_btn_area` (`拖拽或选择封面`) to reveal the floating menu.
   - **Quirk**: There is NO direct `本地上传` item in the cover menu.
   - Click `从图片库选择` → pick the cover image already batch-uploaded in Step 4 from `#js_image_dialog_list_wrp` (or click `上传文件` if not yet uploaded) → click `下一步` → adjust/confirm the 2.35:1 & 1:1 crop → click `确认` / `完成`.
   - If the cover image is already in the article body: click `从正文选择` instead.
3. Fill `textarea#js_description` with the digest (optional, max 120 chars) using real keyboard input (`click` + `pressSequentially` / `type`, not `.fill()` alone), and verify `#js_description_area em.frm_counter` updates from `0/120` to `<N>/120`.

### Step 6: Mark Creation Declaration (`创作来源`) & Originality (`原创`)

- **Creation Declaration (`创作来源`)**:
  1. Scroll to `#js_claim_source_area`.
  2. Click `.js_claim_source_desc` (avoid clicking `.js_tipsIcon` on the outer label, which only opens a tooltip).
  3. In the `创作来源` modal (`form.claim-source_dialog_panel .weui-desktop-radio-group`), click the label matching the requested option (exact strings in [references/mp-dom-reference.md](./references/mp-dom-reference.md)).
  4. Click the primary `确认` button (`.weui-desktop-dialog__ft button.weui-desktop-btn_primary`).
- **Originality (`原创`)** *(only when requested)*:
  1. Click `#js_original .js_original_apply`.
  2. Select `文字原创`, fill author, check `.original_agreement label.weui-desktop-form__check-label`, and click `确定`.

### Step 7: Validate & Save Draft

Before clicking save, verify in the live DOM:
1. Title counter (`#js_title_main em.frm_counter`) is **strictly non-zero** (never `0/64`) and ≤ 64, and the rendered title matches the requested title (not a fallback like `article`). If digest was filled, `#js_description_area em.frm_counter` is also non-zero.
2. Body word count (`正文字数`) is non-zero and all inserted `<img>` tags have loaded (`complete && naturalWidth > 0`, no upload-progress spinner).
3. Cover preview is rendered in `#js_cover_area`.
4. `#js_claim_source_area .js_claim_source_desc` shows the selected declaration text (not `未添加`).
5. Click `#js_submit button` (`保存为草稿`) and wait for the save confirmation toast (`已保存` / `#auto_save_container` timestamp update).
6. Report the saved draft summary and screenshot path to the user.
