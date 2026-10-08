# Helpers for the www (public/auth) vs app (authenticated) subdomain split.
#
# The split is only active on the registrable domains we actually deploy the
# multi-subdomain surface on (wedclub.ph in prod, lvh.me for local subdomain
# dev). On any other host — example.com in the test suite, plain localhost in
# dev — every request is treated as a single surface and these helpers return
# bare paths, so path helpers and existing specs keep working untouched.
module SubdomainHost
  extend ActiveSupport::Concern

  MULTI_SURFACE_DOMAINS = %w[wedclub.ph lvh.me].freeze

  # Rails blocks redirects to a different host by default. Our cross-subdomain
  # redirects (e.g. www.wedclub.ph -> app.wedclub.ph) are same-site and built by
  # us from trusted paths, so opt them in to `allow_other_host` automatically.
  def redirect_to(options = {}, response_options = {})
    if options.is_a?(String) && sibling_subdomain_url?(options)
      response_options = response_options.merge(allow_other_host: true)
    end
    super
  end

  private

  # Widen the session cookie to the registrable domain on the multi-surface
  # deploy domains so the cookie is shared across www/app/apex. A no-op on
  # single-surface hosts (localhost, example.com), which keep a host-only cookie.
  def scope_session_to_registrable_domain
    request.session_options[:domain] = ".#{request.domain}" if multi_surface_host?
  end

  def mark_app_surface_noindex
    response.set_header("X-Robots-Tag", "noindex, nofollow") if multi_surface_host? && request.subdomain == "app"
  end

  def multi_surface_host?
    MULTI_SURFACE_DOMAINS.include?(request.domain)
  end

  # Returns `path` as an absolute URL on the app subdomain when the split is
  # active, otherwise the path unchanged.
  def app_url(path)
    multi_surface_host? ? subdomain_url("app", path) : path
  end

  # Returns `path` as an absolute URL on the www subdomain when the split is
  # active, otherwise the path unchanged.
  def www_url(path)
    multi_surface_host? ? subdomain_url("www", path) : path
  end

  def subdomain_url(subdomain, path)
    "#{request.protocol}#{subdomain}.#{request.domain}#{request.port_string}#{path}"
  end

  # True when `url` points at a sibling subdomain of the current registrable
  # domain (different host, same domain) — i.e. a redirect we generated.
  def sibling_subdomain_url?(url)
    host = begin
      URI.parse(url).host
    rescue URI::InvalidURIError
      nil
    end
    return false if host.blank? || request.domain.blank?

    host != request.host && (host == request.domain || host.end_with?(".#{request.domain}"))
  end
end
