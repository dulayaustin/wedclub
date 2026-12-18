# == Schema Information
#
# Table name: events
#
#  id                :bigint           not null, primary key
#  event_date        :datetime
#  hashtag           :string
#  theme_colors      :jsonb            not null
#  theme_description :text
#  title             :string           not null
#  total_budget      :decimal(10, 2)
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  account_id        :bigint           not null
#
# Indexes
#
#  index_events_on_account_id  (account_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#
class Event < ApplicationRecord
  after_create :create_default_guest_categories
  after_create :create_default_entourage_tags
  after_create :create_default_supplier_categories
  after_create :create_default_checklists

  belongs_to :account
  has_many :guests, dependent: :destroy
  has_many :invited_guests, -> { invited }, class_name: "Guest", inverse_of: :event
  has_many :guest_categories, dependent: :destroy
  has_many :guest_groups, dependent: :destroy
  has_many :entourage_tags, dependent: :destroy
  has_many :supplier_categories, dependent: :destroy
  has_many :event_venues, dependent: :destroy
  has_many :event_suppliers, dependent: :destroy, inverse_of: :event
  has_many :budget_items, -> { order(:position) }, dependent: :destroy
  has_many :checklists, dependent: :destroy
  has_many :checklist_groups, through: :checklists
  has_many :checklist_items, through: :checklists
  has_many :event_members, dependent: :destroy
  has_many :members, through: :event_members, source: :user
  has_one :rsvp_page, dependent: :destroy

  validates :title, presence: true
  validates :total_budget, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validate :theme_colors_must_be_valid

  delegate :currency, :time_zone, :in_zone, to: :account, allow_nil: true

  def theme_colors=(colors)
    super(Array(colors).compact_blank.map { |color| ThemeColor.from_attributes(color).to_h }.uniq { |color| color["hex"] })
  end

  def theme_color_list
    theme_colors.map { |color| ThemeColor.from_attributes(color) }
  end

  def notifiable_users(memberships: account.full_access_memberships)
    return memberships.map(&:user) if account.couple?

    assigned_user_ids = event_members.pluck(:user_id)
    memberships.select { |membership| membership.owner? || assigned_user_ids.include?(membership.user_id) }.map(&:user)
  end

  def days_until_event(from: Time.current)
    return if event_date.nil?

    (event_date.in_time_zone(time_zone).to_date - from.in_time_zone(time_zone).to_date).to_i
  end

  private

  def theme_colors_must_be_valid
    if theme_colors.size > ThemeColor::MAXIMUM_PER_EVENT
      errors.add(:theme_colors, "can have at most #{ThemeColor::MAXIMUM_PER_EVENT} colors")
    end
    errors.add(:theme_colors, "must each have a name and a valid hex color") unless theme_color_list.all?(&:valid?)
  end

  def create_default_guest_categories
    GuestCategory::DEFAULT_CATEGORIES.each do |name|
      guest_categories.find_or_create_by!(name: name)
    end
  end

  def create_default_entourage_tags
    EntourageTag::DEFAULT_TAGS.each do |name|
      entourage_tags.find_or_create_by!(name: name)
    end
  end

  def create_default_supplier_categories
    SupplierCategory::DEFAULT_CATEGORIES.each do |name|
      supplier_categories.find_or_create_by!(name: name)
    end
  end

  def create_default_checklists
    Checklist::DEFAULT_CHECKLISTS.each do |name|
      checklists.find_or_create_by!(name: name)
    end
  end
end
