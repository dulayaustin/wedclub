# == Schema Information
#
# Table name: events
#
#  id           :bigint           not null, primary key
#  event_date   :datetime
#  theme        :string
#  title        :string           not null
#  total_budget :decimal(10, 2)
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  account_id   :bigint           not null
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
  after_create :create_default_supplier_categories
  after_create :create_default_checklists

  belongs_to :account
  has_many :guests, dependent: :destroy
  has_many :guest_categories, dependent: :destroy
  has_many :supplier_categories, dependent: :destroy
  has_many :event_venues, dependent: :destroy
  has_many :event_suppliers, dependent: :destroy, inverse_of: :event
  has_many :budget_items, -> { order(:position) }, dependent: :destroy
  has_many :checklists, dependent: :destroy
  has_many :checklist_groups, through: :checklists
  has_many :checklist_items, through: :checklists
  has_many :event_members, dependent: :destroy
  has_many :members, through: :event_members, source: :user

  validates :title, presence: true
  validates :total_budget, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  delegate :currency, :time_zone, :in_zone, to: :account, allow_nil: true

  def notifiable_users
    memberships = account.account_users.includes(:user).reject(&:limited_access?)
    return memberships.map(&:user) if account.couple?

    assigned_user_ids = event_members.pluck(:user_id)
    memberships.select { |membership| membership.owner? || assigned_user_ids.include?(membership.user_id) }.map(&:user)
  end

  private

  def create_default_guest_categories
    GuestCategory::DEFAULT_CATEGORIES.each do |name|
      guest_categories.find_or_create_by!(name: name)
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
