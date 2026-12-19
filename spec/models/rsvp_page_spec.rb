require "rails_helper"

RSpec.describe RsvpPage do
  include ActiveSupport::Testing::TimeHelpers

  before { travel_to(Time.utc(2026, 12, 1)) }
  after { travel_back }

  let(:account) { create(:account, time_zone: "Asia/Manila") }
  let(:event_date) { Time.utc(2027, 2, 19, 16) }

  def suggested_slug(**attributes)
    described_class.new(event: build(:event, account: account, event_date: event_date, **attributes)).suggested_slug
  end

  it "uses the hashtag, then the event name, followed by the date in the event's zone" do
    expect(suggested_slug(title: "Ana & Miguel", hashtag: "#AnaLovesMiguel")).to eq("analovesmiguel-022027")
    expect(suggested_slug(title: "Ana & Miguel", hashtag: "")).to eq("ana-miguel-022027")
    expect(suggested_slug(title: "Ana & Miguel", event_date: nil)).to eq("ana-miguel")
    expect(suggested_slug(title: "愛")).to eq("wedding-022027")
  end

  it "numbers a link that is already taken" do
    create(:rsvp_page, slug: "ana-miguel-022027")
    expect(suggested_slug(title: "Ana & Miguel")).to eq("ana-miguel-022027-2")
  end

  it "takes the suggested link when switched on without one" do
    event = create(:event, account: account, title: "Ana & Miguel", event_date: event_date)

    expect(event.create_rsvp_page!(enabled: true).slug).to eq("ana-miguel-022027")
  end

  it "keeps the link when the event details change later" do
    event = create(:event, :with_open_rsvp_page, account: account, title: "Ana & Miguel", event_date: event_date)
    event.update!(title: "Renamed", event_date: 1.year.from_now)

    expect(event.rsvp_page.reload.slug).to eq("ana-miguel-022027")
  end

  it "normalizes the link and keeps it unique" do
    create(:rsvp_page, slug: "ana-miguel")

    expect(build(:rsvp_page, slug: " Ana & Miguel! ")).to have_attributes(slug: "ana-miguel").and(be_invalid)
    expect(build(:rsvp_page, slug: "x" * (described_class::MAXIMUM_SLUG_LENGTH + 1))).to be_invalid
  end

  it "keeps the link fixed while open, and lets it change while switched off" do
    event = create(:event, account: account, event_date: event_date)
    rsvp_page = event.create_rsvp_page!(slug: "ana")

    expect(rsvp_page.update(slug: "ana-miguel")).to be(true)
    expect(rsvp_page.update(enabled: true, slug: "ana-miguel-2")).to be(true)
    expect(rsvp_page.update(slug: "ana-miguel-3")).to be(false)
    expect(rsvp_page.errors[:slug]).to include("can't be changed while online RSVPs are on. Switch them off first.")
    expect(rsvp_page.reload.slug).to eq("ana-miguel-2")
    expect(rsvp_page.update(enabled: false, slug: "ana-miguel-3")).to be(true)
  end

  it "goes away with its event" do
    event = create(:event, :with_open_rsvp_page)

    expect { event.destroy! }.to change(described_class, :count).by(-1)
  end

  describe "time shown to guests" do
    let(:start_at) { Time.utc(2027, 2, 20, 7) }
    let(:rsvp_page) { build(:rsvp_page, ceremony_time_lead_minutes: 30, reception_time_lead_minutes: 60) }

    it "shows the exact start time by default" do
      expect(build(:rsvp_page).shown_start_at(build(:event_venue, role: :ceremony, start_at: start_at))).to eq(start_at)
    end

    it "moves each venue's start earlier by its own lead" do
      expect(rsvp_page.shown_start_at(build(:event_venue, role: :ceremony, start_at: start_at))).to eq(start_at - 30.minutes)
      expect(rsvp_page.shown_start_at(build(:event_venue, role: :reception, start_at: start_at))).to eq(start_at - 1.hour)
    end

    it "only offers the exact time, 30 minutes or an hour earlier" do
      expect(build(:rsvp_page, ceremony_time_lead_minutes: 45)).to be_invalid
      expect(build(:rsvp_page, reception_time_lead_minutes: 90)).to be_invalid
    end
  end

  describe "closing date" do
    let(:event) { create(:event, account: account, event_date: event_date) }

    it "suggests a month before the event, in the event's zone" do
      expect(described_class.new(event: event).suggested_closes_on).to eq(Date.new(2027, 1, 20))
      expect(described_class.new(event: build(:event, event_date: nil)).suggested_closes_on).to be_nil
    end

    it "accepts replies through the end of the closing day in the event's zone" do
      rsvp_page = event.create_rsvp_page!(enabled: true, closes_on: Date.new(2027, 1, 20))

      travel_to(Time.find_zone("Asia/Manila").local(2027, 1, 20, 23, 59))
      expect(rsvp_page).to be_accepting_replies
      travel_to(Time.find_zone("Asia/Manila").local(2027, 1, 21, 0, 0))
      expect(rsvp_page).not_to be_accepting_replies
    end

    it "closes a month before the event when switched on, unless that day has passed" do
      travel_to(Time.find_zone("Asia/Manila").local(2026, 12, 19))
      expect(event.create_rsvp_page!(enabled: false).closes_on).to be_nil
      expect(event.rsvp_page.tap { |rsvp_page| rsvp_page.update!(enabled: true) }.closes_on).to eq(Date.new(2027, 1, 20))

      travel_to(Time.find_zone("Asia/Manila").local(2027, 1, 25))
      expect(create(:event, account: account, event_date: event_date).create_rsvp_page!(enabled: true).closes_on).to be_nil
    end

    it "closes for good from the start of the event day in the event's zone" do
      travel_to(Time.find_zone("Asia/Manila").local(2027, 2, 1))
      rsvp_page = event.create_rsvp_page!(enabled: true, closes_on: nil)

      travel_to(Time.find_zone("Asia/Manila").local(2027, 2, 19, 23, 59))
      expect(rsvp_page).to be_accepting_replies
      travel_to(Time.find_zone("Asia/Manila").local(2027, 2, 20, 0, 0))
      expect(rsvp_page).to be_event_day_reached
      expect(rsvp_page).not_to be_accepting_replies

      rsvp_page.update!(enabled: false)
      expect(rsvp_page.update(enabled: true)).to be(false)
      expect(rsvp_page.errors[:enabled]).to eq([ "can't be switched on once the event day has come." ])
    end

    it "stays open without a closing date" do
      expect(event.create_rsvp_page!(enabled: true, closes_on: nil)).to be_accepting_replies
    end

    it "cannot be switched on with a closing date that has passed" do
      rsvp_page = event.create_rsvp_page!(enabled: false, closes_on: Date.yesterday.prev_day)

      expect(rsvp_page.update(enabled: true)).to be(false)
      expect(rsvp_page.errors[:closes_on].first).to start_with("has already passed")
      expect(rsvp_page.update(enabled: true, closes_on: 1.week.from_now.to_date)).to be(true)
    end
  end

  it "finds only switched-on pages as open" do
    open_page = create(:rsvp_page, enabled: true)
    create(:rsvp_page, enabled: false)

    expect(described_class.open).to contain_exactly(open_page)
  end
end
