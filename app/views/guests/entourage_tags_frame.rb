# frozen_string_literal: true

class Views::Guests::EntourageTagsFrame < Views::Base
  FRAME_CLASSES = { "desktop" => "block", "mobile" => "contents" }.freeze

  def initialize(guest:, placement:, content: nil)
    @guest = guest
    @placement = placement
    @content = content || Views::Guests::EntourageTagsDisplay.new(guest: guest, placement: placement)
  end

  def view_template
    turbo_frame_tag(Views::Guests::EntourageTagsForm.frame_id(@guest, @placement), class: FRAME_CLASSES.fetch(@placement)) do
      render @content
    end
  end
end
