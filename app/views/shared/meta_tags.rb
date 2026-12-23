# frozen_string_literal: true

class Views::Shared::MetaTags < Views::Base
  SITE_NAME = Wedclub::APP_NAME
  OG_IMAGE_PATH = "/og-image.png"

  def initialize(page_meta:, base_url:)
    @page_meta = page_meta
    @base_url = base_url
  end

  def view_template
    title { @page_meta.title }
    meta(name: "robots", content: @page_meta.robots)
    meta(name: "description", content: @page_meta.description) if @page_meta.description.present?
    return unless @page_meta.indexable

    link(rel: "canonical", href: canonical_url)
    render_open_graph
    render_twitter_card
    @page_meta.structured_data.each { |entry| render_json_ld(entry) }
  end

  private

  def render_open_graph
    meta(property: "og:type", content: "website")
    meta(property: "og:site_name", content: SITE_NAME)
    meta(property: "og:locale", content: "en_PH")
    meta(property: "og:title", content: @page_meta.title)
    meta(property: "og:description", content: @page_meta.description)
    meta(property: "og:url", content: canonical_url)
    meta(property: "og:image", content: image_url)
    meta(property: "og:image:width", content: "1200")
    meta(property: "og:image:height", content: "630")
  end

  def render_twitter_card
    meta(name: "twitter:card", content: "summary_large_image")
    meta(name: "twitter:title", content: @page_meta.title)
    meta(name: "twitter:description", content: @page_meta.description)
    meta(name: "twitter:image", content: image_url)
  end

  def render_json_ld(entry)
    script(type: "application/ld+json") { raw(safe(ERB::Util.json_escape(entry.to_json))) }
  end

  def canonical_url
    "#{@base_url}#{@page_meta.path}"
  end

  def image_url
    "#{@base_url}#{OG_IMAGE_PATH}"
  end
end
