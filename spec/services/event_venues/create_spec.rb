require 'rails_helper'

RSpec.describe EventVenues::Create do
  let(:event) { create(:event) }

  def call(event_venue_params:)
    described_class.new(
      event:              event,
      event_venue_params: event_venue_params
    ).call
  end

  describe '#call' do
    context 'with valid params' do
      let(:params) { { role: "ceremony", name: "Garden Chapel", venue_type: "garden" } }

      it 'returns a successful result' do
        expect(call(event_venue_params: params)).to be_success
      end

      it 'creates an event_venue record' do
        expect { call(event_venue_params: params) }.to change(EventVenue, :count).by(1)
      end

      it 'returns the persisted event_venue' do
        result = call(event_venue_params: params)
        expect(result.event_venue).to be_a(EventVenue).and be_persisted
      end

      it 'does not create a venue' do
        expect { call(event_venue_params: params) }.not_to change(Venue, :count)
      end
    end

    context 'with nested address attributes' do
      let(:params) do
        { role: "ceremony", name: "Garden Chapel", venue_type: "garden",
          address_attributes: { line1: "123 Main St", city: "Cebu" } }
      end

      it 'creates the associated address' do
        result = call(event_venue_params: params)
        expect(result.event_venue.address).to be_present
        expect(result.event_venue.address.city).to eq("Cebu")
      end
    end

    context 'with start_at as a naive datetime-local string' do
      let(:event) { create(:event, account: create(:account, time_zone: 'Asia/Manila')) }
      let(:params) do
        { role: "ceremony", name: "Garden Chapel", venue_type: "garden",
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
      let(:params) { { role: "", name: "Garden Chapel", venue_type: "garden" } }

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
    end
  end
end
