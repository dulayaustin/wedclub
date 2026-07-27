Warden.test_mode!

module SystemHelpers
  def sign_in_as(user)
    login_as(user, scope: :user)
  end

  # Polls until the block is truthy, for state Capybara's own waiting cannot see —
  # e.g. a write made by a fetch that leaves no distinguishing mark in the DOM.
  def wait_until(timeout: Capybara.default_max_wait_time)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout

    loop do
      result = yield
      return result if result
      break if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 0.05
    end

    raise Timeout::Error, "condition not met within #{timeout}s"
  end

  # Clicks "Select" on the accounts index for the given account.
  # When the account has exactly one event, AccountSessionsController redirects
  # to event_path(event), which also sets the event session automatically.
  def select_account(account)
    visit accounts_path
    within("tr", text: account.name) do
      click_button "Select"
    end
  end
end

RSpec.configure do |config|
  config.include Warden::Test::Helpers, type: :system
  config.include SystemHelpers, type: :system
  config.after(:each, type: :system) { Warden.test_reset! }
end
