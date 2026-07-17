# frozen_string_literal: true

# Resend transactional email (https://resend.com).
# The API key lives in the encrypted production credentials
# (config/credentials/production.yml.enc, key resend.api_key), decrypted at boot
# via RAILS_MASTER_KEY. It's absent in development/test, where the :resend
# delivery method isn't used, so leaving it unset is harmless.
Resend.api_key = Rails.application.credentials.dig(:resend, :api_key)
