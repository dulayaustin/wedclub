module AttachmentDisplay
  def persisted_attachments(record, attachment_name)
    record.public_send(attachment_name).attachments.select do |attachment|
      attachment.persisted? && attachment.blob&.persisted?
    end
  end
end
