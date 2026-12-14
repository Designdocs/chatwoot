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

## Published image

- Branch `feature/message-edit-4.20.2`, based on `release-4.20.2` at
  `817c370b95` (the source of the production `release-4.20.2` image).
  Image source revision: `8072202e626385bc9229495299c097b2a9b43dd5`.
- Published `smusiczz/chatwoot:release-4.20.2-msgedit` on December 14, 2026
  as OCI index
  `sha256:f4077a1bfb8d6036a1cb2928ece78ed95aafa7818d4272591e8fea6c86cd4831`
  (linux/amd64 manifest
  `sha256:f6851382f6d9eb9efd4db9aff46c79963c06c862cbafaadb86251f24e339812f`,
  plus a BuildKit provenance attestation). `release-4.20.2` itself is
  unchanged.
- No database migration. To deploy, change both the `rails` and `sidekiq`
  images in the server's Compose file from `smusiczz/chatwoot:release-4.20.2`
  to `smusiczz/chatwoot:release-4.20.2-msgedit`, then pull and recreate only
  those services. Roll back by restoring the previous tag and recreating them.

## Verification after upgrades

1. As an administrator, edit an agent reply in a live chat widget conversation
   and confirm the widget shows the new text without reloading.
2. Edit an outgoing reply in the Gmail inbox and confirm the bubble shows the new
   text and the **Edited** label, and that no new email is sent.
3. Edit a private note.
4. Sign in as an agent and confirm the menu item is absent.
