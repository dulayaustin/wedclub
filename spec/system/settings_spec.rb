require "rails_helper"

RSpec.describe "Settings modal", type: :system, js: true do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user, owner: true) } }
  let!(:event) { create(:event, account: account) }
  let(:category) { event.guest_categories.find_by!(name: "Family") }
  let(:supplier_category) { event.supplier_categories.find_by!(name: "Florist") }

  before do
    sign_in_as(user)
    select_account(account)
  end

  def open_settings
    click_button "Settings"
    expect(page).to have_css("#settings_panel")
  end

  def open_account_details
    open_settings
    click_link "Account Details"
    expect(page).to have_css("#account-details")
  end

  it "opens from the sidebar and lands on Profile" do
    open_settings

    expect(page).to have_css("h2", text: "Settings")
    expect(page).to have_css("h2", text: "Profile")
    within("#profile-details") do
      expect(page).to have_text(user.full_name)
      expect(page).to have_text(user.email)
      expect(page).to have_no_field("user_first_name")
    end
  end

  it "shows account details from the nav" do
    open_account_details

    expect(page).to have_css("h2", text: "Account Details")
    within("#account-details") do
      expect(page).to have_text(account.name)
      expect(page).to have_text("Asia/Manila")
      expect(page).to have_no_field("account_name")
    end
  end

  it "updates the profile through the Edit sheet" do
    open_settings

    within("#profile-details") { click_button "Edit" }
    expect(page).to have_css("h2", text: "Edit Profile")

    fill_in "user_first_name", with: "Grace"
    fill_in "user_last_name", with: "Hopper"
    within("form#profile-settings-form") { click_button "Update Profile" }

    within("#profile-details") { expect(page).to have_text("Grace Hopper") }
    expect(page).to have_css("#sidebar-user-chip", text: "Grace")
    expect(page).to have_no_css("h2", text: "Edit Profile")
    expect(user.reload.full_name).to eq("Grace Hopper")
  end

  it "deletes the account from the profile Delete account sheet" do
    open_settings

    within("#profile-details") { click_button "Delete account" }
    expect(page).to have_css("h2", text: "Delete your account")

    fill_in "profile_deletion_password", with: "password123"
    fill_in "profile_deletion_confirmation", with: "DELETE"
    click_button "Permanently delete my account"

    expect(page).to have_current_path(root_path)
    expect(page).to have_text("Your account has been deleted.")
    expect(User.exists?(user.id)).to be(false)
  end

  it "saves an address from the profile Edit sheet" do
    open_settings

    within("#profile-details") { click_button "Edit" }
    find("form#profile-settings-form summary", text: "Address Details").click
    fill_in "user_address_line1", with: "1 Ayala Ave"
    select "Metro Manila", from: "user_address_state"
    select "City of Makati", from: "user_address_city"
    within("form#profile-settings-form") { click_button "Update Profile" }

    within("#profile-details") { expect(page).to have_text("1 Ayala Ave") }
    expect(user.reload.address.city).to eq("City of Makati")
  end

  it "keeps the profile Edit sheet open when the first name is blank" do
    open_settings

    within("#profile-details") { click_button "Edit" }
    fill_in "user_first_name", with: ""
    within("form#profile-settings-form") do
      find("input[type=submit], button[type=submit]").click
    end

    expect(page).to have_css("h2", text: "Edit Profile")
  end

  it "does not request the panel until the modal is opened" do
    expect(page).not_to have_css("#settings_panel")
  end

  it "no longer links to the relocated pages from the sidebar" do
    expect(page).not_to have_link("Guest Categories")
    expect(page).not_to have_link("Supplier Categories")
    expect(page).not_to have_link("Switch Account")
  end

  it "updates the account through the Edit sheet" do
    open_account_details

    within("#account-details") { click_button "Edit" }
    expect(page).to have_css("h2", text: "Edit Account")

    fill_in "account_name", with: "Renamed Account"
    within("form#account-settings-form") { click_button "Update Account" }

    within("#account-details") { expect(page).to have_text("Renamed Account") }
    expect(page).to have_css("#settings-account-name", text: "Renamed Account")
    expect(page).to have_no_css("h2", text: "Edit Account")
    expect(account.reload.name).to eq("Renamed Account")
  end

  it "keeps the renamed account in the modal subtext after reopening" do
    open_account_details

    within("#account-details") { click_button "Edit" }
    fill_in "account_name", with: "Renamed Account"
    within("form#account-settings-form") { click_button "Update Account" }
    expect(page).to have_css("#settings-account-name", text: "Renamed Account")

    find("[data-action='click->ruby-ui--dialog#dismiss']", match: :first).click
    expect(page).to have_no_css("#settings_panel")

    open_settings

    expect(page).to have_css("#settings-account-name", text: "Renamed Account")
  end

  it "keeps the Edit sheet open when the account name is blank" do
    open_account_details

    within("#account-details") { click_button "Edit" }
    fill_in "account_name", with: ""
    within("form#account-settings-form") do
      find("input[type=submit], button[type=submit]").click
    end

    expect(page).to have_css("h2", text: "Edit Account")
  end

  it "hides the Edit button from a non-owner" do
    member = create(:user)
    account.account_users.create!(user: member)

    sign_in_as(member)
    select_account(account)

    open_account_details

    within("#account-details") do
      expect(page).to have_text(account.name)
      expect(page).to have_no_button("Edit")
    end
    expect(page).to have_text("Only the account owner can change these.")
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
    expect(page).to have_css("h2", text: "Add Guest Category")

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

  it "keeps the Add Guest Category sheet open when the name is blank" do
    open_settings
    click_link "Guest Categories"

    click_button "Add Category"
    fill_in "guest_category_name", with: ""
    within("form#guest-category-add-form") do
      find("input[type=submit], button[type=submit]").click
    end

    expect(page).to have_css("h2", text: "Add Guest Category")
  end

  it "deletes a guest category from inside the modal" do
    open_settings
    click_link "Guest Categories"

    within("#guest-category-row-#{category.id}") { click_button "Delete" }
    find("[role='alertdialog'] button", text: "Delete").trigger("click")

    expect(page).not_to have_css("#guest-categories-table-body td", exact_text: "Family")
  end

  it "shows the guest categories empty state" do
    event.guest_categories.destroy_all

    open_settings
    click_link "Guest Categories"

    expect(page).to have_text("No guest categories yet. Add your first category!")
  end

  it "adds an entourage tag from inside the modal" do
    open_settings
    click_link "Entourage Tags"

    click_button "Add Tag"
    expect(page).to have_css("h2", text: "Add Entourage Tag")

    fill_in "entourage_tag_name", with: "Veil Sponsor"
    within("form#entourage-tag-add-form") { click_button "Add Tag" }

    expect(page).to have_css("#entourage-tags-table-body td", text: "Veil Sponsor")
  end

  it "colors an entourage tag from the Color dialog without saving" do
    event.update!(theme_colors: [ { name: "Navy Blue", hex: "#1F2A44" } ])
    best_man = event.entourage_tags.find_by!(name: "Best Man")

    open_settings
    click_link "Entourage Tags"

    within("##{Views::EntourageTags::Row.dom_id(best_man)}") { click_button "Color" }
    expect(page).to have_css("h2", text: "Tag Color")

    find("label", text: "Navy Blue").click

    within("##{Views::EntourageTags::Row.dom_id(best_man)}") do
      expect(page).to have_css("span[data-theme-color='#1F2A44']", text: "Best Man")
    end
    expect(best_man.reload.color).to eq("#1F2A44")
  end

  it "navigates to Supplier Categories" do
    open_settings
    click_link "Supplier Categories"

    expect(page).to have_css("#supplier-categories-table-body td", text: "Florist")
  end

  it "adds a supplier category from inside the modal" do
    open_settings
    click_link "Supplier Categories"

    click_button "Add Category"
    expect(page).to have_css("h2", text: "Add Supplier Category")

    fill_in "supplier_category_name", with: "Photographers"
    within("form#supplier-category-add-form") { click_button "Add Category" }

    expect(page).to have_css("#supplier-categories-table-body td", text: "Photographers")
  end

  it "edits a supplier category from inside the modal" do
    open_settings
    click_link "Supplier Categories"

    within("#supplier-category-row-#{supplier_category.id}") { click_button "Edit" }
    fill_in "supplier_category_name", with: "Floral Designers"
    within("form#supplier-category-edit-form-#{supplier_category.id}") { click_button "Update Category" }

    expect(page).to have_css("#supplier-categories-table-body td", text: "Floral Designers")
  end

  it "keeps the Add Supplier Category sheet open when the name is blank" do
    open_settings
    click_link "Supplier Categories"

    click_button "Add Category"
    fill_in "supplier_category_name", with: ""
    within("form#supplier-category-add-form") do
      find("input[type=submit], button[type=submit]").click
    end

    expect(page).to have_css("h2", text: "Add Supplier Category")
  end

  it "deletes a supplier category from inside the modal" do
    open_settings
    click_link "Supplier Categories"

    within("#supplier-category-row-#{supplier_category.id}") { click_button "Delete" }
    find("[role='alertdialog'] button", text: "Delete").trigger("click")

    expect(page).not_to have_css("#supplier-categories-table-body td", exact_text: "Florist")
  end

  it "shows the supplier categories empty state" do
    event.supplier_categories.destroy_all

    open_settings
    click_link "Supplier Categories"

    expect(page).to have_text("No supplier categories yet. Add your first category!")
  end

  it "shows members with an invite action for the owner" do
    open_settings
    click_link "Members"

    expect(page).to have_css("h2", text: "Members")
    expect(page).to have_css("#account-members")
    expect(page).to have_text(user.full_name)
    expect(page).to have_button("Invite")
  end

  describe "inviting a collaborator" do
    def open_invite_sheet
      open_settings
      click_link "Members"
      click_button "Invite"
      expect(page).to have_field("collaborator_email")
    end

    def choose_option(combobox_index, value)
      within("##{Views::Accounts::CollaboratorForm.dom_id}") do
        all("[role='combobox']")[combobox_index].click
        find("[role='option'][data-value='#{value}']").click
      end
    end

    def access_level_input
      find("input[name='account_collaborator_invite[access_level]']", visible: false)
    end

    it "presets access from the selected role" do
      open_invite_sheet

      expect(access_level_input.value).to eq("limited")
      expect(page).to have_css("#collaborator_access_level", text: "Limited access")

      choose_option(0, "bride")
      expect(page).to have_css("#collaborator_access_level", text: "Full access")
      expect(access_level_input.value).to eq("full")

      choose_option(0, "coordinator")
      expect(page).to have_css("#collaborator_access_level", text: "Limited access")
      expect(access_level_input.value).to eq("limited")
    end

    it "sends the access level chosen after the role" do
      open_invite_sheet

      fill_in "collaborator_email", with: "planner@example.com"
      choose_option(1, "full")
      click_button "Send Invite"

      expect(page).to have_text("Invite sent to planner@example.com.")
      expect(AccountCollaboratorInvite.find_by(email: "planner@example.com")).to be_access_level_full
    end
  end

  it "keeps pending invites in their own card" do
    create(:account_collaborator_invite, account: account, inviter: user)

    open_settings
    click_link "Members"

    expect(page).to have_text("Pending invites")
    expect(page).to have_button("Revoke")
  end

  it "lists the other accounts under Switch Account" do
    other = create(:account, name: "Second Account")
    other.account_users.create!(user: user, owner: true)

    open_settings
    click_link "Switch Account"

    expect(page).to have_css("#settings-account-#{other.id}", text: "Second Account")
    within("#settings-account-#{other.id}") { expect(page).to have_button("Select") }
    within("#settings-account-#{account.id}") { expect(page).to have_text("Current") }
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
