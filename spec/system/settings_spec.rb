require "rails_helper"

RSpec.describe "Settings modal", type: :system, js: true do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user, owner: true) } }
  let!(:event) { create(:event, account: account) }
  let(:category) { event.guest_categories.find_by!(name: "Family") }

  before do
    sign_in_as(user)
    select_account(account)
  end

  def open_settings
    click_button "Settings"
    expect(page).to have_css("#settings_panel")
  end

  it "opens from the sidebar and lands on Account Details" do
    open_settings

    expect(page).to have_css("h3", text: "Settings")
    expect(page).to have_css("h2", text: "Account Details")
    expect(page).to have_field("account_name", with: account.name)
  end

  it "does not request the panel until the modal is opened" do
    expect(page).not_to have_css("#settings_panel")
  end

  it "no longer links to the relocated pages from the sidebar" do
    expect(page).not_to have_link("Guest Categories")
    expect(page).not_to have_link("Supplier Categories")
    expect(page).not_to have_link("Switch Account")
  end

  it "updates the account from the Account Details panel" do
    open_settings

    fill_in "account_name", with: "Renamed Account"
    within("form#account-settings-form") { click_button "Update Account" }

    expect(page).to have_field("account_name", with: "Renamed Account")
    expect(account.reload.name).to eq("Renamed Account")
  end

  it "navigates to Guest Categories and marks it active" do
    open_settings
    click_link "Guest Categories"

    expect(page).to have_css("#guest-categories-table-body td", text: "Family")
    expect(page).to have_css("a[aria-current='page']", text: "Guest Categories")
  end

  it "adds a guest category from inside the modal" do
    open_settings
    click_link "Guest Categories"

    click_button "Add Category"
    expect(page).to have_css("h3", text: "Add Guest Category")

    fill_in "guest_category_name", with: "VIP"
    within("form#guest-category-add-form") { click_button "Add Category" }

    expect(page).to have_css("#guest-categories-table-body td", text: "VIP")
  end

  it "edits a guest category from inside the modal" do
    open_settings
    click_link "Guest Categories"

    within("#guest-category-row-#{category.id}") { click_button "Edit" }
    fill_in "guest_category_name", with: "Close Family"
    within("form#guest-category-edit-form-#{category.id}") { click_button "Update Category" }

    expect(page).to have_css("#guest-categories-table-body td", text: "Close Family")
  end

  it "navigates to Supplier Categories" do
    open_settings
    click_link "Supplier Categories"

    expect(page).to have_css("#supplier-categories-table-body td", text: "Florist")
  end

  it "shows members with an invite action for the owner" do
    open_settings
    click_link "Members"

    expect(page).to have_css("#account-members")
    expect(page).to have_text(user.full_name)
    expect(page).to have_button("Invite")
  end

  it "lists the other accounts under Switch Account" do
    other = create(:account, name: "Second Account")
    other.account_users.create!(user: user, owner: true)

    open_settings
    click_link "Switch Account"

    expect(page).to have_css("#settings-account-#{other.id}", text: "Second Account")
    within("#settings-account-#{other.id}") { expect(page).to have_button("Select") }
    within("#settings-account-#{account.id}") { expect(page).to have_text("Selected") }
  end

  it "switches account with a full page navigation" do
    other = create(:account, name: "Second Account")
    other.account_users.create!(user: user, owner: true)
    create(:event, account: other, title: "Second Wedding")

    open_settings
    click_link "Switch Account"
    within("#settings-account-#{other.id}") { click_button "Select" }

    expect(page).to have_no_css("#settings_panel")
    expect(page).to have_text("Second Wedding")
  end
end
