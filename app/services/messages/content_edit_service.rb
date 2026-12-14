# Local customization: lets administrators correct the text of a message an agent already sent.
# The edit only changes Chatwoot's copy and is broadcast through the regular message.updated event;
# content already delivered to external channels (email, WhatsApp, etc.) is not changed.
class Messages::ContentEditService
  include ::EmailHelper

  STALE_TRANSLATION_KEYS = %w[translations translation_provider translation_failed source_language].freeze

  attr_reader :message, :content, :editor

  def initialize(message:, content:, editor:)
    @message = message
    @content = content
    @editor = editor
  end

  def editable?
    message.outgoing? &&
      message.text? &&
      message.sender_type == 'User' &&
      message.content.present? &&
      !message.failed? &&
      message.content_attributes['deleted'].blank? &&
      message.content_attributes['forwarded_message_id'].blank?
  end

  def perform
    return message if content == message.content

    message.update!(content: content, content_attributes: edited_content_attributes)
    message
  end

  private

  def edited_content_attributes
    attributes = message.content_attributes.except(*STALE_TRANSLATION_KEYS)
    attributes['original_content'] ||= message.content
    attributes['edited_at'] = Time.current.iso8601
    attributes['edited_by_id'] = editor.id
    # Outgoing email bubbles render the stored email HTML/text, so regenerate it from the edited content
    attributes['email'] = edited_email_attributes(attributes['email']) if attributes['email'].present?
    attributes
  end

  def edited_email_attributes(email_attributes)
    normalized_content = normalize_email_body(content)
    html = render_email_html(normalized_content)

    email_attributes.merge(
      'html_content' => (email_attributes['html_content'] || {}).merge('full' => html, 'reply' => html),
      'text_content' => (email_attributes['text_content'] || {}).merge('full' => normalized_content, 'reply' => normalized_content)
    )
  end
end
