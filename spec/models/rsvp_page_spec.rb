require "rails_helper"

RSpec.describe RsvpPage do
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

  it "goes away with its event" do
    event = create(:event, :with_open_rsvp_page)

    expect { event.destroy! }.to change(described_class, :count).by(-1)
  end

  it "finds only switched-on pages as open" do
    open_page = create(:rsvp_page, enabled: true)
    create(:rsvp_page, enabled: false)

    expect(described_class.open).to contain_exactly(open_page)
  end
end
