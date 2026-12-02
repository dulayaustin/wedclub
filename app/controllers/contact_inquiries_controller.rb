# frozen_string_literal: true

class ContactInquiriesController < ApplicationController
  include PublicSurface

  RATE_LIMITED_ALERT = "Too many messages sent. Please try again in a few minutes."

  skip_before_action :authenticate_user!
  rate_limit to: 10, within: 10.minutes, only: :create, with: -> { respond_with_rate_limited }

  def new
    set_contact_page_meta
    render Views::ContactInquiries::New.new(contact_inquiry: prefilled_contact_inquiry)
  end

  def create
    result = ContactInquiries::Create.new(params: contact_inquiry_params).call

    if result.success?
      respond_with_created(result.contact_inquiry)
    else
      respond_with_form_error(result.contact_inquiry, alert: "Could not send your message.")
    end
  end

  private

  def respond_with_created(contact_inquiry)
    notice = "Thanks for reaching out! We'll get back to you soon."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::ContactInquiries::Form.dom_id, Views::ContactInquiries::Sent.new),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to contact_path, notice: notice }
    end
  end

  def respond_with_form_error(contact_inquiry, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          replace_view(Views::ContactInquiries::Form.dom_id, Views::ContactInquiries::Form.new(contact_inquiry: contact_inquiry)),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html do
        set_contact_page_meta
        flash.now[:alert] = alert
        render Views::ContactInquiries::New.new(contact_inquiry: contact_inquiry), status: :unprocessable_content
      end
    end
  end

  def respond_with_rate_limited
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: toast_stream(RATE_LIMITED_ALERT, variant: :error), status: :too_many_requests
      end
      format.html do
        set_contact_page_meta
        flash.now[:alert] = RATE_LIMITED_ALERT
        render Views::ContactInquiries::New.new(contact_inquiry: ContactInquiry.new(contact_inquiry_params)), status: :too_many_requests
      end
    end
  end

  def set_contact_page_meta
    set_page_meta(
      title: Views::ContactInquiries::New::TITLE,
      description: Views::ContactInquiries::New::DESCRIPTION,
      path: contact_path
    )
  end

  def prefilled_contact_inquiry
    ContactInquiry.new(
      inquirer_type: :couple,
      name: current_user&.full_name,
      email: current_user&.email,
      phone: current_user&.phone
    )
  end

  def contact_inquiry_params
    params.expect(contact_inquiry: [ :inquirer_type, :name, :email, :phone, :company_name, :message, :referral_code, attachments: [] ])
  end
end
