# WeChat Official Account (`mp.weixin.qq.com`) DOM & Path Reference

Existing selectors below that are marked **已核** were verified against the live WeChat Official Account backend. Use those exact URL patterns, selectors, and quirk notes when operating the editor via the `browser` subagent.

Items marked **待核** were added for the required workflow (文档导入, batch library upload confirm, counter-gated typing) but have **not** been re-verified on a live logged-in backend in this revision. **Do not invent or assume a 待核 selector.** If the live control cannot be identified, stop and report.

---

## 1. URL Patterns & Navigation

All authenticated pages require the session `token=<TOKEN>` query parameter.

| Page | URL Pattern | Status |
| :--- | :--- | :--- |
| Login / Home | `https://mp.weixin.qq.com/` | 已核 |
| Dashboard | `https://mp.weixin.qq.com/cgi-bin/home?t=home/index&lang=zh_CN&token=<TOKEN>` | 已核 |
| Drafts Box (`草稿箱`) | `https://mp.weixin.qq.com/cgi-bin/appmsg?begin=0&count=10&type=77&action=list_card&token=<TOKEN>&lang=zh_CN` | 已核 |
| New Article Editor | `https://mp.weixin.qq.com/cgi-bin/appmsg?t=media/appmsg_edit_v2&action=edit&isNew=1&type=77&createType=0&token=<TOKEN>&lang=zh_CN` | 已核 |

### Entry Point Selectors & Quirks
- **Dashboard → New Article (`文章`)** (已核): `.new-creation__menu .new-creation__menu-item` containing `.new-creation__menu-title` with text `文章`.
  - **Quirk**: Opens in a **new tab** (`popup` event). Switch to the newly opened tab.
- **Dashboard → All Drafts (`全部草稿`)** (已核): `button.weui-desktop-btn.weui-desktop-btn_default` (text `全部草稿`). Opens a new tab.
- **Left Sidebar → `草稿箱`**:
  - **Responsive Quirk** (已核): On narrower viewports (e.g., `< 1100px`), the left sidebar collapses behind `#m_open` (`.weui-desktop__unfold-menu-opr-new`). Click `#m_open` first, or expand viewport to `1440x900`.
  - Expand `内容管理` (已核): `li.weui-desktop-menu_create > span[title="内容管理"].weui-desktop-menu__link`
  - `草稿箱` link (已核): `a.weui-desktop-menu__link.menu_report[title="草稿箱"]`
- **Drafts List → `新的创作`**:
  - Button (已核): `.weui-desktop-draft__toolbar .weui-desktop-operation-group_click button.weui-desktop-btn_primary`
  - Dropdown item `文章` (已核): `.weui-desktop-dropdown-menu li.weui-desktop-dropdown__list-ele` with `.weui-desktop-dropdown__list-ele__text` = `文章`.

---

## 2. Title, Author, Body Editor & Document Import

### Title (`标题`)
- Wrapper (已核): `#js_title_main`
- Editable root (已核): `#js_title_main .title-editor__input .ProseMirror` (`div.ProseMirror[contenteditable="true"][data-placeholder="请在这里输入标题"]`)
- Character counter (已核): `#js_title_main em.frm_input_append.frm_counter` (empty state `0/64`; `#js_title_main em.frm_counter` also matches)
- **Quirk** (已核): It is a **ProseMirror `contenteditable` div**, not an `<input>` or `<textarea>`.
- **Required input method**: After the body has been imported, type the title with **`pressSequentially`** (real keypresses). Do **not** use `fill()`, `innerHTML`, `textContent`, or a one-shot insert/replace. Before save, the visible counter text **must not** be `0/64` (count ≥ 1 and ≤ 64).

### Author (`作者`)
- Wrapper (已核): `#js_author_area`
- Input (已核): `input#author` (`placeholder="请输入作者"`, `max-length="8"`)
- Autocomplete dropdown (已核): `.js_author_list`

### Body Editor (`正文`)
- **Architecture** (已核): Hybrid UEditor shell wrapping a **ProseMirror** instance inside a **mock iframe `<div>`** (NOT a real `<iframe>`):
  `#edui1_iframeholder > .editor-v-root > #ueditor_0.mock-iframe > .mock-iframe-document > .mock-iframe-body > .view.rich_media_content.autoTypeSetting24psection > div.ProseMirror[contenteditable="true"]`
- Recommended selector (已核): `.rich_media_content .ProseMirror`
- Placeholder widget (已核): `.editor_content_placeholder.ProseMirror-widget` (`从这里开始写正文`)
- For a **new article**, do not use HTML paste as the default way to load the body. Use **文档导入** first (next subsection). The paste tip below is only for in-place edits that the user explicitly asked for:
  - **Rich-text insertion tip** (已核): Dispatching a synthetic `ClipboardEvent('paste')` with `clipboardData` containing `text/html` and `text/plain` onto `.rich_media_content .ProseMirror` (after focusing it) lets ProseMirror parse headings, bold, lists, and inline styles cleanly without breaking editor state.

### Document Import (`文档导入`) — 已核

