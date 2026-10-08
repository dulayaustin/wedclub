require "capybara/cuprite"

CUPRITE_OPTIONS = {
  browser_options: {
    "no-sandbox": nil,
    "disable-dev-shm-usage": nil
  },
  headless: true,
  # Devcontainer ships Chromium at /usr/bin/chromium; GitHub runners ship
  # Chrome elsewhere, so CI overrides via CHROMIUM_BIN (see ci.yml).
  browser_path: ENV.fetch("CHROMIUM_BIN", "/usr/bin/chromium"),
  window_size: [ 1280, 800 ],
  process_timeout: 30
}.freeze

Capybara.register_driver :cuprite_chromium do |app|
  Capybara::Cuprite::Driver.new(app, **CUPRITE_OPTIONS)
end

Capybara.register_driver :cuprite_chromium_pdf do |app|
  Capybara::Cuprite::Driver.new(app, **CUPRITE_OPTIONS, pending_connection_errors: false)
end

RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :rack_test
  end

  config.before(:each, type: :system, js: true) do
    driven_by :cuprite_chromium
  end

  config.before(:each, type: :system, pdf: true) do
    driven_by :cuprite_chromium_pdf
  end
end

Capybara.default_max_wait_time = 10

Capybara.enable_aria_label = true
