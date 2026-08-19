require "rails_helper"

RSpec.describe "Landing page profile menu", type: :system, js: true do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }

  before do
    sign_in_as(user)
    visit root_path
  end

  def open_menu = click_button("Account menu")

  it "hides the menu items until the headshot is clicked" do
    expect(page).to have_button("Account menu")
    expect(page).to have_no_link("Open App")

    open_menu

    expect(page).to have_text(user.full_name)
    expect(page).to have_text(user.email)
    expect(page).to have_link("Open App")
    expect(page).to have_button("Sign Out")
  end

  it "enters the app from Open App" do
    open_menu
    click_link "Open App"

    expect(page).to have_current_path(event_path(event))
  end

  it "signs the user out" do
    open_menu
    click_button "Sign Out"

    expect(page).to have_current_path(root_path)
    expect(page).to have_link("Sign In")
  end
end
