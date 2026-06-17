# The session cookie domain is set per-request in SubdomainHost (see
# #scope_session_to_registrable_domain): on the multi-surface deploy domains
# (wedclub.ph, lvh.me) it's widened to ".<registrable-domain>" so a login on the
# public `www` surface is recognized on the authenticated `app` surface, while
# single-surface hosts (localhost, example.com) keep a host-only cookie.
#
# We do NOT use `domain: :all` here: with a single-label TLD it resolves the
# cookie domain to the public suffix (e.g. "me" for lvh.me), which browsers
# reject outright, silently dropping the session.
Rails.application.config.session_store :cookie_store, key: "_wedclub_session"
