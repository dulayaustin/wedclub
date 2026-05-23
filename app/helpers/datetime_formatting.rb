module DatetimeFormatting
  ZONE_PLACEHOLDER = "__ZONE__"

  EVENT_DATE      = "%b %-d, %Y"
  EVENT_DATE_LONG = "%B %-d, %Y"
  EVENT_DATETIME  = "%b %-d, %Y %-l:%M %p #{ZONE_PLACEHOLDER}"

  # IANA's tzdb labels Asia/Manila as "PST" (Philippine Standard Time), which
  # collides with US Pacific Standard Time. Override with the colloquial PH
  # abbreviation so Filipino users aren't shown a US-looking label.
  ZONE_ABBREVIATION_OVERRIDES = {
    "Asia/Manila" => "PHT"
  }.freeze

  def format_event_date(value, zone:, format: EVENT_DATE)
    return "" if value.blank?
    in_zone(value, zone).strftime(format)
  end

  def format_event_datetime(value, zone:, format: EVENT_DATETIME)
    return "" if value.blank?
    rendered = in_zone(value, zone)
    rendered.strftime(format).sub(ZONE_PLACEHOLDER, zone_label(zone, rendered))
  end

  private

  def in_zone(value, zone)
    return value if value.is_a?(Date) && !value.is_a?(DateTime)
    value.respond_to?(:in_time_zone) ? value.in_time_zone(zone) : value
  end

  def zone_label(zone, rendered)
    return ZONE_ABBREVIATION_OVERRIDES[zone] if ZONE_ABBREVIATION_OVERRIDES.key?(zone)
    rendered.respond_to?(:strftime) ? rendered.strftime("%Z") : ""
  end
end
