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
Detailed CSS selectors, URL patterns, and UI quirks live in [references/mp-dom-reference.md](./references/mp-dom-reference.md) — read it before composing browser subagent prompts. In that reference, selectors marked **已核** were verified against the live backend; selectors or steps marked **待核** must not be invented or treated as confirmed. If a 待核 control cannot be identified on the live page, stop and report; do not guess a selector.

## Safety Rules

1. **Never auto-publish**: Only click **保存为草稿** (`#js_submit button`) or **预览** (`#js_preview button`). NEVER click **发表** (`#js_send button.mass_send`) unless the user explicitly asks to publish after reviewing the draft.
2. **QR Login Handoff**: Never attempt to bypass login. If `mp.weixin.qq.com` shows the QR code screen, pause and ask the user to scan it in the browser pane, then resume the **same** browser subagent via `send_message`.
3. **File Staging for Uploads**: The `browser` subagent is sandboxed. Before uploading any local cover, illustration, or import document, copy each file into `<Artifact Directory Path>/browser_sandbox/uploads/<filename>` (single-segment filename) and pass only the bare `<filename>` to the subagent for `setInputFiles` / `fileChooser.setFiles`.
4. **No Native OS File Dialogs**: NEVER click visible file upload buttons (`本地上传`, `上传文件`, `a.webuploader-pick`, `.import-file-dialog__uploader-upload`, `.js_upload_btn_container`) — clicking them triggers a blocking native Windows/OS Open File dialog. Always call `.setInputFiles(...)` directly on the hidden `<input type="file">` element.

## Cover Design Diversity & Anti-Template Rules (封面风格强制多样化铁律)

When designing a new cover image for an article (skip only if the user already supplied a final cover file):

1. **Ban Repeated Cover Skeletons (禁止千篇一律模板化)**:
   - **STRICTLY FORBIDDEN** as a default template: repeating "dark grid background + corner L-brackets + top eyebrow capsule pill + centered 2-line white/gradient title + 2 bottom rounded glass pills + left/right symmetrical wireframe cards".
   - **No consecutive visual repeats**: Never use the same background polarity (e.g., two dark-mode tech covers in a row) or the same layout skeleton across consecutive articles. Check the most recent article's cover style first and intentionally rotate to a genuinely distinct visual direction.
2. **Bind Visual Style Tightly to Article Subject Elements (紧扣文章主题要素定制风格)**:
   - Extract concrete visual metaphors, materials, props, color palettes, and typographic personality directly from the article's topic, selecting or blending from distinct editorial styles:
     - **Warm Editorial Newspaper / Magazine (亮底暖纸报刊风)**: Cream newsprint background, bold serif masthead, fine hairline rules, vermilion stamp or ink sketches (best for deep reviews, trend essays, op-eds).
     - **Swiss Bold Poster / Bauhaus Color-Block (瑞士海报撞色风)**: Crisp white base with bold Klein blue / vermilion red / warm yellow geometric blocks, oversized sans typography & big numeric anchors, zero glow & zero rounded pills (best for checklists, design systems, playbooks).
     - **Daylight Product Studio (明快日光白棚风)**: Soft white/light-titanium studio lighting, crisp physical/device subject with generous negative space and restrained single-line title (best for product launches, iOS/hardware/app demos).
     - **Risograph / Pop Collage (孔版印刷剪报拼贴风)**: Torn-paper collage, bold ink-outlined stickers, vibrant orange/cobalt/cream contrast (best for pitfall breakdowns, hands-on critiques, playful topics).
     - **Naturalist Plate / Vintage Science (博物图鉴科学手绘风)**: Warm parchment paper texture, fine ink/watercolor botanical or scientific specimen plates, classical serif lettering (best for AI science explainers, bio/math/medical topics).
     - **Cinematic Film Still / Darkroom (电影剧照纪实风)**: High-emotion real photography or text-free editorial artwork, subtle film grain, minimalist subtitle-style title with zero UI cards or pills (best for video generation showcases, narrative stories).
     - **Cyanotype Blueprint / Engineering Notebook (蓝晒图/工程手稿风)**: True Prussian-blue cyanotype white linework or light graph paper with red pen hand-annotations (best for cloud compute, open-source pipelines, architecture guides).
     - **Oil / Woodcut Editorial Metaphor (油画/版画艺术隐喻风)**: Narrative-driven text-free artwork taking center stage with minimal unboxed title placement in breathing space (best for macro AI essays, human-vs-AI themes, security/cryptography).
3. **Dual-Crop Safe Zone & Visual Verification Gate (双比例安全区硬校验)**:
   - Render covers at `2.35:1` (`2350×1000` recommended) while keeping the core title and key focal copy strictly inside the centered `1:1` square safe zone (`1000×1000`, `x=675..1675`) with comfortable left/right breathing margins and zero orphan character wraps (`孤字换行`).
   - Always generate a centered `1:1` preview crop alongside the `2.35:1` cover and visually inspect BOTH before staging; on WeChat MP's cover cropper (`编辑封面`), explicitly verify and horizontally center the `1:1 (转发卡片)` crop box (`translate(-29%, 0%)` / midpoint) so forwarding cards never clip text.

