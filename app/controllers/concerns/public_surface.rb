# Marks a controller as part of the unauthenticated public surface (landing page
# and Devise auth screens), which canonically lives on the `www` subdomain.
#
# When one of these pages is requested on the `app` subdomain or the bare apex,
# permanently redirect it to the same path on `www` so non-logged-in pages always
# resolve on one canonical host. Only GET navigations are redirected, so a stray
# POST isn't silently downgraded to a GET.
module PublicSurface
  extend ActiveSupport::Concern

  included do
    before_action :redirect_to_canonical_www
  end

  private

  def redirect_to_canonical_www
    return unless multi_surface_host? && request.get?
    return unless request.subdomain == "app" || request.subdomain.blank?

    redirect_to subdomain_url("www", request.fullpath), status: :moved_permanently
  end
end
