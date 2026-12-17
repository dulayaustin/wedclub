# == Schema Information
#
# Table name: guests
#
#  id                   :bigint           not null, primary key
#  age_group            :integer
#  allow_plus_one       :boolean          default(FALSE), not null
#  email                :string
#  first_name           :string           not null
#  guest_of             :integer
#  last_name            :string           not null
#  phone                :string
#  plus_one_first_name  :string
#  plus_one_last_name   :string
#  plus_one_rsvp_status :integer          default("no_reply"), not null
#  position             :integer          default(0), not null
#  priority_level       :integer          default(3)
#  rsvp_at              :datetime
#  rsvp_status          :integer          default("no_reply"), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  event_id             :bigint           not null
#  guest_category_id    :bigint
#  guest_group_id       :bigint
#
# Indexes
#
#  index_guests_on_event_id               (event_id)
#  index_guests_on_event_id_and_position  (event_id,position)
#  index_guests_on_guest_category_id      (guest_category_id)
#  index_guests_on_guest_group_id         (guest_group_id)
#
# Foreign Keys
#
#  fk_rails_...  (event_id => events.id)
#  fk_rails_...  (guest_group_id => guest_groups.id) ON DELETE => nullify
#
class Guest < ApplicationRecord
  belongs_to :event
  belongs_to :guest_category, optional: true
  belongs_to :guest_group, optional: true
  has_many :guest_entourage_tags, dependent: :destroy
  has_many :entourage_tags, through: :guest_entourage_tags

  delegate :time_zone, to: :event

  enum :age_group, { adult: 0, child: 1 }, prefix: true
  enum :guest_of, { bride: 0, groom: 1, both: 2 }, prefix: true
  # Provides rsvp_attending? / rsvp_declined? / rsvp_no_reply? plus matching scopes.
  enum :rsvp_status, { no_reply: 0, attending: 1, declined: 2 }, prefix: :rsvp
  enum :plus_one_rsvp_status, { no_reply: 0, attending: 1, declined: 2 }, prefix: :plus_one

  MAXIMUM_PHONE_LENGTH = 40
  RSVP_TOKEN_LIFETIME = 1.day
  ACCENTED_LETTERS = "áàâäãåéèêëíìîïóòôöõúùûüñçÁÀÂÄÃÅÉÈÊËÍÌÎÏÓÒÔÖÕÚÙÛÜÑÇ"
  PLAIN_LETTERS = "aaaaaaeeeeiiiiooooouuuuncAAAAAAEEEEIIIIOOOOOUUUUNC"

  PRIORITY_LEVEL_LABELS = { 1 => "Low", 2 => "Mid", 3 => "High" }.freeze

  normalizes :email, with: ->(email) { email.strip.downcase.presence }
  normalizes :phone, :plus_one_first_name, :plus_one_last_name, with: ->(value) { value.squish.presence }

  scope :with_confirmed_plus_one, -> { rsvp_attending.plus_one_attending.where(allow_plus_one: true) }

  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_nil: true
  validates :phone, length: { maximum: MAXIMUM_PHONE_LENGTH }
  validates :priority_level, inclusion: { in: PRIORITY_LEVEL_LABELS.keys }, allow_nil: true

  before_create :set_position_to_first
  before_save :stamp_rsvp_at, if: :rsvp_status_changed?

  def self.search_by_name(query)
    full_name = Arel::Nodes::NamedFunction.new(
      "CONCAT_WS",
      [ Arel::Nodes.build_quoted(" "), arel_table[:first_name], arel_table[:last_name] ]
    )

    where(full_name.matches("%#{sanitize_sql_like(query.to_s.squish)}%"))
  end

  def self.search_by_name_words(query)
    full_name = Arel::Nodes::NamedFunction.new(
      "CONCAT_WS",
      [ Arel::Nodes.build_quoted(" "), arel_table[:first_name], arel_table[:last_name] ]
    )
    plain_full_name = Arel::Nodes::NamedFunction.new(
      "TRANSLATE",
      [ full_name, Arel::Nodes.build_quoted(ACCENTED_LETTERS), Arel::Nodes.build_quoted(PLAIN_LETTERS) ]
    )

    query.to_s.unicode_normalize(:nfc).tr(ACCENTED_LETTERS, PLAIN_LETTERS).split.reduce(all) do |guests, word|
      guests.where(plain_full_name.matches("%#{sanitize_sql_like(word)}%"))
    end
  end

  def self.find_by_rsvp_token(token) = find_signed(token, purpose: :rsvp)

  def self.first_entourage_tag_name
    first_entourage_tag = EntourageTag
      .joins(:guest_entourage_tags)
      .where(GuestEntourageTag.arel_table[:guest_id].eq(arel_table[:id]))
      .order(:id)
      .limit(1)
      .select(:name)

    Arel::Nodes::Grouping.new(first_entourage_tag.arel)
  end

  def rsvp_token = signed_id(purpose: :rsvp, expires_in: RSVP_TOKEN_LIFETIME)

  def full_name = "#{first_name} #{last_name}"

  def plus_one_full_name = [ plus_one_first_name, plus_one_last_name ].compact.join(" ")

  def replied? = !rsvp_no_reply?

  def priority_level_label = PRIORITY_LEVEL_LABELS.fetch(priority_level, "Not set")

  private

  def set_position_to_first
    self.position = (event.guests.minimum(:position) || 1) - 1
  end

  # rsvp_at tracks when the guest last gave an answer, so changing the answer
  # re-stamps it and going back to "no reply" clears it.
  def stamp_rsvp_at
    self.rsvp_at = replied? ? Time.current : nil
  end
end
