require "rails_helper"

RSpec.describe "Public RSVP page", type: :system, js: true do
  let(:event) { create(:event, :with_open_rsvp_page, title: "Ana & Miguel", event_date: 2.months.from_now) }
  let!(:guest) { create(:guest, event: event, first_name: "Josefina", last_name: "Reyes", allow_plus_one: true) }

  def answer(text) = find("label", text: text, exact_text: true).click

  it "lets a guest find their name and reply with a plus-one" do
    visit rsvp_path(event.rsvp_page.slug)

    fill_in "Search for your name", with: "josefina"
    expect(page).to have_link("Josefina Reyes")
    expect(page).to have_content("2 seats")
    click_link "Josefina Reyes"

    expect(page).to have_content("Hi, Josefina Reyes!")
    expect(page).to have_content("We reserve 2 seats for you")
    expect(page).to have_no_content("Will you be bringing someone?")

    expect(page).to have_no_field("Email Address")
    expect(page).to have_no_button("Send RSVP")

    answer "Attending"
    expect(page).to have_content("You're attending.")
    expect(page).to have_no_content("Please let us know if you'll be celebrating with us")
    fill_in "Email Address", with: "josefina@example.com"
    expect(page).to have_content("Your invitation includes a plus-one, so you're welcome to bring a companion.")
    choose "Yes, I'll bring a companion"
    fill_in "Companion's First Name", with: "Leo"
    click_button "Send RSVP"

    expect(page).to have_content("can't be blank")

    fill_in "Companion's Last Name", with: "Cruz"
    click_button "Send RSVP"

    expect(page).to have_content("We can't wait to celebrate with you and Leo Cruz.")
    expect(guest.reload).to have_attributes(
      rsvp_status: "attending", email: "josefina@example.com",
      plus_one_full_name: "Leo Cruz"
    )
  end

  it "hides the contact fields again when the guest declines, without blocking the reply" do
    visit rsvp_path(event.rsvp_page.slug)
    fill_in "Search for your name", with: "josefina"
    click_link "Josefina Reyes"

    answer "Attending"
    fill_in "Email Address", with: "not an email"
    click_on "Change answer"
    expect(page).to have_content("Please let us know if you'll be celebrating with us")
    answer "Not Attending"

    expect(page).to have_content("You're not attending.")
    expect(page).to have_no_field("Email Address")

    click_button "Send RSVP"

    expect(page).to have_content("We're sorry you can't make it.")
    expect(guest.reload).to have_attributes(rsvp_status: "declined", email: nil)
  end
end
