# WeChat Official Account (`mp.weixin.qq.com`) DOM & Path Reference

Verified against the live WeChat Official Account backend. Use these exact URL patterns, selectors, and quirk notes when operating the editor via the `browser` subagent.

---

## 1. URL Patterns & Navigation

All authenticated pages require the session `token=<TOKEN>` query parameter.

| Page | URL Pattern |
| :--- | :--- |
| Login / Home | `https://mp.weixin.qq.com/` |
| Dashboard | `https://mp.weixin.qq.com/cgi-bin/home?t=home/index&lang=zh_CN&token=<TOKEN>` |
| Drafts Box (`草稿箱`) | `https://mp.weixin.qq.com/cgi-bin/appmsg?begin=0&count=10&type=77&action=list_card&token=<TOKEN>&lang=zh_CN` |
| New Article Editor | `https://mp.weixin.qq.com/cgi-bin/appmsg?t=media/appmsg_edit_v2&action=edit&isNew=1&type=77&createType=0&token=<TOKEN>&lang=zh_CN` |

### Entry Point Selectors & Quirks
- **Dashboard → New Article (`文章`)**: `.new-creation__menu .new-creation__menu-item` containing `.new-creation__menu-title` with text `文章`.
  - **Quirk**: Opens in a **new tab** (`popup` event). Switch to the newly opened tab.
- **Dashboard → All Drafts (`全部草稿`)**: `button.weui-desktop-btn.weui-desktop-btn_default` (text `全部草稿`). Opens a new tab.
- **Left Sidebar → `草稿箱`**:
  - **Responsive Quirk**: On narrower viewports (e.g., `< 1100px`), the left sidebar collapses behind `#m_open` (`.weui-desktop__unfold-menu-opr-new`). Click `#m_open` first, or expand viewport to `1440x900`.
  - Expand `内容管理`: `li.weui-desktop-menu_create > span[title="内容管理"].weui-desktop-menu__link`
  - `草稿箱` link: `a.weui-desktop-menu__link.menu_report[title="草稿箱"]`
- **Drafts List → `新的创作`**:
  - Button: `.weui-desktop-draft__toolbar .weui-desktop-operation-group_click button.weui-desktop-btn_primary`
  - Dropdown item `文章`: `.weui-desktop-dropdown-menu li.weui-desktop-dropdown__list-ele` with `.weui-desktop-dropdown__list-ele__text` = `文章`.

---

## 2. Title, Author & Body Editor

### Title (`标题`)
- Wrapper: `#js_title_main`
- Editable root: `#js_title_main .title-editor__input .ProseMirror` (`div.ProseMirror[contenteditable="true"][data-placeholder="请在这里输入标题"]`)
- Character counter: `#js_title_main em.frm_input_append.frm_counter` (`0/64`)
- **Quirk**: It is a **ProseMirror `contenteditable` div**, not an `<input>` or `<textarea>`.

### Author (`作者`)
- Wrapper: `#js_author_area`
- Input: `input#author` (`placeholder="请输入作者"`, `max-length="8"`)
- Autocomplete dropdown: `.js_author_list`

### Body Editor (`正文`)
- **Architecture**: Hybrid UEditor shell wrapping a **ProseMirror** instance inside a **mock iframe `<div>`** (NOT a real `<iframe>`):
  `#edui1_iframeholder > .editor-v-root > #ueditor_0.mock-iframe > .mock-iframe-document > .mock-iframe-body > .view.rich_media_content.autoTypeSetting24psection > div.ProseMirror[contenteditable="true"]`
- Recommended selector: `.rich_media_content .ProseMirror`
- Placeholder widget: `.editor_content_placeholder.ProseMirror-widget` (`从这里开始写正文`)
- **Rich-text insertion tip**: Dispatching a synthetic `ClipboardEvent('paste')` with `clipboardData` containing `text/html` and `text/plain` onto `.rich_media_content .ProseMirror` (after focusing it) lets ProseMirror parse headings, bold, lists, and inline styles cleanly without breaking editor state.

---

## 3. Article Illustrations (`正文插图`)

