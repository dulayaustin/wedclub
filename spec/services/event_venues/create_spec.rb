require 'rails_helper'

RSpec.describe EventVenues::Create do
  let(:event) { create(:event) }
  let!(:venue) { create(:venue) }

  def call(event_venue_params:, venue_params: {}, new_venue_mode: false)
    described_class.new(
      event:              event,
      event_venue_params: event_venue_params,
      venue_params:       venue_params,
      new_venue_mode:     new_venue_mode
    ).call
  end

  describe '#call' do
    context 'with an existing venue (new_venue_mode: false)' do
      let(:params) { { role: "ceremony", venue_id: venue.id.to_s } }

      it 'returns a successful result' do
        expect(call(event_venue_params: params)).to be_success
      end

      it 'creates an event_venue record' do
        expect { call(event_venue_params: params) }.to change(EventVenue, :count).by(1)
      end

      it 'does not create a venue' do
        expect { call(event_venue_params: params) }.not_to change(Venue, :count)
      end

      it 'returns the persisted event_venue' do
        result = call(event_venue_params: params)
        expect(result.event_venue).to be_a(EventVenue).and be_persisted
      end

      it 'returns nil for venue' do
        expect(call(event_venue_params: params).venue).to be_nil
      end
    end

    context 'with new_venue_mode: true and valid venue params' do
      let(:ev_params)    { { role: "ceremony" } }
      let(:venue_params) { { name: "Garden Chapel", venue_type: "garden" } }

      it 'returns a successful result' do
        expect(call(event_venue_params: ev_params, venue_params: venue_params, new_venue_mode: true)).to be_success
      end

      it 'creates both a venue and an event_venue' do
        expect {
          call(event_venue_params: ev_params, venue_params: venue_params, new_venue_mode: true)
        }.to change(Venue, :count).by(1).and change(EventVenue, :count).by(1)
      end

      it 'returns the persisted venue' do
        result = call(event_venue_params: ev_params, venue_params: venue_params, new_venue_mode: true)
        expect(result.venue).to be_a(Venue).and be_persisted
      end
    end

    context 'with new_venue_mode: true and invalid venue params' do
      let(:ev_params)         { { role: "ceremony" } }
      let(:bad_venue_params)  { { name: "", venue_type: "garden" } }

      it 'returns a failed result' do
        expect(call(event_venue_params: ev_params, venue_params: bad_venue_params, new_venue_mode: true)).not_to be_success
      end

      it 'does not create a venue' do
        expect {
          call(event_venue_params: ev_params, venue_params: bad_venue_params, new_venue_mode: true)
        }.not_to change(Venue, :count)
      end

      it 'does not create an event_venue' do
        expect {
          call(event_venue_params: ev_params, venue_params: bad_venue_params, new_venue_mode: true)
        }.not_to change(EventVenue, :count)
      end

      it 'returns the invalid venue with errors' do
        result = call(event_venue_params: ev_params, venue_params: bad_venue_params, new_venue_mode: true)
        expect(result.venue.errors[:name]).not_to be_empty
      end
    end

    context 'with start_at as a naive datetime-local string' do
      let(:event) { create(:event, account: create(:account, time_zone: 'Asia/Manila')) }
      let(:params) do
        { role: "ceremony", venue_id: venue.id.to_s,
          start_at: "2026-06-06T16:00", end_at: "2026-06-06T20:00" }
      end

      it 'parses the input in the event time zone and stores UTC' do
        Time.use_zone(event.time_zone) do
          result = call(event_venue_params: params)
          expect(result).to be_success
          # 4pm in Manila (UTC+8) == 08:00 UTC
          expect(result.event_venue.start_at.utc).to eq(Time.utc(2026, 6, 6, 8, 0))
          expect(result.event_venue.end_at.utc).to eq(Time.utc(2026, 6, 6, 12, 0))
        end
      end
    end

    context 'with invalid event_venue params' do
      let(:params) { { role: "", venue_id: venue.id.to_s } }

      it 'returns a failed result' do
        expect(call(event_venue_params: params)).not_to be_success
      end

      it 'does not create an event_venue' do
        expect { call(event_venue_params: params) }.not_to change(EventVenue, :count)
      end

      it 'returns the invalid event_venue with errors' do
        result = call(event_venue_params: params)
        expect(result.event_venue.errors[:role]).not_to be_empty
      end

      it 'returns nil for venue' do
        expect(call(event_venue_params: params).venue).to be_nil
      end
    end
  end
end
