# 项目上下文交接（Kaffa Reels / Flutter）

> 用途：换账号或新开对话时，让接手的人/助手先读这份文件，再继续工作。
> 最后更新：2026-12-11，分支 `recharge-new`；GitLab 已同步到 `main/04_Code/03_APP`（提交 `74ebb17`）。

## 1. 项目与远程

- 项目：阿拉伯语短剧 App，Flutter，Firebase（Auth + 后端校验），K 币/VIP 支付、短剧播放器、游戏中心。
- 远程：
  - Gitee（origin）：`https://gitee.com/meizhenglin/qt-flutter.git`
  - GitHub（github）：`https://github.com/meizhenglin/kaffa-reels.git`（该远程配了两个 pushurl，第二个也是 Gitee，推送一次会同时推两个；并发推同分支会被 Gitee 以 "incorrect old value" 拒绝，核对两端一致即可）
  - GitLab（gitlab）：`https://git.qahwatv.com/qahwatv/qahwatv.git`（monorepo，App 代码在 `main/04_Code/03_APP/`）
- 当前 HEAD：`938695b`；Gitee/GitHub 的 `recharge-new` 与之相同；GitLab `main` 为同步提交 `74ebb17`（内容对应 `938695b`）。
- **GitLab 推送注意事项**：
  - 全局代理 `http.proxy = http://127.0.0.1:7890` 对内网站点会断，推送/查询必须绕过：`git -c http.proxy= -c https.proxy= ...`
  - 不要用 `git push gitlab <分支>`：它会在 monorepo 根目录新建同名分支（历史教训：曾误建 `recharge-new`，已删除）。
  - 正确同步方式：克隆 monorepo 到临时目录 → 用 `git archive HEAD` 把本仓库文件覆盖到 `04_Code/03_APP/`（保留 GitLab 独有文件）→ 提交 → 推 `origin main`。旧的误建分支 `recharge-new` 已删除，只剩 `main`。

## 2. 近期已完成（可按提交追溯）

| 提交 | 内容 |
|---|---|
| `a770d09` | Web 端 Google 登录接入（`google_sign_in_web`/GIS One Tap）+ Web 构建适配：`index.html` 补 Web OAuth Client ID meta；Web 不传 `serverClientId`（插件断言）；`dart:io` 平台判断改条件导入 `RuntimeOS`。10 文件 +326/-77。 |
| `3886a0d` | 阿拉伯语本地化全面补齐：补 71 个缺失 key、修 3 处机翻、清 16 个重复 key；约 135 处硬编码英文接入 `AppLocalizations`；数据层错误提示按 locale 本地化（新增 `lib/l10n/l10n_for_locale.dart`）；海支付上报复用全局 `DioClient` 单例。45 文件 +1447/-425。 |
| `d09a536` / `84ea18c` / `938695b` | 软著申请材料入库、移出仓库、加入 `.gitignore` 防误提交。 |

## 3. 关键技术决策与坑

- **Web Google 登录**：
  - Client ID 必须写在 `web/index.html` 的 `<meta name="google-signin-client_id">`，值来自 `android/app/google-services.json` 中 `client_type=3` 的 Web OAuth client。
  - Web 上 `serverClientId` 必须传 null，否则 `google_sign_in_web` 的 `initWithParams` 断言。
  - Google Cloud Console 的「已获授权的 JavaScript 来源」必须包含 `http://localhost` 与线上域名，否则 `origin_mismatch`（代码侧无法解决）。
  - 热重启出现 `Future already completed` 是 GIS 脚本重复注入的噪音，冷启动/release 不会出现。
  - `popup.ts` 的 COOP 警告来自 Flutter dev server 默认头，不影响登录，release 部署后消失。
  - One Tap 在无痕模式/禁用第三方 Cookie 时可能不弹出，返回 null 按取消处理。
- **本地化**：
  - UI 层用 `AppLocalizations.of(context)`；无 `BuildContext` 的 Provider/Service 用 `l10nForLocale(ref.read(localeProvider))`。
  - Web 原生退出弹窗无 context，文案由调用方通过 `titleText/messageText/stayText/exitText` 传入，stub/web 两侧签名必须同步。
  - 改完文案后必须跑 `flutter gen-l10n`，生成文件勿手改。
  - 有意保留不翻译：`EP.`、Google/Apple/Facebook/TikTok/VIP 等品牌专名、异常 `toString()`、debug 模拟广告文案。
- **支付**：海支付上报统一用 `ref.read(dioClientProvider)`，不要再 `DioClient()`。

## 4. 验证与工作区状态

- 验证命令：`flutter analyze --no-fatal-infos`（0 error，327 条存量 warning/info）、`flutter build web --release`（通过）。
- 未跟踪文件：`_screens/`（待确认是否临时截图）；`_iap_商品列表.md`（笔记，未提交）。
- 分析里 327 条 issue 是历史存量，不是本次引入。

## 5. 待办 / 下一步

### P0 · 功能补齐（接口或 SDK 已备好，小工作量）
1. 优惠券入口：`queryCoupon`（`api_service.dart:721`）零调用，接到充值/会员页做查券与抵扣。
2. 「我的点赞」列表：`getUserVideoLike`（`api_service.dart:638`）零调用，个人中心加 Tab。
3. 分享渠道扩展 + 剧集深链：底层 `share_service.dart:75-99` 支持 10 个平台，UI 只有 2 个；分享 URL 带 `videoId`。
4. 搜索历史云端化：`getSearchHistory`/`deleteSearchHistory`（`api_service.dart:454-462`）零调用。
5. VIP 免广告权益兑现：`Feature.adFree`（`membership_provider.dart:972`）定义后无消费点。

### P1 · 中等功能
6. 通知中心：铃铛入口指向的 `ChatPage:64-68` 永远空状态，补列表/未读/深链。
7. 邀请码/邀请返利：后端已透传 `invitedCode`，前端无入口。
8. 任务中心：游戏签到积分只存本地，接服务端并与 K 币打通。

### P2 · 工程债
9. 删除未使用依赖：`cupertino_icons`、`retrofit`、`json_annotation`、`image_picker`、`share_plus`、`path_provider`。
10. `banner_carousel` 的 controller 补 `dispose()`；长 `ListView` 加 `itemExtent`/`prototypeItem`。
11. 拆分超大文件：`short_video_page.dart` 2403 行、`watch_short_video_item_web.dart` 1596 行、`unlock_bottom_sheet.dart` 1583 行、`payment_service.dart` 1500 行。
12. 本地化守卫测试：校验 en/ar key 一致 + 扫描新增硬编码英文 UI 文案。
13. CI 门禁：`flutter analyze` 无 error + Web release 构建通过。

### P3
14. changelog、版本号（当前 2052）、release 预构建与灰度计划。

## 6. 新账号怎么继续

1. 克隆/打开本项目，先读本文件。
2. 把本文件内容（或相关章节）贴给新账号的对话，让它获得同样上下文。
3. 所有代码改动仍按仓库提交/推送流程走；本文件如需长期保留可提交到仓库，若含敏感信息则加入 `.gitignore`。
