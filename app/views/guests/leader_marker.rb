# frozen_string_literal: true

class Views::Guests::LeaderMarker < Views::Base
  def self.dom_id(guest) = "guest-row-#{guest.id}-leader-marker"

  def initialize(guest:)
    @guest = guest
  end

  def view_template
    span(id: self.class.dom_id(@guest), class: "inline-flex align-middle empty:hidden") do
      next unless @guest.group_leader?

      Tooltip(class: "inline-flex") do
        TooltipTrigger do
          span(
            role: "img",
            aria: { label: "Group leader" },
            class: "ml-1 inline-flex size-5 shrink-0 items-center justify-center text-amber-500"
          ) { heroicon "user-circle", variant: :outline, options: { class: "size-3.5" } }
        end
        TooltipContent { "Leader of #{@guest.guest_group.name}" }
      end
    end
  end
end
