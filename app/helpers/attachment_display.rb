module AttachmentDisplay
  # Attachments that are safe to render. A record whose save was rolled back can
  # still hold pending, unsaved attachments in memory; those have no signed id,
  # so linking to them (`rails_blob_path`) raises.
  def persisted_attachments(record, attachment_name)
    record.public_send(attachment_name).attachments.select do |attachment|
      attachment.persisted? && attachment.blob&.persisted?
    end
  end
end
