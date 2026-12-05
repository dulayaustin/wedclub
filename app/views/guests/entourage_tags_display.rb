# frozen_string_literal: true

class Views::Guests::EntourageTagsDisplay < Views::Base
  def initialize(guest:, placement:)
    @guest = guest
    @placement = placement
  end

  def view_template
    div(class: "flex flex-wrap items-center gap-1") do
      @guest.entourage_tags.sort_by(&:id).each do |entourage_tag|
        render Views::Shared::EntourageTagBadge.new(entourage_tag: entourage_tag)
      end
      edit_link unless limited_access?
    end
  end

  private

  def edit_link
    Tooltip do
      TooltipTrigger do
        a(
          href:  edit_guest_entourage_tags_path(@guest, placement: @placement),
          class: "inline-flex size-6 items-center justify-center rounded-md text-muted-foreground hover:bg-accent hover:text-foreground",
          aria:  { label: "Manage tags" }
        ) { heroicon "tag", variant: :outline, options: { class: "size-4" } }
      end
      TooltipContent { "Manage tags" }
    end
  end
end
