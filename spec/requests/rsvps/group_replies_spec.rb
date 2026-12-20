require "rails_helper"

RSpec.describe "Group leader RSVP", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  before { travel_to(Time.utc(2026, 12, 1)) }
  after { travel_back }

  let(:event) { create(:event, :with_open_rsvp_page, title: "Ana & Miguel", event_date: Time.utc(2027, 2, 19, 16)) }
  let(:slug) { event.rsvp_page.slug }
  let(:guest_group) { create(:guest_group, event: event, name: "Santos Family") }
  let!(:leader) { create(:guest, event: event, guest_group: guest_group, first_name: "Lena", last_name: "Santos") }
  let!(:member) { create(:guest, event: event, guest_group: guest_group, first_name: "Milo", last_name: "Santos", allow_plus_one: true) }
  let!(:other_member) { create(:guest, event: event, guest_group: guest_group, first_name: "Nora", last_name: "Santos") }

  before do
    host! "www.lvh.me"
    guest_group.update!(leader: leader)
  end

  def document = Nokogiri::HTML(response.body)

  def member_answer(guest, rsvp_status, **plus_one)
    { guest_id: guest.id, rsvp_status: rsvp_status, **plus_one }
  end

  def reply_for_group(*answers, email: nil)
    members = answers.each_with_index.to_h { |answer, index| [ index.to_s, answer ] }
    patch rsvp_group_reply_path(slug, leader.rsvp_token), params: { rsvp_group_reply: { email: email, members: members } }, as: :turbo_stream
  end

  describe "GET /rsvp/:slug/guests/:token/edit" do
    it "shows the leader every pending member and the group's reserved seats" do
      get edit_rsvp_guest_path(slug, leader.rsvp_token)

      form = document.at_css("##{Views::Rsvps::GroupForm.dom_id}")
      expect(form).to be_present
      expect(form.text).to include("We reserve 4 seats for Santos Family", "Lena Santos", "Milo Santos", "Nora Santos")
    end

    it "lists members who already replied as read-only" do
      other_member.update!(rsvp_status: :declined)

      get edit_rsvp_guest_path(slug, leader.rsvp_token)

      guest_ids = document.css("##{Views::Rsvps::GroupForm.dom_id} input[name$='[guest_id]']").map { |input| input["value"].to_i }
      expect(guest_ids).to contain_exactly(leader.id, member.id)
      expect(document.text).to include("Already replied")
    end

    it "lists the plus-one accompanying a member who already replied" do
      member.update!(rsvp_status: :attending, plus_one_first_name: "Ivy", plus_one_last_name: "Cruz", plus_one_rsvp_status: "attending")

      get edit_rsvp_guest_path(slug, leader.rsvp_token)

      replied_rows = document.css("##{Views::Rsvps::GroupForm.dom_id} li").map { |row| row.css("span").map(&:text) }
      expect(replied_rows).to include([ "Milo Santos", "Attending", "Ivy Cruz", "Companion" ])
    end

    it "keeps the single form for a member" do
      get edit_rsvp_guest_path(slug, member.rsvp_token)

      expect(document.at_css("##{Views::Rsvps::Form.dom_id}")).to be_present
      expect(document.at_css("##{Views::Rsvps::GroupForm.dom_id}")).to be_nil
    end

    it "shows the leader the already-replied message once everyone replied" do
      [ leader, member, other_member ].each { |guest| guest.update!(rsvp_status: :attending) }

      get edit_rsvp_guest_path(slug, leader.rsvp_token)

      expect(document.at_css("##{Views::Rsvps::GroupForm.dom_id}")).to be_nil
      expect(document.text).to include("We already have your RSVP.")
    end
  end

  describe "PATCH /rsvp/:slug/group_replies/:token" do
    it "saves every answered member in one go" do
      reply_for_group(
        member_answer(leader, "attending"),
        member_answer(member, "attending", plus_one_answer: "attending", plus_one_first_name: "Ivy", plus_one_last_name: "Cruz"),
        member_answer(other_member, "declined"),
        email: "lena@example.com"
      )

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(%(target="#{Views::Rsvps::Panel.dom_id}"), 'action="toast"')
      expect(leader.reload).to have_attributes(rsvp_status: "attending", email: "lena@example.com")
      expect(member.reload).to be_rsvp_attending
      expect(member.plus_one_full_name).to eq("Ivy Cruz")
      expect(other_member.reload).to be_rsvp_declined
    end

    it "leaves unanswered members pending so they can reply on their own" do
      reply_for_group(member_answer(leader, "attending"), { guest_id: member.id }, { guest_id: other_member.id })

      expect(leader.reload).to be_rsvp_attending
      expect(member.reload).to be_rsvp_no_reply
      expect(response.body).to include("2 guests can still reply on their own")

      patch rsvp_guest_path(slug, member.rsvp_token), params: { rsvp_reply: { rsvp_status: "declined", plus_one_answer: "" } }, as: :turbo_stream
      expect(member.reload).to be_rsvp_declined
    end

    it "requires at least one answer" do
      reply_for_group({ guest_id: leader.id }, { guest_id: member.id })

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(GroupRsvpReply::NO_ANSWER_MESSAGE)
      expect(leader.reload).to be_rsvp_no_reply
    end

    it "saves nothing when an answered member is invalid" do
      reply_for_group(member_answer(leader, "attending"), member_answer(member, "attending", plus_one_answer: "attending"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(leader.reload).to be_rsvp_no_reply
    end

    it "skips a member who replied on their own since the form loaded" do
      other_member.update!(rsvp_status: :attending)

      reply_for_group(member_answer(leader, "attending"), member_answer(other_member, "declined"))

      expect(leader.reload).to be_rsvp_attending
      expect(other_member.reload).to be_rsvp_attending
    end

    it "ignores guests outside the group" do
      outsider = create(:guest, event: event)

      reply_for_group(member_answer(leader, "attending"), member_answer(outsider, "declined"))

      expect(outsider.reload).to be_rsvp_no_reply
    end

    it "sends a guest who no longer leads the group back to their own form" do
      guest_group.update!(leader: nil)

      reply_for_group(member_answer(leader, "attending"))

      expect(response).to redirect_to(edit_rsvp_guest_path(slug, leader.rsvp_token))
      expect(leader.reload).to be_rsvp_no_reply
    end
  end
end