## Workflow

### Step 1: Collect Inputs & Stage Files

Before launching the browser subagent, gather from the user or workspace files:
- **Target**: New article (`写新文章`) or an existing draft in `草稿箱` (provide draft title to match).
- **Title (标题)**: Max 64 characters. This exact title is also the import filename (see below).
- **Author (作者)**: Optional, max 8 characters.
- **Body Copy (正文文案)**: For a new article, prepare a Markdown file for **文档导入**. The `.md` filename **must be the real article title** (for example `密码学危机重创比特币？社区分歧将何去何从？.md`). **Forbidden**: placeholder names such as `article.md`, `draft.md`, `body.md`, or `untitled.md`. If the title contains characters the filesystem rejects, replace only those illegal characters, record both the real title and the actual filename, and still do not use a generic placeholder name.
- **Illustrations (正文插图)**: Local image paths and target insertion positions (e.g., after a specific heading/paragraph), or instructions to replace/delete an existing image.
- **Cover Image (封面)**: Local image path, or later choose an already-uploaded library image, or `从正文选择`.
- **Digest (摘要)**: Required before save, max 120 characters. The digest counter must not remain `0/120`.
- **Creation Declaration (创作来源)**: One of the 7 platform options (e.g., `内容由AI生成`, `个人观点，仅供参考`, `无需声明`; full list in [references/mp-dom-reference.md](./references/mp-dom-reference.md)).
- **Originality (原创)**: Optional (`文字原创` / `无需声明`).

Stage the import `.md` and **all** illustration and cover images into `<Artifact Directory Path>/browser_sandbox/uploads/` (use `Copy-Item` on Windows or `cp` on Linux):
```powershell
New-Item -ItemType Directory -Force "<ArtifactDir>\browser_sandbox\uploads" | Out-Null
Copy-Item "<local_md_or_image_path>" "<ArtifactDir>\browser_sandbox\uploads\<filename>"
```

### Step 2: Open WeChat MP & Ensure Login

Delegate to the `browser` subagent (`Model: "flash"`):
1. Navigate to `https://mp.weixin.qq.com/`.
2. If the QR login page appears (`微信扫一扫，选择公众平台账号登录`), stop and report back so the user can scan it.
3. Once logged in, read `token=<TOKEN>` from the URL (`cgi-bin/home?...&token=<TOKEN>`).
4. **New article**: Click `文章` under `新的创作` (`.new-creation__menu .new-creation__menu-item`). **Note**: This opens a **new tab** — switch to the new editor tab. Alternatively, navigate directly to:
   `https://mp.weixin.qq.com/cgi-bin/appmsg?t=media/appmsg_edit_v2&action=edit&isNew=1&type=77&createType=0&token=<TOKEN>&lang=zh_CN`
5. **Existing draft**: Open `草稿箱` (`https://mp.weixin.qq.com/cgi-bin/appmsg?begin=0&count=10&type=77&action=list_card&token=<TOKEN>&lang=zh_CN`), locate the target draft card, and click its edit button (opens a new tab).

### Step 3: Import the Body First (文档导入), Then Stop — Do Not Type the Title Yet

For a **new article**, import the body **before** filling the title. Do not type or replace the title in this step. Do not treat HTML paste into `.rich_media_content .ProseMirror` as the default way to load a new article.

1. In the editor, click `li#js_import_file` (**文档导入**) to open the import dialog, then directly call `.setInputFiles('{真实文章标题}.md')` on the hidden `.import-file-dialog__uploader-upload input[type="file"]` (never click the visible upload button, which opens a blocking OS file dialog).
2. Wait until the modal closes, toast `已完成导入` appears, the imported body is visible in `.rich_media_content .ProseMirror`, and `正文字数` is non-zero. If the control cannot be found or rejects the `.md` file, stop and report; do not silently fall back to pasting HTML or typing the body.

For an **existing draft**, skip 文档导入 unless the user asked to replace the body by import. Edit in place only as requested.

### Step 4: Type the Title and Author with Real Keypresses

- **Title** (after the body has been imported): Focus `#js_title_main .title-editor__input .ProseMirror` (ProseMirror `contenteditable`, NOT `<input>`). Clear any existing value with real keypresses (for example Select All then Backspace). Type the real title with **`pressSequentially`**. **Do not** use `fill()`, `innerHTML`, `textContent`, or a one-shot insert/replace that skips keyboard events — those can leave the counter stuck at `0/64`.
- Immediately read `#js_title_main em.frm_counter`. It **must not** be `0/64`, and the count must be ≥ 1 and ≤ 64. If it is still `0/64`, do not continue to save; retype with `pressSequentially` or stop and report.
- **Author**: Fill `input#author` (max 8 chars).

