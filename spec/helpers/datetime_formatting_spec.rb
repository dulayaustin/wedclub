require 'rails_helper'

RSpec.describe DatetimeFormatting do
  let(:dummy) { Class.new { include DatetimeFormatting }.new }

  describe '#format_event_datetime' do
    it 'returns "" for nil' do
      expect(dummy.format_event_datetime(nil, zone: 'Asia/Manila')).to eq('')
    end

    it 'renders the value in the given zone with PHT as the Manila label' do
      # 2026-06-06 08:00 UTC is 16:00 in Manila (UTC+8, no DST)
      time = Time.utc(2026, 6, 6, 8, 0)
      result = dummy.format_event_datetime(time, zone: 'Asia/Manila')
      expect(result).to match(/\AJun 6, 2026 +4:00 PM PHT\z/)
    end

    it 'falls back to the IANA abbreviation for non-overridden zones' do
      time = Time.utc(2026, 6, 6, 8, 0)
      result = dummy.format_event_datetime(time, zone: 'Asia/Tokyo')
      expect(result).to end_with(time.in_time_zone('Asia/Tokyo').strftime('%Z'))
    end

    it 'renders the same instant differently in a different zone' do
      time = Time.utc(2026, 6, 6, 8, 0)
      manila = dummy.format_event_datetime(time, zone: 'Asia/Manila')
      tokyo  = dummy.format_event_datetime(time, zone: 'Asia/Tokyo')
      expect(manila).not_to eq(tokyo)
    end
  end

  describe '#format_event_date' do
    it 'returns "" for nil' do
      expect(dummy.format_event_date(nil, zone: 'Asia/Manila')).to eq('')
    end

    it 'renders a Date without applying zone conversion' do
      expect(dummy.format_event_date(Date.new(2026, 6, 6), zone: 'Asia/Tokyo')).to eq('Jun 6, 2026')
    end

    it 'renders a Time in the given zone' do
      # 2026-06-06 20:00 UTC is 2026-06-07 04:00 Manila
      time = Time.utc(2026, 6, 6, 20, 0)
      expect(dummy.format_event_date(time, zone: 'Asia/Manila')).to eq('Jun 7, 2026')
    end
  end
end
