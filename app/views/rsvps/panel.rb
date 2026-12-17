# frozen_string_literal: true

class Views::Rsvps::Panel < Views::Base
  def self.dom_id = "rsvp-panel"

  def initialize(content:)
    @content = content
  end

  def view_template
    turbo_frame_tag(self.class.dom_id) { render @content }
  end
end
