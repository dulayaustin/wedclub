# frozen_string_literal: true

module PageMetadata
  extend ActiveSupport::Concern

  included do
    helper_method :page_meta, :canonical_base_url
  end

  private

  def page_meta
    @page_meta ||= PageMeta.private_page
  end

  def set_page_meta(title:, description:, path:, structured_data: [])
    @page_meta = PageMeta.public_page(title: title, description: description, path: path, structured_data: structured_data)
  end

  def set_private_page_meta(title:)
    @page_meta = PageMeta.private_page.with(title: title)
  end

  def canonical_base_url
    multi_surface_host? ? www_url("") : request.base_url
  end
end
