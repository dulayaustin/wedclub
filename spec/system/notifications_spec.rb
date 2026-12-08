require "rails_helper"

RSpec.describe "Notifications", type: :system, js: true do
  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account) }
  let(:supplier) { create(:event_supplier, event: event, name: "Blooms Florist") }
  let(:term)     { create(:payment_term, :fixed, payable: supplier) }

  let(:activity) do
    create(:activity, account: account, subject: term,
           kind:  :payment_due_today,
           title: "Payment due today: Blooms Florist",
           body:  "Reservation — due Jul 21, 2026",
           url:   "/event_suppliers/#{supplier.id}")
  end
  let!(:notification) { create(:notification, user: user, activity: activity) }

  before do
    sign_in_as(user)
    select_account(account)
  end

  def open_bell
    find("button[aria-label='Notifications']").click
  end

  describe "the bell" do
    it "shows the unread count and lists the notification" do
      visit event_path(event)

      open_bell

      expect(page).to have_content("Payment due today: Blooms Florist")
      expect(page).to have_selector("[aria-label='Unread']")
    end
  end

  describe "opening a notification" do
    it "marks it read and navigates to the subject" do
      visit event_path(event)
      open_bell
      click_button("Payment due today: Blooms Florist")

      expect(page).to have_current_path(event_supplier_path(supplier))
      expect(notification.reload).to be_read
    end
  end

  describe "the right-click menu" do
    it "offers View and Remove" do
      visit event_path(event)
      open_bell

      find("button", text: "Payment due today: Blooms Florist").right_click

      expect(page).to have_link("View")
      expect(page).to have_link("Remove")
    end

    it "View opens the subject and marks the notification read" do
      visit event_path(event)
      open_bell
      find("button", text: "Payment due today: Blooms Florist").right_click
      click_link "View"

      expect(page).to have_current_path(event_supplier_path(supplier))
      expect(notification.reload).to be_read
    end

    it "Remove dismisses the notification without touching the activity" do
      visit event_path(event)
      open_bell
      find("button", text: "Payment due today: Blooms Florist").right_click
      click_link "Remove"

      expect(page).to have_no_content("Payment due today: Blooms Florist")
      expect(Notification.exists?(notification.id)).to be(false)
      expect(Activity.exists?(activity.id)).to be(true)
    end
  end
end
