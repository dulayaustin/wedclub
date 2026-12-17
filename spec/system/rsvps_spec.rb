require "rails_helper"

RSpec.describe "Public RSVP page", type: :system, js: true do
  let(:event) { create(:event, title: "Ana & Miguel", event_date: Time.utc(2027, 2, 19, 16), rsvp_enabled: true) }
  let!(:guest) { create(:guest, event: event, first_name: "Josefina", last_name: "Reyes", allow_plus_one: true) }

  it "lets a guest find their name and reply with a plus-one" do
    visit rsvp_path(event.rsvp_slug)

    fill_in "Search for your name", with: "josefina"
    click_link "Josefina Reyes"

    expect(page).to have_content("Hi, Josefina Reyes!")
    expect(page).to have_no_content("Will you bring a plus-one?")

    fill_in "Email Address (optional)", with: "josefina@example.com"
    fill_in "Phone (optional)", with: "917 123 4567"
    choose "Yes, joyfully accept"
    choose "Yes, I'm bringing a plus-one"
    fill_in "Plus-One First Name", with: "Leo"
    click_button "Send RSVP"

    expect(page).to have_content("can't be blank")

    fill_in "Plus-One Last Name", with: "Cruz"
    click_button "Send RSVP"

    expect(page).to have_content("We can't wait to celebrate with you and Leo Cruz.")
    expect(guest.reload).to have_attributes(
      rsvp_status: "attending", email: "josefina@example.com", phone: "+63 917 123 4567",
      plus_one_rsvp_status: "attending", plus_one_full_name: "Leo Cruz"
    )
  end
end
