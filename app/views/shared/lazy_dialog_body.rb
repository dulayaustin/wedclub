# frozen_string_literal: true

class Views::Shared::LazyDialogBody < Views::Base
  def view_template(&content)
    div(class: "contents", data: { controller: "lazy-dialog-frame" }) do
      template(data: { lazy_dialog_frame_target: "template" }, &content)
      div(class: "contents", data: { lazy_dialog_frame_target: "outlet" })
    end
  end
end