Required order for a new article: **import the body first, then type the title**. The import file must be a `.md` whose filename is the **real article title**, never a placeholder such as `article.md`.

| Item | Status | Verified Selector / Behavior |
| :--- | :--- | :--- |
| Toolbar entry labeled `文档导入` | 已核 | `li#js_import_file.media_extra_item.import_file` inside `#js_media_extra_list` (requires full-width viewport e.g. `1440x900` and completed page load) |
| Modal & file input | 已核 | Opens `.weui-desktop-dialog__wrp` containing `.import-file-dialog__uploader-upload` and `input[type="file"]` (`accept=""`, UI label: `支持doc、docx和markdown格式`) |
| Completion signal | 已核 | Calling `setInputFiles` imports immediately, closes the modal, shows toast `已完成导入`, populates `.rich_media_content .ProseMirror`, and updates `正文字数` |

If 文档导入 cannot be found or rejects the `.md` file, **stop and report**. Do not silently paste the body or type the title first.

---

## 3. Article Illustrations (`正文插图`) & Batch Library Upload

- **Toolbar button (`图片`)** (已核): `li#js_editor_insertimage.tpl_item.tpl_item_dropdown.jsInsertIcon.img`
- **Dropdown menu** (已核): `ul.tpl_dropdown_menu.js_img_dropdown_menu`
  1. `本地上传` — contains an inline file input directly (已核):
     - Selector: `#js_editor_insertimage ul.js_img_dropdown_menu input[type="file"]`
     - Attributes: `name="file"`, `accept="image/gif,image/jpeg,image/jpg,image/png,image/svg,image/webp"`, `multiple="multiple"`
     - **Do not use this on the default path.** It uploads into the body one dialog at a time and is the old, rejected flow.
  2. `从图片库选择` (已核): `li.tpl_dropdown_menu_item.js_img_from_local`
  3. `微信扫码上传` (已核): `li.tpl_dropdown_menu_item.js_img_from_scan`
  4. `AI 配图` (已核): `li.tpl_dropdown_menu_item.js_img_from_ai`

### Image Picker Modal (`选择图片`)
- Dialog (已核): `.weui-desktop-dialog` (title `选择图片`)
- Categories (已核): `.weui-desktop-img-category .weui-desktop-menu__link` (`最近使用`, `我的图片`, `未分组`)
- Local upload inside modal (已核): `.js_upload_btn_container.webuploader-container` → `a.webuploader-pick` (`上传文件`) backed by hidden `<input type="file">` inside `#rt_rt_...`
- Image grid items (已核): `#js_image_dialog_list_wrp .weui-desktop-img-picker__list .weui-desktop-img-picker__item`
- Footer (已核): `下一步` (`.weui-desktop-dialog__ft button.weui-desktop-btn_primary`, disabled via `weui-desktop-btn_disabled` until selected) and `取消` (`button.weui-desktop-btn_default`)

### Required batch-upload then insert (default path) — 已核

- **CRITICAL — Never click visible upload buttons (Windows OS dialog hang)** (已核): Clicking visible upload triggers (`本地上传`, `上传文件` / `a.webuploader-pick`, or `.import-file-dialog__uploader-upload`) opens a native Windows Open File dialog that blocks the built-in AUIT webview IPC bridge until manually cancelled. **Always** call `.setInputFiles(...)` directly on the hidden `<input type="file">` element (`.import-file-dialog__uploader-upload input[type="file"]` or `.js_upload_btn_container input[type="file"]`) without clicking the upload button.
- **Toolbar unmasking quirk** (已核): The top media toolbar is occluded by `div.media_list_box_mask.js_media_list_box_mask` until a paragraph inside `.rich_media_content .ProseMirror` is clicked/focused.
- **Video modal quirk (`#js_editor_insertvideo`, `选择视频`)** (已核): Opening `视频` shows two tabs (`素材库` with a `本地上传` button that has **zero hidden `<input type="file">`** in the DOM, and `视频链接`). Do **not** click `本地上传` in `选择视频` inside the built-in webview (it triggers a blocking OS dialog / external video upload flow); keep the video anchor caption in place and hand the verified local MP4 path(s) to the user for manual insertion or pre-upload to `素材库`.
1. **Upload once**: Open `从图片库选择`, then use `.js_upload_btn_container input[type="file"]` (`multiple=""` IS supported, 已核) to attach **all illustrations and the cover** in a single `setInputFiles` / `fileChooser.setFiles` call. Confirm that chooser only **once** (one Submit / 打开). All files upload simultaneously and are auto-selected (`已选择 N / 100 项`) with standard footer buttons (`确定` / `取消`, no extra confirm modal). Wait until every file has a thumbnail in `#js_image_dialog_list_wrp`, then dismiss with `取消` so no unintended bulk insertion occurs.
2. **Insert from the library**: Re-open `从图片库选择` at each body position, select an already-uploaded image, click `确定` / `下一步`. Set the cover the same way from `#js_cover_area` (see §4), without calling `上传文件` again.

---

## 4. Cover Image & Digest (`封面与摘要`)

