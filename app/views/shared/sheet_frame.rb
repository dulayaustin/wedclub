# frozen_string_literal: true

class Views::Shared::SheetFrame < Views::Base
  def initialize(frame_id:, src:, title:, side: :right, content_class: "sm:max-w-lg")
    @frame_id      = frame_id
    @src           = src
    @title         = title
    @side          = side
    @content_class = content_class
  end

  def view_template(&trigger)
    Sheet do
      trigger.call

      SheetContent(side: @side, class: @content_class) do
        SheetHeader do
          SheetTitle { @title }
        end
        SheetMiddle(data: { controller: "lazy-dialog-frame" }) do
          template(data: { lazy_dialog_frame_target: "template" }) do
            turbo_frame_tag(@frame_id, src: @src) do
              div(class: "space-y-3") do
                Skeleton(class: "h-9 w-full")
                Skeleton(class: "h-9 w-2/3")
                Skeleton(class: "h-24 w-full")
              end
            end
          end
          div(data: { lazy_dialog_frame_target: "outlet" })
        end
      end
    end
  end
end
