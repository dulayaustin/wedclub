require "capybara/cuprite"

Capybara.register_driver :cuprite_chromium do |app|
  Capybara::Cuprite::Driver.new(
    app,
    browser_options: {
      "no-sandbox": nil,
      "disable-dev-shm-usage": nil
    },
    headless: true,
    browser_path: "/usr/bin/chromium",
    window_size: [ 1280, 800 ]
  )
end

RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :rack_test
  end

  config.before(:each, type: :system, js: true) do
    driven_by :cuprite_chromium
  end
end

Capybara.default_max_wait_time = 10

Capybara.enable_aria_label = true
