Warden.test_mode!

module SystemHelpers
  def sign_in_as(user)
    Capybara.current_session.reset!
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

  # Enters `account` via the account-session endpoint, which sets the account
  # session and lands on its first event.
  def select_account(account)
    visit account_session_path(account_id: account.id)
  end

  def choose_select_option(input_id, value)
    select_component = find("input##{input_id}", visible: false).find(:xpath, "..")
    select_component.find("[role='combobox']").click
    select_component.find("[role='option'][data-value='#{value}']").click
  end

  def resize_window(width, height)
    page.driver.resize_window_to(page.driver.current_window_handle, width, height)
  end

  # Chromium reads files under the bind-mounted project path as zero bytes and
  # then stalls the renderer mid-upload, so `attach_file` has to be pointed at a
  # copy outside the workspace.
  def browser_readable_fixture(fixture_name)
    destination = File.join(Dir.tmpdir, "capybara-uploads", fixture_name)
    FileUtils.mkdir_p(File.dirname(destination))
    FileUtils.cp(file_fixture(fixture_name), destination)
    destination
  end
end

RSpec.configure do |config|
  config.include Warden::Test::Helpers, type: :system
  config.include SystemHelpers, type: :system
  config.after(:each, type: :system) { Warden.test_reset! }
end
