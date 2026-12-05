# == Schema Information
#
# Table name: accounts
#
#  id         :bigint           not null, primary key
#  currency   :string           default("PHP"), not null
#  kind       :integer          default("couple"), not null
#  name       :string           not null
#  time_zone  :string           default("Asia/Manila"), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Account < ApplicationRecord
  has_many :account_users, dependent: :destroy
  has_many :users, through: :account_users
  has_many :account_collaborator_invites, dependent: :destroy
  has_many :events, dependent: :destroy
  has_many :guests, through: :events
  has_many :guest_categories, through: :events
  has_many :entourage_tags, through: :events
  has_many :supplier_categories, through: :events
  has_many :checklists, through: :events
  has_many :activities, dependent: :destroy
  has_many :notifications, dependent: :destroy

  enum :kind, { couple: 0, business: 1 }, validate: true

  validates :name, presence: true
  validates :currency, presence: true,
                       inclusion: { in: CurrencyFormatting::SUPPORTED_CURRENCIES.keys }
  validates :time_zone, presence: true
  validate  :time_zone_must_be_valid

  def owner
    owner_membership&.user
  end

  def owner_membership
    account_users.find_by(owner: true)
  end

  def owned_by?(user)
    account_users.exists?(user: user, owner: true)
  end

  def full_access_memberships
    account_users.includes(:user).reject(&:limited_access?)
  end

  def visible_events_for(user, membership: account_users.find_by(user: user))
    return events if couple? || membership&.owner?

    events.where(id: EventMember.where(user: user).select(:event_id))
  end

  def in_zone(&block)
    Time.use_zone(time_zone, &block)
  end

  private

  def time_zone_must_be_valid
    return if time_zone.blank?
    errors.add(:time_zone, "is not a recognized IANA timezone") if ActiveSupport::TimeZone[time_zone].nil?
  end
end
