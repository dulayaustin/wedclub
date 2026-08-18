# frozen_string_literal: true

class Views::Shared::SheetPanel < Views::Base
  def initialize(frame_id:, content:)
    @frame_id = frame_id
    @content  = content
  end

  def view_template
    turbo_frame_tag(@frame_id) do
      render @content
    end
  end
end
