# == Schema Information
#
# Table name: rsvp_pages
#
#  id                          :bigint           not null, primary key
#  ceremony_time_lead_minutes  :integer          default(0), not null
#  closes_on                   :date
#  collects_contact_details    :boolean          default(TRUE), not null
#  enabled                     :boolean          default(FALSE), not null
#  reception_time_lead_minutes :integer          default(0), not null
#  slug                        :string
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  event_id                    :bigint           not null
#
# Indexes
#
#  index_rsvp_pages_on_event_id  (event_id) UNIQUE
#  index_rsvp_pages_on_slug      (slug) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id) ON DELETE => cascade
#
class RsvpPage < ApplicationRecord
  MAXIMUM_SLUG_LENGTH = 100
  DEFAULT_SLUG_NAME = "wedding"
  TIME_LEAD_OPTIONS = { 0 => "Exact time", 30 => "30 mins earlier", 60 => "1 hr earlier" }.freeze

  belongs_to :event

  normalizes :slug, with: ->(slug) { slug.parameterize.presence }

  before_validation :assign_slug, if: -> { enabled? && slug.blank? }
  before_validation :assign_suggested_closes_on, if: :switching_on_without_closing_date?

  validates :slug, uniqueness: true, length: { maximum: MAXIMUM_SLUG_LENGTH }, allow_nil: true
  validates :ceremony_time_lead_minutes, :reception_time_lead_minutes, inclusion: { in: TIME_LEAD_OPTIONS.keys }
  validate :closing_date_not_passed, if: :enabled?
  validate :event_day_not_reached, if: :enabled?
  validate :slug_kept_while_open, if: -> { enabled? && enabled_in_database && will_save_change_to_slug? }

  scope :open, -> { where(enabled: true) }
  scope :closing_by, ->(date) { open.where(closes_on: ..date) }
  scope :with_event_by, ->(time) { open.joins(:event).where(events: { event_date: ..time }) }

  def suggested_slug
    name = event.hashtag.to_s.parameterize.presence || event.title.to_s.parameterize.presence || DEFAULT_SLUG_NAME
    date = event.event_date&.in_time_zone(event.time_zone)&.strftime("%m%d%y")
    base = [ name.first(MAXIMUM_SLUG_LENGTH - 12), date ].compact.join("-")

    [ base ].chain((2..).lazy.map { |number| "#{base}-#{number}" }).find { |slug| slug_available?(slug) }
  end

  def suggested_closes_on
    event.event_date&.in_time_zone(event.time_zone)&.to_date&.prev_month
  end

  def closed? = closes_on.present? && today_in_event_zone > closes_on

  def event_day_reached?
    event.event_date.present? && event.event_date.in_time_zone(event.time_zone).to_date <= today_in_event_zone
  end

  def accepting_replies? = enabled? && !closed? && !event_day_reached?

  def booked_venue(role)
    event.event_venues.status_booked.find_by(role: role)
  end

  def shown_start_at(event_venue)
    event_venue.start_at - time_lead_minutes(event_venue).minutes
  end

  private

  def switching_on_without_closing_date?
    enabled? && closes_on.nil? && (new_record? || will_save_change_to_enabled?)
  end

  def assign_suggested_closes_on
    suggested = suggested_closes_on
    self.closes_on = suggested if suggested && suggested >= today_in_event_zone
  end

  def today_in_event_zone = Time.current.in_time_zone(event.time_zone).to_date

  def closing_date_not_passed
    errors.add(:closes_on, "has already passed. Choose a later date to keep accepting replies.") if closed?
  end

  def event_day_not_reached
    errors.add(:enabled, "can't be switched on once the event day has come.") if event_day_reached?
  end

  def slug_kept_while_open
    errors.add(:slug, "can't be changed while online RSVPs are on. Switch them off first.")
  end

  def time_lead_minutes(event_venue)
    event_venue.role_ceremony? ? ceremony_time_lead_minutes : reception_time_lead_minutes
  end

  def assign_slug
    self.slug = suggested_slug
  end

  def slug_available?(slug)
    RsvpPage.where.not(id: id).where(slug: slug).none?
  end
end
