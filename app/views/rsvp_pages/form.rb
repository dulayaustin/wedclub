# frozen_string_literal: true

class Views::RsvpPages::Form < Views::Base
  def self.dom_id = "rsvp-page-form"

  def initialize(rsvp_page:)
    @rsvp_page = rsvp_page
  end

  def view_template
    div(id: self.class.dom_id, class: "space-y-4") do
      render_setting(:enabled)
      next unless @rsvp_page.enabled?

      render_setting(:closes_on)
      render_setting(:collects_contact_details)
      render_time_lead_settings
      render_setting(:slug)
    end
  end

  private

  def render_setting(attribute)
    render Views::RsvpPages::Setting.new(rsvp_page: @rsvp_page, attribute: attribute)
  end

  def render_time_lead_settings
    div(class: "space-y-3") do
      p(class: "text-sm font-medium") { "Time Shown to Guests" }
      Views::RsvpPages::Setting::TIME_LEAD_LABELS.each_key { |attribute| render_setting(attribute) }
      FormFieldHint { "Show guests an earlier start time so they arrive before it begins. The end time stays the same." }
    end
  end
end
