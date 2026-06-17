# Marks a controller as part of the unauthenticated public surface (landing page
# and Devise auth screens), which canonically lives on the `www` subdomain.
#
# When one of these pages is requested on the `app` subdomain, redirect it to the
# same path on `www` so non-logged-in pages always resolve there. Only GET
# navigations are redirected, so a stray POST isn't silently downgraded to a GET.
module PublicSurface
  extend ActiveSupport::Concern

  included do
    before_action :redirect_app_subdomain_to_www
  end

  private

  def redirect_app_subdomain_to_www
    return unless multi_surface_host? && request.subdomain == "app" && request.get?

    redirect_to subdomain_url("www", request.fullpath)
  end
end
