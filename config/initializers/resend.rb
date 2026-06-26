# frozen_string_literal: true

# Resend transactional email (https://resend.com).
# The API key is injected via the RESEND_API_KEY env var (a Kamal secret in
# production; see .kamal/secrets). It's nil in development/test, where the
# :resend delivery method isn't used, so leaving it unset is harmless.
Resend.api_key = ENV["RESEND_API_KEY"]
