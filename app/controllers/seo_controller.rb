# frozen_string_literal: true

class SeoController < ApplicationController
  skip_before_action :authenticate_user!

  def robots
    render plain: robots_body, content_type: "text/plain"
  end

  def sitemap
    @base_url = canonical_base_url
    @feature_pages = FeaturePage.all
    render formats: :xml
  end

  private

  def robots_body
    return "User-agent: *\nDisallow: /\n" if multi_surface_host? && request.subdomain == "app"

    <<~ROBOTS
      User-agent: *
      Allow: /
      Disallow: /users/password

      Sitemap: #{canonical_base_url}/sitemap.xml
    ROBOTS
  end
end
