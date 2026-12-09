# frozen_string_literal: true

class Views::Shared::DialogFrame < Views::Base
  def initialize(frame_id:, src:, title:, description: nil, size: :sm)
    @frame_id    = frame_id
    @src         = src
    @title       = title
    @description = description
    @size        = size
  end

  def view_template(&trigger)
    Dialog(id: "#{@frame_id}-dialog") do
      trigger.call

      DialogContent(id: "#{@frame_id}-dialog-content", size: @size) do
        DialogHeader do
          DialogTitle { @title }
          DialogDescription { @description } if @description
        end
        DialogMiddle do
          render Views::Shared::LazyDialogBody.new do
            turbo_frame_tag(@frame_id, src: @src) do
              div(class: "space-y-3") do
                Skeleton(class: "h-6 w-24")
                Skeleton(class: "h-9 w-full")
              end
            end
          end
        end
      end
    end
  end
end