### Step 5: Batch-Upload All Images to the Library (One Submit), Then Insert from the Library

Do **not** upload body images one-by-one via toolbar `本地上传`, and do **not** upload the cover in a second, separate library-upload pass. That causes extra dialogs.

**5a. One batch upload (illustrations + cover)**

1. Click inside `.rich_media_content .ProseMirror` first to unmask the top toolbar (`div.media_list_box_mask`), then open the image library once: `#js_editor_insertimage` (`图片`) → `li.js_img_from_local` (`从图片库选择`). This opens the `选择图片` modal (`.weui-desktop-dialog`).
2. Inside the modal, do **not** click the visible `上传文件` button (`a.webuploader-pick`); call **one** `.setInputFiles([...])` directly on the hidden `.js_upload_btn_container input[type="file"]` (`multiple=""` is verified supported) with **all** staged illustration images **and** the cover image at once.
3. Wait until every uploaded file shows a thumbnail in `#js_image_dialog_list_wrp` (no upload spinner remaining), then dismiss the modal with `取消` so no unintended bulk insertion happens into the body.
4. Do not click **发表**.

**5b. Insert illustrations from the library**

1. Click/place the caret at the desired paragraph inside `.rich_media_content .ProseMirror` (press Enter to create a clean line if needed).
2. Open `从图片库选择` again (`li.js_img_from_local`), select the already-uploaded image in `#js_image_dialog_list_wrp`, then click `下一步` / confirm. Repeat per illustration placement. Do **not** use `#js_editor_insertimage ul.js_img_dropdown_menu input[type="file"]` (`本地上传`) on this default path.
3. **Edit/replace an existing illustration**: Click the target `<img>` inside `.rich_media_content .ProseMirror` to bring up the inline image toolbar (replace, crop, align, caption, delete), or select the image and press `Backspace` / `Delete` then insert the replacement from the library at that exact spot.

**5c. Set the cover from the library (do not upload again)**

1. Scroll down to `#js_cover_area`.
2. Hover `.js_cover_btn_area` (`拖拽或选择封面`) to reveal the floating menu.
   - **Quirk** (已核): There is NO direct `本地上传` item in the cover menu.
   - Click `从图片库选择` → in `.weui-desktop-dialog` (`选择图片`), **select the cover already uploaded in 5a** (do not click `上传文件` again) → click `下一步` → verify the `2.35:1` full span AND explicitly switch to/check the `1:1 (转发卡片)` tab to ensure the square crop box is horizontally centered (`translate(-29%, 0%)` / midpoint) rather than drifted off-center → click `确认` / `完成`.
   - If the cover image is already in the article body and the user asked to use it: click `从正文选择` instead.

### Step 6: Type the Digest with Real Keypresses

- Focus `textarea#js_description`. Clear it with real keypresses if needed. Type the digest with **`pressSequentially`**. **Do not** use `fill()` or set `value` directly — that can leave the counter at `0/120`.
- Immediately read `#js_description_area em.frm_counter`. It **must not** be `0/120`, and the count must be ≥ 1 and ≤ 120. If it is still `0/120`, do not continue to save; retype with `pressSequentially` or stop and report.

### Step 7: Mark Creation Declaration (`创作来源`) & Originality (`原创`)

- **Creation Declaration (`创作来源`)**:
  1. Scroll to `#js_claim_source_area`.
  2. Click `.js_claim_source_desc` (avoid clicking `.js_tipsIcon` on the outer label, which only opens a tooltip).
  3. In the `创作来源` modal (`form.claim-source_dialog_panel .weui-desktop-radio-group`), click the label matching the requested option (exact strings in [references/mp-dom-reference.md](./references/mp-dom-reference.md)).
  4. Click the primary `确认` button (`.weui-desktop-dialog__ft button.weui-desktop-btn_primary`).
- **Originality (`原创`)** *(only when requested)*:
  1. Click `#js_original .js_original_apply`.
  2. Select `文字原创`, fill author, check `.original_agreement label.weui-desktop-form__check-label`, and click `确定`.

### Step 8: Validate & Save Draft

Before clicking save, verify in the live DOM. **Do not save** if either counter is still in the empty state:
1. Title counter (`#js_title_main em.frm_counter`) is **not** `0/64`, and the count is ≥ 1 and ≤ 64.
2. Digest counter (`#js_description_area em.frm_counter`) is **not** `0/120`, and the count is ≥ 1 and ≤ 120.
3. Body word count (`正文字数`) is non-zero and all inserted `<img>` tags have loaded (`complete && naturalWidth > 0`, no upload-progress spinner).
4. Cover preview is rendered in `#js_cover_area`.
5. `#js_claim_source_area .js_claim_source_desc` shows the selected declaration text (not `未添加`).
6. Click `#js_submit button` (`保存为草稿`) and wait for the save confirmation toast (`已保存` / `#auto_save_container` timestamp update). NEVER click **发表**.
7. Report the saved draft summary and screenshot path to the user.
