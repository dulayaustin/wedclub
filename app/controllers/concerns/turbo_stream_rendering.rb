module TurboStreamRendering
  extend ActiveSupport::Concern

  private

  def replace_view(dom_id, view, method: nil)
    turbo_stream.replace(dom_id, render_to_string(view, layout: false), method: method)
  end

  def update_view(dom_id, view)
    turbo_stream.update(dom_id, render_to_string(view, layout: false))
  end

  def append_view(dom_id, view)
    turbo_stream.append(dom_id, render_to_string(view, layout: false))
  end

  def append_all_view(selector, view)
    turbo_stream.append_all(selector, render_to_string(view, layout: false))
  end

  def prepend_view(dom_id, view)
    turbo_stream.prepend(dom_id, render_to_string(view, layout: false))
  end

  def toast_stream(message, variant: :success)
    helpers.turbo_stream_action_tag(:toast, title: message, variant: variant)
  end

  def redirect_stream(url)
    helpers.turbo_stream_action_tag(:redirect, url: url)
  end
end
