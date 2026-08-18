# frozen_string_literal: true

module SheetFramable
  extend ActiveSupport::Concern

  private

  def require_turbo_frame
    redirect_to sheet_frame_fallback_path unless turbo_frame_request?
  end

  def render_sheet_panel(frame_id:, content:)
    render Views::Shared::SheetPanel.new(frame_id: frame_id, content: content), layout: false
  end
end
