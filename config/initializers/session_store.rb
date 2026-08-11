# Deliberately no `expire_after`: the session cookie stays a browser-session
# cookie, so quitting the browser ends the session for anyone who did not tick
# "Remember me". Continuity across a browser restart is remember-me's job (see
# `remember_for` / `extend_remember_period` in config/initializers/devise.rb),
# not the session cookie's. There is no *idle* timeout either — Devise's
# :timeoutable is deliberately not enabled on User.
#
# `COOKIE_DOMAIN` (set to ".wedclub.ph" in config/deploy.yml, unset in dev/test)
# widens the cookie to the registrable domain so a login on the public `www`
# surface is recognized on the authenticated `app` surface. It also feeds Devise:
# the remember-me cookie takes its :path/:domain/:secure from these *global*
# session options, so setting the domain here — and not only per-request — is
# what keeps `remember_user_token` valid across the www/app split.
#
# SubdomainHost still sets the domain per-request (see
# #scope_session_to_registrable_domain), which covers lvh.me in local subdomain
# dev, where COOKIE_DOMAIN isn't set. Single-surface hosts (localhost,
# example.com) keep a host-only cookie both ways.
#
# We do NOT use `domain: :all` here: with a single-label TLD it resolves the
# cookie domain to the public suffix (e.g. "me" for lvh.me), which browsers
# reject outright, silently dropping the session.
Rails.application.config.session_store :cookie_store,
  key: "_wedclub_session",
  domain: ENV["COOKIE_DOMAIN"].presence