- **Toolbar button (`图片`)**: `li#js_editor_insertimage.tpl_item.tpl_item_dropdown.jsInsertIcon.img`
- **Dropdown menu**: `ul.tpl_dropdown_menu.js_img_dropdown_menu`
  1. `本地上传` — contains an inline file input directly:
     - Selector: `#js_editor_insertimage ul.js_img_dropdown_menu input[type="file"]`
     - Attributes: `name="file"`, `accept="image/gif,image/jpeg,image/jpg,image/png,image/svg,image/webp"`, `multiple="multiple"`
  2. `从图片库选择` — `li.tpl_dropdown_menu_item.js_img_from_local`
  3. `微信扫码上传` — `li.tpl_dropdown_menu_item.js_img_from_scan`
  4. `AI 配图` — `li.tpl_dropdown_menu_item.js_img_from_ai`

### Image Picker Modal (`选择图片`)
- Dialog: `.weui-desktop-dialog` (title `选择图片`)
- Categories: `.weui-desktop-img-category .weui-desktop-menu__link` (`最近使用`, `我的图片`, `未分组`)
- Local upload inside modal: `.js_upload_btn_container.webuploader-container` → `a.webuploader-pick` (`上传文件`) backed by hidden `<input type="file">` inside `#rt_rt_...`
- Image grid items: `#js_image_dialog_list_wrp .weui-desktop-img-picker__list .weui-desktop-img-picker__item`
- Footer: `下一步` (`.weui-desktop-dialog__ft button.weui-desktop-btn_primary`, disabled via `weui-desktop-btn_disabled` until selected) and `取消` (`button.weui-desktop-btn_default`)

---

## 4. Cover Image & Digest (`封面与摘要`)

### Cover (`封面`)
- Container: `#js_cover_area`
- Hover/drop target: `.js_cover_btn_area` (`拖拽或选择封面`)
- **Hover Menu Options** (note: 3 `ul.pop-opr__list` exist in DOM; match by accessible link name):
  1. `从正文选择`
  2. `从图片库选择` (opens the `选择图片` modal above; use `上传文件` inside it to upload a local cover image, select it, click `下一步`, confirm 2.35:1 & 1:1 crop)
  3. `微信扫码上传`
  4. `一键生成封面`
- **Quirk**: There is **no** direct `本地上传` item in the cover hover menu. Use `从图片库选择` → `上传文件`.

### Digest (`摘要`)
- Container: `#js_description_area`
- Textarea: `textarea#js_description` (`name="digest"`, `max-length="120"`)
- Counter: `#js_description_area em.frm_counter` (`0/120`)

---

## 5. Creation Declaration (`创作来源`) & Originality (`原创`)

### Creation Declaration (`创作来源`)
- Container: `#js_claim_source_area` (inside `#article_setting_area2`, alongside `留言`, `合集`, `原文链接`, `平台推荐`)
- Checkbox: `input.frm_checkbox.js_claim_source[type="checkbox"][name="claim_source"]`
- Click trigger: `.allow_click_opr.js_claim_source_desc` (default text `未添加`)
- **Quirk**: Do **not** click the outer `label.claim_source_label_wrapper` blindly — hitting `.js_tipsIcon` only opens a tooltip instead of the modal. Always click `.js_claim_source_desc`.
- **Modal** (`.weui-desktop-dialog`, title `创作来源`):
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

### Originality (`原创`)
- Container: `#js_original_box` → `#js_original`
- Click trigger: `.js_original_apply` (displays `未声明` in `.js_unset_original_title`)
- **Modal** (`.weui-desktop-dialog`, title `原创`, body `#js_original_edit_box`):
  - Declaration type: `label.weui-desktop-form__check-label > span.weui-desktop-form__check-content` (`文字原创`, `无需声明`)
  - Author: `input.frm_input.js_counter.js_author[placeholder="请输入作者"]`
  - Whitelist search: `input#js_article_whitelist_search`
  - Quick reprint (`快捷转载`): `label.weui-desktop-switch input.weui-desktop-switch__input[type="checkbox"]`
  - Agreement checkbox: `.original_agreement label.weui-desktop-form__check-label`
  - Footer: `确定` / `取消`

---

## 6. Bottom Action Bar (`底部操作栏`)

- Container: `#bottom_main.tool_area_wrp` → `#js_button_area`
- **保存为草稿**: `#js_submit button`
- **预览**: `#js_preview button`
- **发表** *(DO NOT CLICK without explicit user approval)*: `#js_send button.mass_send`
- Status indicators: `正文字数`, `#auto_save_container`, `#ai_layout_container`
