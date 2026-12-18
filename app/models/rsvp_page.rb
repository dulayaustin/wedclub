# == Schema Information
#
# Table name: rsvp_pages
#
#  id                       :bigint           not null, primary key
#  collects_contact_details :boolean          default(TRUE), not null
#  enabled                  :boolean          default(FALSE), not null
#  slug                     :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  event_id                 :bigint           not null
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

  belongs_to :event

  normalizes :slug, with: ->(slug) { slug.parameterize.presence }

  before_validation :assign_slug, if: -> { enabled? && slug.blank? }

  validates :slug, uniqueness: true, length: { maximum: MAXIMUM_SLUG_LENGTH }, allow_nil: true

  scope :open, -> { where(enabled: true) }

  def suggested_slug
    name = event.hashtag.to_s.parameterize.presence || event.title.to_s.parameterize.presence || DEFAULT_SLUG_NAME
    date = event.event_date&.in_time_zone(event.time_zone)&.strftime("%m%d%y")
    base = [ name.first(MAXIMUM_SLUG_LENGTH - 12), date ].compact.join("-")

    [ base ].chain((2..).lazy.map { |number| "#{base}-#{number}" }).find { |slug| slug_available?(slug) }
  end

  private

  def assign_slug
    self.slug = suggested_slug
  end

  def slug_available?(slug)
    RsvpPage.where.not(id: id).where(slug: slug).none?
  end
end
