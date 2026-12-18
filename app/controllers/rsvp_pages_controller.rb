# frozen_string_literal: true

class RsvpPagesController < ApplicationController
  TIME_LEAD_ATTRIBUTES = %i[ceremony_time_lead_minutes reception_time_lead_minutes].freeze

  before_action :require_account
  before_action :require_event
  before_action :require_full_access
  before_action :set_rsvp_page

  def show
    render show_view(@rsvp_page)
  end

  def update
    if save_rsvp_page
      respond_with_updated(@rsvp_page, attribute: submitted_attribute)
    else
      respond_with_form_error(@rsvp_page, attribute: submitted_attribute, alert: "Could not update RSVP settings.")
    end
  end

  private

  def set_rsvp_page
    @rsvp_page = current_event.rsvp_page || current_event.build_rsvp_page
  end

  def save_rsvp_page
    @rsvp_page.update(rsvp_page_params)
  rescue ActiveRecord::RecordNotUnique
    saved_by_another_request = current_event.reload_rsvp_page
    raise if @rsvp_page.persisted? || saved_by_another_request.nil?

    @rsvp_page = saved_by_another_request
    @rsvp_page.update(rsvp_page_params)
  end

  def respond_with_updated(rsvp_page, attribute:)
    notice = "RSVP settings updated."

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          settings_stream(rsvp_page, attribute),
          replace_view(Views::RsvpPages::ShareCard.dom_id, share_card_view(rsvp_page)),
          toast_stream(notice)
        ]
      end
      format.html { redirect_to rsvp_page_path, notice: notice }
    end
  end

  def respond_with_form_error(rsvp_page, attribute:, alert:)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          settings_stream(rsvp_page, attribute),
          toast_stream(alert, variant: :error)
        ], status: :unprocessable_content
      end
      format.html do
        flash.now[:alert] = alert
        render show_view(rsvp_page), status: :unprocessable_content
      end
    end
  end

  def settings_stream(rsvp_page, attribute)
    if attribute.nil? || attribute == :enabled || (rsvp_page.errors.attribute_names - [ attribute ]).any?
      replace_view(Views::RsvpPages::Form.dom_id, form_view(rsvp_page))
    else
      replace_view(Views::RsvpPages::Setting.dom_id(attribute), Views::RsvpPages::Setting.new(rsvp_page: rsvp_page, attribute: attribute))
    end
  end

  def show_view(rsvp_page)
    Views::RsvpPages::Show.new(form: form_view(rsvp_page), share_card: share_card_view(rsvp_page))
  end

  def form_view(rsvp_page)
    Views::RsvpPages::Form.new(rsvp_page: rsvp_page)
  end

  def share_card_view(rsvp_page)
    Views::RsvpPages::ShareCard.new(rsvp_page: rsvp_page, base_url: canonical_base_url)
  end

  def submitted_attribute
    submitted = setting_params.keys.map(&:to_sym)
    submitted.first if submitted.one?
  end

  def setting_params
    params.expect(rsvp_page: [ :enabled, :closes_on, :collects_contact_details, :slug, *TIME_LEAD_ATTRIBUTES ])
  end

  def rsvp_page_params
    setting_params.tap do |permitted|
      TIME_LEAD_ATTRIBUTES.each { |attribute| permitted.delete(attribute) if permitted[attribute].blank? }
    end
  end
end
