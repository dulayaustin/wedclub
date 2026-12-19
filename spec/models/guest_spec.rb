require 'rails_helper'

RSpec.describe Guest, type: :model do
  describe 'associations' do
    it { should belong_to(:event) }
    it { should belong_to(:guest_category).optional }
    it { should belong_to(:guest_group).optional }
    it { should have_many(:guest_entourage_tags).dependent(:destroy) }
    it { should have_many(:entourage_tags).through(:guest_entourage_tags) }
  end

  describe 'enums' do
    it { should define_enum_for(:age_group).with_values({ adult: 0, child: 1 }).with_prefix }
    it { should define_enum_for(:guest_of).with_values({ bride: 0, groom: 1, both: 2 }).with_prefix }

    it {
      should define_enum_for(:rsvp_status)
        .with_values({ no_reply: 0, attending: 1, declined: 2 })
        .with_prefix(:rsvp)
    }
  end

  describe 'validations' do
    it { should validate_presence_of(:first_name) }
    it { should validate_presence_of(:last_name) }
  end

  describe 'rsvp' do
    it 'starts with no reply' do
      expect(create(:guest).rsvp_status).to eq("no_reply")
    end

    describe '#replied?' do
      it 'is false until the guest answers' do
        expect(build(:guest).replied?).to be(false)
      end

      it 'is true once the guest is attending' do
        expect(build(:guest, :attending).replied?).to be(true)
      end

      it 'is true once the guest declines' do
        expect(build(:guest, :declined).replied?).to be(true)
      end
    end

    describe 'rsvp_at' do
      it 'is stamped when the guest replies' do
        guest = create(:guest)
        expect { guest.update!(rsvp_status: :attending) }
          .to change { guest.rsvp_at }.from(nil).to(be_present)
      end

      it 're-stamps when the guest changes their answer' do
        guest = create(:guest, :attending, rsvp_at: 2.days.ago)
        guest.update!(rsvp_status: :declined)
        expect(guest.rsvp_at).to be_within(5.seconds).of(Time.current)
      end

      it 'is cleared when the reply is taken back' do
        guest = create(:guest, :attending)
        guest.update!(rsvp_status: :no_reply)
        expect(guest.rsvp_at).to be_nil
      end

      it 'is left alone when an unrelated attribute changes' do
        guest = create(:guest, :attending)
        original = guest.rsvp_at
        guest.update!(first_name: "Renamed")
        expect(guest.reload.rsvp_at).to be_within(1.second).of(original)
      end
    end

    describe 'scopes' do
      let(:event) { create(:event) }
      let!(:attending_guest) { create(:guest, :attending, event: event) }
      let!(:declined_guest) { create(:guest, :declined, event: event) }
      let!(:silent_guest) { create(:guest, event: event) }

      it 'returns only guests who are attending' do
        expect(event.guests.rsvp_attending).to contain_exactly(attending_guest)
      end

      it 'returns only guests who declined' do
        expect(event.guests.rsvp_declined).to contain_exactly(declined_guest)
      end

      it 'returns only guests who have not replied' do
        expect(event.guests.rsvp_no_reply).to contain_exactly(silent_guest)
      end
    end
  end

  describe 'position' do
    it 'places a new guest above the existing ones in the same event' do
      event = create(:event)
      older = create(:guest, event: event)
      newer = create(:guest, event: event)
      other_event_guest = create(:guest)

      expect(newer.position).to be < older.position
      expect(other_event_guest.position).to eq(0)
    end

    it 'moves a guest above the others when the guest changes group' do
      event = create(:event)
      guest_group = create(:guest_group, event: event)
      moved = create(:guest, event: event)
      newer = create(:guest, event: event)

      moved.update!(guest_group: guest_group)

      expect(moved.position).to be < newer.position
    end

    it 'keeps the position when the group does not change' do
      guest = create(:guest)

      expect { guest.update!(first_name: "Renamed") }.not_to change(guest, :position)
    end
  end

  describe '.search_by_name' do
    let(:event) { create(:event) }
    let!(:maria) { create(:guest, event: event, first_name: "Maria", last_name: "Santos") }
    let!(:jose) { create(:guest, event: event, first_name: "Jose", last_name: "Reyes") }

    it 'matches the first name regardless of case' do
      expect(event.guests.search_by_name("mARi")).to contain_exactly(maria)
    end

    it 'matches the last name regardless of case' do
      expect(event.guests.search_by_name("REYES")).to contain_exactly(jose)
    end

    it 'matches first and last name typed together' do
      expect(event.guests.search_by_name("  maria   san ")).to contain_exactly(maria)
    end

    it 'treats LIKE wildcards as literal characters' do
      expect(event.guests.search_by_name("%")).to be_empty
      expect(event.guests.search_by_name("_")).to be_empty
    end
  end

  describe 'delegations' do
    it 'delegates time_zone to the event' do
      guest = build(:guest)
      expect(guest.time_zone).to eq(guest.event.time_zone)
    end
  end
end