### Cover (`封面`)
- Container (已核): `#js_cover_area`
- Hover/drop target (已核): `.js_cover_btn_area` (`拖拽或选择封面`)
- **Hover Menu Options** (已核; note: 3 `ul.pop-opr__list` exist in DOM; match by accessible link name):
  1. `从正文选择`
  2. `从图片库选择` (opens the `选择图片` modal above)
  3. `微信扫码上传`
  4. `一键生成封面`
- **Quirk** (已核): There is **no** direct `本地上传` item in the cover hover menu.
- **Required cover path**: After the batch upload in §3, click `从图片库选择`, **select the already-uploaded cover** (do not use `上传文件` again), click `下一步`, confirm 2.35:1 & 1:1 crop. `从正文选择` only when the user asked to use a body image as the cover.

### Digest (`摘要`)
- Container (已核): `#js_description_area`
- Textarea (已核): `textarea#js_description` (`name="digest"`, `max-length="120"`)
- Counter (已核): `#js_description_area em.frm_counter` (empty state `0/120`)
- **Required input method**: Type the digest with **`pressSequentially`**. Do **not** use `fill()` or set `value` directly. Before save, the visible counter text **must not** be `0/120` (count ≥ 1 and ≤ 120).

---

## 5. Creation Declaration (`创作来源`) & Originality (`原创`)

### Creation Declaration (`创作来源`)
- Container (已核): `#js_claim_source_area` (inside `#article_setting_area2`, alongside `留言`, `合集`, `原文链接`, `平台推荐`)
- Checkbox (已核): `input.frm_checkbox.js_claim_source[type="checkbox"][name="claim_source"]`
- Click trigger (已核): `.allow_click_opr.js_claim_source_desc` (default text `未添加`)
- **Quirk** (已核): Do **not** click the outer `label.claim_source_label_wrapper` blindly — hitting `.js_tipsIcon` only opens a tooltip instead of the modal. Always click `.js_claim_source_desc`.
- **Modal** (`.weui-desktop-dialog`, title `创作来源`) (已核):
  - Radio group: `form.claim-source_dialog_panel .weui-desktop-radio-group`
  - Exact option labels (`label.weui-desktop-form__check-label > span.weui-desktop-form__check-content`):
    1. `内容由AI生成`
    2. `素材来源官方媒体/网络新闻`
    3. `内容剧情演绎，仅供娱乐`
    4. `个人观点，仅供参考`
    5. `健康医疗分享，仅供参考`
    6. `投资观点，仅供参考`
    7. `无需声明`
  - Confirm button: `.weui-desktop-dialog__ft button.weui-desktop-btn_primary` (`确认`, starts with `weui-desktop-btn_disabled` until a radio option is selected)
  - Cancel button: `.weui-desktop-dialog__ft button.weui-desktop-btn_default` (`取消`)

### Originality (`原创`) & Reward (`赞赏`)
- Container (已核): `#js_original_box` → `#js_original`
- Click trigger (已核): `.js_original_apply` (displays `未声明` in `.js_unset_original_title`)
- **Modal** (`.weui-desktop-dialog`, title `原创`, body `#js_original_edit_box`) (已核):
  - Declaration type: `label.weui-desktop-form__check-label > span.weui-desktop-form__check-content` (`文字原创`, `无需声明`)
  - Author: `input.frm_input.js_counter.js_author[placeholder="请输入作者"]`
  - Whitelist search: `input#js_article_whitelist_search`
  - Quick reprint (`快捷转载`): `label.weui-desktop-switch input.weui-desktop-switch__input[type="checkbox"]`
  - Agreement checkbox: `.original_agreement label.weui-desktop-form__check-label`
  - Footer: `确定` / `取消`
- **Reward (`赞赏`)** (已核; unlocked inside `#js_original_box` after `原创` is declared):
  - Row container: `#js_reward_setting_area` (`.appmsg-editor__setting-group.reward__setting-group.js_reward_open_cell.share-page-type-0`)
  - Clicking `#js_reward_setting_area` opens the `赞赏` modal (`赞赏类型`: `赞赏作者`, `赞赏账户`, agreement checkbox `我已阅读并同意《微信公众平台赞赏功能使用协议》`, confirm button `确定`). After confirming, `#js_reward_setting_area` displays `赞赏 · 账户: <账户名>`.

---

## 6. Bottom Action Bar (`底部操作栏`)

- Container (已核): `#bottom_main.tool_area_wrp` → `#js_button_area`
- **保存为草稿** (已核): `#js_submit button`
- **预览** (已核): `#js_preview button`
- **发表** *(DO NOT CLICK without explicit user approval)* (已核): `#js_send button.mass_send`
- Status indicators (已核): `正文字数`, `#auto_save_container`, `#ai_layout_container`

### Save-time counter gates

Do **not** click **保存为草稿** until both are true:
- `#js_title_main em.frm_counter` is **not** `0/64` (已核 selector; empty-state text 已核)
- `#js_description_area em.frm_counter` is **not** `0/120` (已核 selector; empty-state text 已核)

Never click **发表** unless the user explicitly asked to publish after reviewing the draft.
