# frozen_string_literal: true

class Views::Guests::NextPage < Views::Base
  def self.dom_id = "guests-next-page"

  def initialize(page:, query_params: {})
    @page = page
    @query_params = query_params
  end

  def view_template
    turbo_frame_tag(self.class.dom_id, src: src, loading: :lazy, class: "block") do
      div(class: "flex flex-col gap-2 py-4", role: "status", aria: { label: "Loading more guests" }) do
        3.times { Skeleton(class: "h-10 w-full", aria: { hidden: "true" }) }
      end
    end
  end

  private

  def src
    page_guests_path(@query_params.merge(page: { after: @page.cursor, last_group_id: @page.last_group_id }.compact, format: :turbo_stream))
  end
end
