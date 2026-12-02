class ContactInquiryMailer < ApplicationMailer
  INBOX = ENV.fetch("CONTACT_INBOX", "support@wedclub.ph")

  def received
    @contact_inquiry = params[:contact_inquiry]

    mail(
      to: INBOX,
      reply_to: @contact_inquiry.email,
      subject: "New contact inquiry from #{@contact_inquiry.name} (#{@contact_inquiry.inquirer_type_label})"
    )
  end
end
