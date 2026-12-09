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
    Sheet(id: "#{@frame_id}-sheet") do
      trigger.call

      SheetContent(id: "#{@frame_id}-sheet-content", side: @side, class: @content_class) do
        SheetHeader do
          SheetTitle { @title }
        end
        SheetMiddle do
          render Views::Shared::LazyDialogBody.new do
            turbo_frame_tag(@frame_id, src: @src) do
              div(class: "space-y-3") do
                Skeleton(class: "h-9 w-full")
                Skeleton(class: "h-9 w-2/3")
                Skeleton(class: "h-24 w-full")
              end
            end
          end
        end
      end
    end
  end
end
