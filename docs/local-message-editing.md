# Administrator message editing

Added on December 13, 2026. This is an intentional local customization and must
survive future upstream pulls, merges, and image rebuilds.

## Behavior

- Only account administrators see **Edit** in a message's context menu. The
  backend enforces the same rule with `check_admin_authorization?`, so agents get
  `401` from the API as well.
- Editable messages: outgoing, `text` content type, sent by a human agent
  (`sender_type == 'User'`), including private notes. Not editable: incoming
  messages, bot/Captain/automation messages, failed messages, deleted messages,
  forwarded emails (their custom email HTML would be lost), attachments-only
  messages, and other content types.
- Endpoint: `PATCH /api/v1/accounts/:account_id/conversations/:conversation_id/messages/:id/edit_content`
  with a non-blank string `content`. Saving the same text is a no-op.
- Saving updates `content` and these `content_attributes` keys:
  - `original_content`: the text before the first edit (kept across later edits),
  - `edited_at` (ISO 8601) and `edited_by_id`,
  - stale `translations`, `translation_provider`, `translation_failed`,
    and `source_language` are removed,
  - for outgoing email messages, `email.html_content` and `email.text_content`
    are regenerated from the new text, because the email bubble renders them.
- The dashboard shows an **Edited** label beside the message time, with the edit
  time as tooltip.
- The update goes through the regular `message.updated` event: the dashboard and
  the live chat widget refresh in real time, search reindexes, and webhooks,
  agent bots, and Slack/Dialogflow hooks receive `message_updated`.
- Edits never resend a message. Content already delivered through email,
  WhatsApp, Facebook, Instagram, Telegram, SMS, or Line does not change on the
  customer's side. The edit dialog says so.

## Files to preserve

| File                                                                               | Required local behavior                                          |
| ---------------------------------------------------------------------------------- | ---------------------------------------------------------------- |
| `app/services/messages/content_edit_service.rb`                                    | Eligibility rules and the content/attribute update.              |
| `app/controllers/api/v1/accounts/conversations/messages_controller.rb`             | `edit_content` action and its admin-only `before_action`.        |
| `app/views/api/v1/accounts/conversations/messages/edit_content.json.jbuilder`      | Response with the updated message.                               |
| `config/routes.rb`                                                                 | `patch :edit_content` in the conversation messages member block. |
| `app/javascript/dashboard/api/inbox/message.js`                                    | `editContent` API call.                                          |
| `app/javascript/dashboard/store/modules/conversations/actions.js`                  | `editMessageContent` action.                                     |
| `app/javascript/dashboard/modules/conversations/components/EditMessageDialog.vue`  | Edit dialog.                                                     |
| `app/javascript/dashboard/modules/conversations/components/MessageContextMenu.vue` | **Edit** menu item and dialog mount.                             |
| `app/javascript/dashboard/components-next/message/Message.vue`                     | `edit` option rule and context-menu payload fields.              |
| `app/javascript/dashboard/components-next/message/MessageMeta.vue`                 | **Edited** label.                                                |
| `app/javascript/dashboard/i18n/locale/{en,zh_CN}/conversation.json`                | `CONVERSATION.EDITED*` and `CONTEXT_MENU.EDIT*` strings.         |

Every local change in shared files is marked with a `Local customization`
comment, except JSON translations. Merge upstream changes into these files while
keeping the entries; do not restore whole files from upstream. If upstream ships
its own message editing, compare it with this feature before dropping either.

## Published release evidence

- Feature commit: `4e5252562f`. Image source revision (includes the Dockerfile
  apk fix): `f3698426a62864a841eba9a9be1c0af0857c51ce`.
- Published `smusiczz/chatwoot:release-4.19.0` on December 14, 2026 as OCI index
  `sha256:4a7d5912cb6fca8f216d310f65e2407f5f918a078905bc8afc096762651fb19f`
  (linux/amd64 manifest
  `sha256:2e5d29aba9c8d9397ef1a718a30687a5cbac0358530f75e13467ecb0a37dc871`,
  plus a BuildKit provenance attestation). It replaces
  `sha256:9eaea42481a7b59bc3412e8ebcc2048f408c77f410b81d3bf0ec8d77d0492820`.
- No database migration. Deploy by pulling the tag and recreating `rails` and
  `sidekiq` (see `docs/local-legal-pages.md`), then run the checks below.

## Verification after upgrades

1. As an administrator, edit an agent reply in a live chat widget conversation
   and confirm the widget shows the new text without reloading.
2. Edit an outgoing reply in the Gmail inbox and confirm the bubble shows the new
   text and the **Edited** label, and that no new email is sent.
3. Edit a private note.
4. Sign in as an agent and confirm the menu item is absent.
