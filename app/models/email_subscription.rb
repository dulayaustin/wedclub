# == Schema Information
#
# Table name: email_subscriptions
#
#  id              :bigint           not null, primary key
#  category        :integer          not null
#  last_sent_at    :datetime
#  unsubscribed_at :datetime
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  user_id         :bigint           not null
#
# Indexes
#
#  index_email_subscriptions_on_user_id               (user_id)
#  index_email_subscriptions_on_user_id_and_category  (user_id,category) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
class EmailSubscription < ApplicationRecord
  CATEGORY_NAMES = {
    "monthly_reminder" => "Monthly event reminders",
    "promotion"        => "Promotions and offers",
    "news"             => "News and updates"
  }.freeze

  CATEGORY_DESCRIPTIONS = {
    "monthly_reminder" => "A countdown to your upcoming events on the 1st of each month, with tips to keep your planning on track.",
    "promotion"        => "Special offers and discounts on #{Wedclub::APP_NAME} plans and features.",
    "news"             => "Announcements about new #{Wedclub::APP_NAME} features and improvements."
  }.freeze

  belongs_to :user

  enum :category, { monthly_reminder: 0, promotion: 1, news: 2 }, validate: true

  generates_token_for :unsubscribe

  validates :category, uniqueness: { scope: :user_id }

  def self.all_for(user)
    existing_by_category = user.email_subscriptions.index_by(&:category)
    categories.keys.map { |category| existing_by_category[category] || new(user: user, category: category) }
  end

  def self.for(user:, category:)
    find_or_create_by!(user: user, category: category)
  rescue ActiveRecord::RecordNotUnique
    find_by!(user: user, category: category)
  end

  def category_name
    CATEGORY_NAMES.fetch(category)
  end

  def category_description
    CATEGORY_DESCRIPTIONS.fetch(category)
  end

  def subscribed?
    unsubscribed_at.nil?
  end

  def subscribed=(value)
    if ActiveModel::Type::Boolean.new.cast(value)
      self.unsubscribed_at = nil
    else
      self.unsubscribed_at ||= Time.current
    end
  end

  def unsubscribe!
    update!(unsubscribed_at: Time.current) if subscribed?
  end

  def resubscribe!
    update!(unsubscribed_at: nil)
  end

  def sent_since?(time)
    last_sent_at.present? && last_sent_at >= time
  end

  def record_sent!
    update!(last_sent_at: Time.current)
  end

  def unsubscribe_token
    generate_token_for(:unsubscribe)
  end
end
